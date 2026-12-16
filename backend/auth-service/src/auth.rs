use argon2::{
    password_hash::{rand_core::OsRng, PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};
use axum::{
    extract::{Path, State},
    http::{header::AUTHORIZATION, HeaderMap, StatusCode},
    Json,
};
use chrono::{DateTime, Duration, Utc};
use lettre::{
    message::header::ContentType,
    transport::smtp::authentication::Credentials,
    AsyncSmtpTransport, AsyncTransport, Message, Tokio1Executor,
};
use rand::Rng;
use serde::{Deserialize, Serialize};
use sqlx::{PgPool, Row};
use uuid::Uuid;

use crate::{
    config::Config,
    error::AppError,
    jwt::{
        generate_opaque_token, hash_token, issue_access_token, verify_access_token,
        verify_access_token_claims,
    },
};

#[derive(Clone)]
pub struct AppState {
    pub pool: PgPool,
    pub config: Config,
}

#[derive(Deserialize)]
pub struct RegisterRequest {
    pub email: String,
    pub password: String,
    pub full_name: String,
    #[serde(default)]
    pub turnstile_token: Option<String>,
}

#[derive(Deserialize)]
pub struct LoginRequest {
    pub email: String,
    pub password: String,
    #[serde(default)]
    pub remember_me: bool,
    #[serde(default)]
    pub turnstile_token: Option<String>,
}

#[derive(Deserialize)]
pub struct RefreshRequest {
    pub refresh_token: String,
}

#[derive(Deserialize)]
pub struct LogoutRequest {
    pub refresh_token: Option<String>,
}

#[derive(Deserialize)]
pub struct ForgotPasswordRequest {
    pub email: String,
    #[serde(default)]
    pub turnstile_token: Option<String>,
}

#[derive(Deserialize)]
pub struct CreateReviewerRequest {
    pub email: String,
    pub password: Option<String>,
    pub full_name: Option<String>,
}

#[derive(Deserialize)]
pub struct ResetPasswordRequest {
    pub token: String,
    pub new_password: String,
}

#[derive(Deserialize)]
pub struct VerifyOtpRequest {
    pub email: String,
    pub code: String,
}

#[derive(Deserialize)]
pub struct ResendOtpRequest {
    pub email: String,
}

#[derive(Serialize)]
pub struct UserSummary {
    pub id: Uuid,
    pub email: String,
    pub full_name: String,
    pub role: String,
    pub profile_completed: bool,
}

#[derive(Serialize)]
pub struct RegisterResponse {
    pub requires_verification: bool,
    pub email: String,
    pub message: &'static str,
    pub expires_in_seconds: i64,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub dev_otp: Option<String>,
}

#[derive(Serialize)]
pub struct AuthResponse {
    pub access_token: String,
    pub refresh_token: Option<String>,
    pub expires_at: i64,
    pub user: UserSummary,
}

#[derive(Serialize)]
pub struct MessageResponse {
    pub message: &'static str,
}

#[derive(Serialize)]
pub struct HealthResponse {
    pub status: &'static str,
}

pub async fn health() -> Json<HealthResponse> {
    Json(HealthResponse { status: "ok" })
}

pub async fn register(
    State(state): State<AppState>,
    Json(req): Json<RegisterRequest>,
) -> Result<(StatusCode, Json<RegisterResponse>), AppError> {
    verify_turnstile(&state.config, req.turnstile_token.as_deref()).await?;
    let email = normalize_email(&req.email)?;
    validate_password(&req.password)?;
    let full_name = req.full_name.trim();
    if full_name.is_empty() || full_name.chars().count() > 100 {
        return Err(AppError::BadRequest("Full name must be 1 to 100 characters"));
    }

    let existing = sqlx::query(
        "SELECT id FROM auth.users WHERE email = $1",
    )
    .bind(&email)
    .fetch_optional(&state.pool)
    .await?;

    if existing.is_some() {
        return Err(AppError::Conflict(
            "Unable to create account with provided credentials",
        ));
    }

    let password_hash = hash_password_async(req.password).await?;
    let mut tx = state.pool.begin().await?;

    let insert_user = sqlx::query(
        "INSERT INTO auth.users (email, password_hash, email_verified_at) \
         VALUES ($1, $2, NULL) RETURNING id",
    )
    .bind(&email)
    .bind(&password_hash)
    .fetch_one(&mut *tx)
    .await;

    let user_id: Uuid = match insert_user {
        Ok(row) => row.try_get("id")?,
        Err(sqlx::Error::Database(db_err)) if db_err.code().as_deref() == Some("23505") => {
            return Err(AppError::Conflict(
                "Unable to create account with provided credentials",
            ));
        }
        Err(e) => return Err(AppError::from(e)),
    };

    sqlx::query(
        "INSERT INTO public.profiles (user_id, email, full_name, profile_completed) \
         VALUES ($1, $2, $3, false)",
    )
    .bind(user_id)
    .bind(&email)
    .bind(full_name)
    .execute(&mut *tx)
    .await?;

    sqlx::query("INSERT INTO public.notification_preferences (user_id) VALUES ($1)")
        .bind(user_id)
        .execute(&mut *tx)
        .await?;

    sqlx::query(
        "INSERT INTO public.notifications (user_id, type, title, message) VALUES ($1, 'update', $2, $3)",
    )
    .bind(user_id)
    .bind("Welcome to Telkom-In-Competition")
    .bind("Your account is ready. Explore upcoming competitions and set deadline reminders.")
    .execute(&mut *tx)
    .await?;

    let otp_code = issue_email_otp(&mut tx, user_id, state.config.otp_ttl_minutes).await?;
    tx.commit().await?;

    let dev_otp = deliver_otp_email(&state.config, &email, full_name, &otp_code).await?;

    Ok((
        StatusCode::CREATED,
        Json(RegisterResponse {
            requires_verification: true,
            email,
            message: "Verification code sent to your email.",
            expires_in_seconds: state.config.otp_ttl_minutes * 60,
            dev_otp,
        }),
    ))
}

pub async fn verify_otp(
    State(state): State<AppState>,
    Json(req): Json<VerifyOtpRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    let email = normalize_email(&req.email)?;
    let code = req.code.trim();
    if code.len() != 6 || !code.chars().all(|c| c.is_ascii_digit()) {
        return Err(AppError::BadRequest("Enter a valid 6-digit verification code"));
    }

    let mut tx = state.pool.begin().await?;
    let user_row = sqlx::query(
        "SELECT u.id, u.role, p.full_name, p.profile_completed \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.email = $1",
    )
    .bind(&email)
    .fetch_optional(&mut *tx)
    .await?;

    let Some(user_row) = user_row else {
        return Err(AppError::BadRequest("Invalid or expired verification code"));
    };

    let user_id: Uuid = user_row.try_get("id")?;
    let role: String = user_row.try_get("role")?;
    let full_name: String = user_row.try_get("full_name")?;
    let profile_completed: bool = user_row.try_get("profile_completed")?;

    let otp_row = sqlx::query(
        "SELECT id, code_hash, attempts, expires_at \
         FROM auth.email_otps \
         WHERE user_id = $1 AND used_at IS NULL \
         ORDER BY created_at DESC \
         LIMIT 1 \
         FOR UPDATE",
    )
    .bind(user_id)
    .fetch_optional(&mut *tx)
    .await?;

    let Some(otp_row) = otp_row else {
        return Err(AppError::BadRequest("Invalid or expired verification code"));
    };

    let otp_id: Uuid = otp_row.try_get("id")?;
    let stored_hash: String = otp_row.try_get("code_hash")?;
    let attempts: i32 = otp_row.try_get("attempts")?;
    let expires_at: DateTime<Utc> = otp_row.try_get("expires_at")?;

    if expires_at <= Utc::now() {
        return Err(AppError::BadRequest("Verification code has expired. Please resend."));
    }
    if attempts >= 5 {
        return Err(AppError::TooManyRequests(
            "Too many wrong attempts. Please request a new code.",
        ));
    }

    let provided_hash = hash_token(&format!("{user_id}:{code}"));
    if provided_hash != stored_hash {
        sqlx::query("UPDATE auth.email_otps SET attempts = attempts + 1 WHERE id = $1")
            .bind(otp_id)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        return Err(AppError::BadRequest("Invalid verification code"));
    }

    let consumed = sqlx::query(
        "UPDATE auth.email_otps SET used_at = now() WHERE id = $1 AND used_at IS NULL RETURNING id",
    )
    .bind(otp_id)
    .fetch_optional(&mut *tx)
    .await?;

    if consumed.is_none() {
        return Err(AppError::BadRequest("Invalid or expired verification code"));
    }

    sqlx::query(
        "UPDATE auth.users SET email_verified_at = COALESCE(email_verified_at, now()), updated_at = now() WHERE id = $1",
    )
    .bind(user_id)
    .execute(&mut *tx)
    .await?;

    let raw_refresh = generate_opaque_token();
    let refresh_hash = hash_token(&raw_refresh);
    let refresh_exp = Utc::now() + Duration::days(state.config.refresh_token_ttl_days);

    sqlx::query(
        "INSERT INTO auth.refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)",
    )
    .bind(user_id)
    .bind(&refresh_hash)
    .bind(refresh_exp)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    let (access_token, token_exp) = issue_access_token(
        user_id,
        &role,
        &state.config.jwt_secret,
        state.config.access_token_ttl_seconds,
    )?;

    Ok(Json(AuthResponse {
        access_token,
        refresh_token: Some(raw_refresh),
        expires_at: token_exp,
        user: UserSummary {
            id: user_id,
            email,
            full_name,
            role,
            profile_completed,
        },
    }))
}

pub async fn resend_otp(
    State(state): State<AppState>,
    Json(req): Json<ResendOtpRequest>,
) -> Result<Json<RegisterResponse>, AppError> {
    let email = normalize_email(&req.email)?;
    let mut tx = state.pool.begin().await?;

    let row = sqlx::query(
        "SELECT u.id, u.email_verified_at, p.full_name \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.email = $1 \
         FOR UPDATE OF u",
    )
    .bind(&email)
    .fetch_optional(&mut *tx)
    .await?;

    let Some(row) = row else {
        return Ok(Json(RegisterResponse {
            requires_verification: true,
            email,
            message: "If the account exists and is unverified, a new code has been sent.",
            expires_in_seconds: state.config.otp_ttl_minutes * 60,
            dev_otp: None,
        }));
    };

    let user_id: Uuid = row.try_get("id")?;
    let verified_at: Option<DateTime<Utc>> = row.try_get("email_verified_at")?;
    let full_name: String = row.try_get("full_name")?;

    if verified_at.is_some() {
        return Ok(Json(RegisterResponse {
            requires_verification: true,
            email,
            message: "If the account exists and is unverified, a new code has been sent.",
            expires_in_seconds: state.config.otp_ttl_minutes * 60,
            dev_otp: None,
        }));
    }

    let recent = sqlx::query(
        "SELECT created_at FROM auth.email_otps \
         WHERE user_id = $1 \
         ORDER BY created_at DESC LIMIT 1",
    )
    .bind(user_id)
    .fetch_optional(&mut *tx)
    .await?;

    if let Some(r) = recent {
        let last_sent: DateTime<Utc> = r.try_get("created_at")?;
        if Utc::now() - last_sent < Duration::seconds(60) {
            return Err(AppError::TooManyRequests(
                "Please wait 60 seconds before requesting another code.",
            ));
        }
    }

    let otp_code = issue_email_otp(&mut tx, user_id, state.config.otp_ttl_minutes).await?;
    tx.commit().await?;

    let dev_otp = deliver_otp_email(&state.config, &email, &full_name, &otp_code).await?;

    Ok(Json(RegisterResponse {
        requires_verification: true,
        email,
        message: "A new verification code has been sent.",
        expires_in_seconds: state.config.otp_ttl_minutes * 60,
        dev_otp,
    }))
}

pub async fn login(
    State(state): State<AppState>,
    Json(req): Json<LoginRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    verify_turnstile(&state.config, req.turnstile_token.as_deref()).await?;
    let email = normalize_email(&req.email)?;
    if req.password.is_empty() || req.password.len() > 128 {
        return Err(AppError::Unauthorized("Invalid email or password"));
    }

    let row = sqlx::query(
        "SELECT u.id, u.email, u.password_hash, u.role, u.email_verified_at, \
                p.full_name, p.profile_completed \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.email = $1",
    )
    .bind(&email)
    .fetch_optional(&state.pool)
    .await?;

    let Some(row) = row else {
        return Err(AppError::Unauthorized("Invalid email or password"));
    };

    let user_id: Uuid = row.try_get("id")?;
    let stored_hash: String = row.try_get("password_hash")?;
    let role: String = row.try_get("role")?;
    let verified_at: Option<DateTime<Utc>> = row.try_get("email_verified_at")?;
    let full_name: String = row.try_get("full_name")?;
    let profile_completed: bool = row.try_get("profile_completed")?;

    verify_password_async(req.password, stored_hash).await?;

    if verified_at.is_none() && role == "authenticated" {
        return Err(AppError::Forbidden("EMAIL_NOT_VERIFIED"));
    }

    let refresh_token = if req.remember_me {
        let raw_refresh = generate_opaque_token();
        let refresh_hash = hash_token(&raw_refresh);
        let refresh_exp = Utc::now() + Duration::days(state.config.refresh_token_ttl_days);

        sqlx::query(
            "INSERT INTO auth.refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)",
        )
        .bind(user_id)
        .bind(&refresh_hash)
        .bind(refresh_exp)
        .execute(&state.pool)
        .await?;

        Some(raw_refresh)
    } else {
        None
    };

    let (access_token, expires_at) = issue_access_token(
        user_id,
        &role,
        &state.config.jwt_secret,
        state.config.access_token_ttl_seconds,
    )?;

    Ok(Json(AuthResponse {
        access_token,
        refresh_token,
        expires_at,
        user: UserSummary {
            id: user_id,
            email,
            full_name,
            role,
            profile_completed,
        },
    }))
}

pub async fn refresh(
    State(state): State<AppState>,
    Json(req): Json<RefreshRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    if req.refresh_token.trim().is_empty() {
        return Err(AppError::Unauthorized("Invalid refresh token"));
    }

    let old_hash = hash_token(req.refresh_token.trim());
    let mut tx = state.pool.begin().await?;

    let row = sqlx::query(
        "UPDATE auth.refresh_tokens \
         SET revoked_at = now() \
         WHERE token_hash = $1 AND revoked_at IS NULL AND expires_at > now() \
         RETURNING user_id",
    )
    .bind(&old_hash)
    .fetch_optional(&mut *tx)
    .await?;

    let Some(row) = row else {
        return Err(AppError::Unauthorized("Invalid or expired refresh token"));
    };
    let user_id: Uuid = row.try_get("user_id")?;

    let user_row = sqlx::query(
        "SELECT u.email, u.role, p.full_name, p.profile_completed \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.id = $1",
    )
    .bind(user_id)
    .fetch_one(&mut *tx)
    .await?;

    let email: String = user_row.try_get("email")?;
    let role: String = user_row.try_get("role")?;
    let full_name: String = user_row.try_get("full_name")?;
    let profile_completed: bool = user_row.try_get("profile_completed")?;

    let new_refresh = generate_opaque_token();
    let new_hash = hash_token(&new_refresh);
    let new_exp = Utc::now() + Duration::days(state.config.refresh_token_ttl_days);

    sqlx::query(
        "INSERT INTO auth.refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)",
    )
    .bind(user_id)
    .bind(&new_hash)
    .bind(new_exp)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    let (access_token, expires_at) = issue_access_token(
        user_id,
        &role,
        &state.config.jwt_secret,
        state.config.access_token_ttl_seconds,
    )?;

    Ok(Json(AuthResponse {
        access_token,
        refresh_token: Some(new_refresh),
        expires_at,
        user: UserSummary {
            id: user_id,
            email,
            full_name,
            role,
            profile_completed,
        },
    }))
}

pub async fn logout(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(req): Json<LogoutRequest>,
) -> Result<Json<MessageResponse>, AppError> {
    if let Some(raw) = req.refresh_token.as_deref().filter(|s| !s.trim().is_empty()) {
        let token_hash = hash_token(raw.trim());
        sqlx::query(
            "UPDATE auth.refresh_tokens SET revoked_at = now() \
             WHERE token_hash = $1 AND revoked_at IS NULL",
        )
        .bind(&token_hash)
        .execute(&state.pool)
        .await?;
    } else if let Ok(user_id) = extract_bearer_user(&headers, &state.config.jwt_secret) {
        sqlx::query(
            "UPDATE auth.refresh_tokens SET revoked_at = now() \
             WHERE user_id = $1 AND revoked_at IS NULL",
        )
        .bind(user_id)
        .execute(&state.pool)
        .await?;
    }

    Ok(Json(MessageResponse {
        message: "Signed out",
    }))
}

pub async fn me(
    State(state): State<AppState>,
    headers: HeaderMap,
) -> Result<Json<UserSummary>, AppError> {
    let user_id = extract_bearer_user(&headers, &state.config.jwt_secret)?;
    let row = sqlx::query(
        "SELECT u.id, u.email, u.role, p.full_name, p.profile_completed \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.id = $1",
    )
    .bind(user_id)
    .fetch_optional(&state.pool)
    .await?;

    let Some(row) = row else {
        return Err(AppError::Unauthorized("Account not found"));
    };

    Ok(Json(UserSummary {
        id: row.try_get("id")?,
        email: row.try_get("email")?,
        full_name: row.try_get("full_name")?,
        role: row.try_get("role")?,
        profile_completed: row.try_get("profile_completed")?,
    }))
}

pub async fn forgot_password(
    State(state): State<AppState>,
    Json(req): Json<ForgotPasswordRequest>,
) -> Result<Json<MessageResponse>, AppError> {
    verify_turnstile(&state.config, req.turnstile_token.as_deref()).await?;
    let email = normalize_email(&req.email)?;

    let row = sqlx::query("SELECT id FROM auth.users WHERE email = $1")
        .bind(&email)
        .fetch_optional(&state.pool)
        .await?;

    if let Some(row) = row {
        let user_id: Uuid = row.try_get("id")?;
        let raw_token = generate_opaque_token();
        let token_hash = hash_token(&raw_token);
        let expires_at = Utc::now() + Duration::minutes(state.config.reset_token_ttl_minutes);

        sqlx::query(
            "INSERT INTO auth.password_reset_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)",
        )
        .bind(user_id)
        .bind(&token_hash)
        .bind(expires_at)
        .execute(&state.pool)
        .await?;

        // Deliver via SMTP/email provider in production; avoid logging raw tokens in production logs.
        tracing::info!(user_id = %user_id, "password reset token issued");
    }

    Ok(Json(MessageResponse {
        message: "If the email is registered, a password reset instruction has been sent.",
    }))
}

pub async fn reset_password(
    State(state): State<AppState>,
    Json(req): Json<ResetPasswordRequest>,
) -> Result<Json<MessageResponse>, AppError> {
    if req.token.trim().is_empty() {
        return Err(AppError::BadRequest("Reset token is required"));
    }
    validate_password(&req.new_password)?;

    let token_hash = hash_token(req.token.trim());

    let mut tx = state.pool.begin().await?;
    let row = sqlx::query(
        "UPDATE auth.password_reset_tokens \
         SET used_at = now() \
         WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now() \
         RETURNING user_id",
    )
    .bind(&token_hash)
    .fetch_optional(&mut *tx)
    .await?;

    let Some(row) = row else {
        return Err(AppError::BadRequest("Invalid or expired reset token"));
    };
    let user_id: Uuid = row.try_get("user_id")?;
    let new_hash = hash_password_async(req.new_password).await?;

    sqlx::query("UPDATE auth.users SET password_hash = $1, updated_at = now() WHERE id = $2")
        .bind(&new_hash)
        .bind(user_id)
        .execute(&mut *tx)
        .await?;

    // Revoke all active refresh tokens upon password change.
    sqlx::query(
        "UPDATE auth.refresh_tokens SET revoked_at = now() WHERE user_id = $1 AND revoked_at IS NULL",
    )
    .bind(user_id)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;

    Ok(Json(MessageResponse {
        message: "Password has been reset successfully.",
    }))
}

pub async fn ensure_bootstrap_admin(pool: &PgPool, config: &Config) -> Result<(), AppError> {
    let (Some(raw_email), Some(raw_password)) = (
        config.admin_bootstrap_email.as_deref(),
        config.admin_bootstrap_password.as_deref(),
    ) else {
        return Ok(());
    };

    let email = normalize_email(raw_email)?;
    validate_password(raw_password)?;

    let mut tx = pool.begin().await?;
    let existing = sqlx::query("SELECT id, email_verified_at FROM auth.users WHERE email = $1")
        .bind(&email)
        .fetch_optional(&mut *tx)
        .await?;

    if let Some(row) = existing {
        let user_id: Uuid = row.try_get("id")?;
        let verified_at: Option<DateTime<Utc>> = row.try_get("email_verified_at")?;
        if verified_at.is_none() {
            let password_hash = hash_password_async(raw_password.to_string()).await?;
            sqlx::query(
                "UPDATE auth.users SET role = 'admin', password_hash = $1, email_verified_at = now(), updated_at = now() WHERE id = $2",
            )
            .bind(&password_hash)
            .bind(user_id)
            .execute(&mut *tx)
            .await?;
        } else {
            sqlx::query("UPDATE auth.users SET role = 'admin', updated_at = now() WHERE id = $1")
                .bind(user_id)
                .execute(&mut *tx)
                .await?;
        }
        sqlx::query("UPDATE public.profiles SET role = 'admin', profile_completed = true WHERE user_id = $1")
            .bind(user_id)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        tracing::info!(user_id = %user_id, "bootstrap admin role ensured");
        return Ok(());
    }

    let password_hash = hash_password(raw_password)?;
    let row = sqlx::query(
        "INSERT INTO auth.users (email, password_hash, role, email_verified_at) \
         VALUES ($1, $2, 'admin', now()) RETURNING id",
    )
    .bind(&email)
    .bind(&password_hash)
    .fetch_one(&mut *tx)
    .await?;
    let user_id: Uuid = row.try_get("id")?;

    sqlx::query(
        "INSERT INTO public.profiles (user_id, email, full_name, role, profile_completed) \
         VALUES ($1, $2, $3, 'admin', true)",
    )
        .bind(user_id)
        .bind(&email)
        .bind("Admin Telkom")
        .execute(&mut *tx)
        .await?;

    sqlx::query("INSERT INTO public.notification_preferences (user_id) VALUES ($1)")
        .bind(user_id)
        .execute(&mut *tx)
        .await?;

    tx.commit().await?;
    tracing::info!(user_id = %user_id, "bootstrap admin account created");
    Ok(())
}

pub async fn create_reviewer(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(req): Json<CreateReviewerRequest>,
) -> Result<(StatusCode, Json<UserSummary>), AppError> {
    require_admin(&headers, &state.config.jwt_secret)?;
    let email = normalize_email(&req.email)?;

    let mut tx = state.pool.begin().await?;
    let existing = sqlx::query(
        "SELECT u.id, u.role, u.email_verified_at, p.full_name \
         FROM auth.users u \
         JOIN public.profiles p ON p.user_id = u.id \
         WHERE u.email = $1",
    )
    .bind(&email)
    .fetch_optional(&mut *tx)
    .await?;

    if let Some(row) = existing {
        let user_id: Uuid = row.try_get("id")?;
        let current_role: String = row.try_get("role")?;
        let verified_at: Option<DateTime<Utc>> = row.try_get("email_verified_at")?;
        let full_name: String = row.try_get("full_name")?;
        if current_role == "admin" {
            return Err(AppError::BadRequest("Cannot change role of an admin account"));
        }
        if verified_at.is_none() {
            let password = req.password.as_deref().ok_or(AppError::BadRequest(
                "Password is required because this email is unverified",
            ))?;
            validate_password(password)?;
            let password_hash = hash_password_async(password.to_string()).await?;
            sqlx::query(
                "UPDATE auth.users \
                 SET role = 'reviewer', password_hash = $1, email_verified_at = now(), updated_at = now() \
                 WHERE id = $2",
            )
            .bind(&password_hash)
            .bind(user_id)
            .execute(&mut *tx)
            .await?;
            sqlx::query(
                "UPDATE auth.email_otps SET used_at = now() WHERE user_id = $1 AND used_at IS NULL",
            )
            .bind(user_id)
            .execute(&mut *tx)
            .await?;
        } else {
            sqlx::query("UPDATE auth.users SET role = 'reviewer', updated_at = now() WHERE id = $1")
                .bind(user_id)
                .execute(&mut *tx)
                .await?;
        }
        sqlx::query("UPDATE public.profiles SET role = 'reviewer', profile_completed = true WHERE user_id = $1")
            .bind(user_id)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        return Ok((
            StatusCode::OK,
            Json(UserSummary {
                id: user_id,
                email,
                full_name,
                role: "reviewer".to_string(),
                profile_completed: true,
            }),
        ));
    }

    let password = req
        .password
        .as_deref()
        .ok_or(AppError::BadRequest("Password is required for a new reviewer account"))?;
    validate_password(password)?;
    let full_name = req
        .full_name
        .as_deref()
        .map(str::trim)
        .filter(|s| !s.is_empty() && s.chars().count() <= 100)
        .ok_or(AppError::BadRequest("Full name must be 1 to 100 characters"))?;

    let password_hash = hash_password(password)?;
    let row = sqlx::query(
        "INSERT INTO auth.users (email, password_hash, role, email_verified_at) \
         VALUES ($1, $2, 'reviewer', now()) RETURNING id",
    )
    .bind(&email)
    .bind(&password_hash)
    .fetch_one(&mut *tx)
    .await?;
    let user_id: Uuid = row.try_get("id")?;

    sqlx::query(
        "INSERT INTO public.profiles (user_id, email, full_name, role, profile_completed) \
         VALUES ($1, $2, $3, 'reviewer', true)",
    )
    .bind(user_id)
    .bind(&email)
    .bind(full_name)
    .execute(&mut *tx)
    .await?;

    sqlx::query("INSERT INTO public.notification_preferences (user_id) VALUES ($1)")
        .bind(user_id)
        .execute(&mut *tx)
        .await?;

    tx.commit().await?;
    Ok((
        StatusCode::CREATED,
        Json(UserSummary {
            id: user_id,
            email,
            full_name: full_name.to_string(),
            role: "reviewer".to_string(),
            profile_completed: true,
        }),
    ))
}

pub async fn demote_reviewer(
    State(state): State<AppState>,
    headers: HeaderMap,
    Path(target_id): Path<Uuid>,
) -> Result<Json<MessageResponse>, AppError> {
    require_admin(&headers, &state.config.jwt_secret)?;

    let mut tx = state.pool.begin().await?;
    let updated = sqlx::query(
        "UPDATE auth.users SET role = 'authenticated', updated_at = now() \
         WHERE id = $1 AND role = 'reviewer' RETURNING id",
    )
    .bind(target_id)
    .fetch_optional(&mut *tx)
    .await?;

    if updated.is_none() {
        return Err(AppError::BadRequest("Reviewer account not found"));
    }

    sqlx::query("UPDATE public.profiles SET role = 'authenticated' WHERE user_id = $1")
        .bind(target_id)
        .execute(&mut *tx)
        .await?;

    sqlx::query(
        "UPDATE auth.refresh_tokens SET revoked_at = now() WHERE user_id = $1 AND revoked_at IS NULL",
    )
    .bind(target_id)
    .execute(&mut *tx)
    .await?;

    tx.commit().await?;
    Ok(Json(MessageResponse {
        message: "Reviewer role removed.",
    }))
}

fn require_admin(headers: &HeaderMap, secret: &str) -> Result<Uuid, AppError> {
    let header = headers
        .get(AUTHORIZATION)
        .and_then(|v| v.to_str().ok())
        .ok_or(AppError::Unauthorized("Missing authorization header"))?;
    let token = header
        .strip_prefix("Bearer ")
        .ok_or(AppError::Unauthorized("Invalid authorization scheme"))?;
    let claims = verify_access_token_claims(token, secret)?;
    if claims.role != "admin" {
        return Err(AppError::Unauthorized("Admin access required"));
    }
    Uuid::parse_str(&claims.sub).map_err(|_| AppError::Unauthorized("Invalid token subject"))
}

fn extract_bearer_user(headers: &HeaderMap, secret: &str) -> Result<Uuid, AppError> {
    let header = headers
        .get(AUTHORIZATION)
        .and_then(|v| v.to_str().ok())
        .ok_or(AppError::Unauthorized("Missing authorization header"))?;

    let token = header
        .strip_prefix("Bearer ")
        .ok_or(AppError::Unauthorized("Invalid authorization scheme"))?;

    verify_access_token(token, secret)
}

fn normalize_email(raw: &str) -> Result<String, AppError> {
    let email = raw.trim().to_lowercase();
    let parts: Vec<&str> = email.split('@').collect();
    if parts.len() != 2
        || parts[0].is_empty()
        || parts[1].is_empty()
        || !parts[1].contains('.')
        || email.len() > 254
    {
        return Err(AppError::BadRequest("Enter a valid email address"));
    }
    Ok(email)
}

fn validate_password(password: &str) -> Result<(), AppError> {
    if password.len() < 8 || password.len() > 128 {
        return Err(AppError::BadRequest(
            "Password must be between 8 and 128 characters",
        ));
    }
    Ok(())
}

fn hash_password(password: &str) -> Result<String, AppError> {
    let salt = SaltString::generate(&mut OsRng);
    Argon2::default()
        .hash_password(password.as_bytes(), &salt)
        .map(|h| h.to_string())
        .map_err(|e| AppError::Internal(format!("password hash failed: {e}")))
}

async fn issue_email_otp(
    tx: &mut sqlx::Transaction<'_, sqlx::Postgres>,
    user_id: Uuid,
    ttl_minutes: i64,
) -> Result<String, AppError> {
    sqlx::query("UPDATE auth.email_otps SET used_at = now() WHERE user_id = $1 AND used_at IS NULL")
        .bind(user_id)
        .execute(&mut **tx)
        .await?;

    let code = format!("{:06}", OsRng.gen_range(100_000..=999_999));
    let code_hash = hash_token(&format!("{user_id}:{code}"));
    let expires_at = Utc::now() + Duration::minutes(ttl_minutes);

    sqlx::query(
        "INSERT INTO auth.email_otps (user_id, code_hash, expires_at) VALUES ($1, $2, $3)",
    )
    .bind(user_id)
    .bind(&code_hash)
    .bind(expires_at)
    .execute(&mut **tx)
    .await?;

    Ok(code)
}

async fn deliver_otp_email(
    config: &Config,
    to_email: &str,
    full_name: &str,
    otp_code: &str,
) -> Result<Option<String>, AppError> {
    if let Some(host) = config.smtp_host.as_deref() {
        let email = Message::builder()
            .from(
                config
                    .smtp_from
                    .parse()
                    .map_err(|e| AppError::Internal(format!("invalid SMTP_FROM: {e}")))?,
            )
            .to(to_email
                .parse()
                .map_err(|_| AppError::BadRequest("Invalid recipient email"))?)
            .subject("Kode Verifikasi Akun Telkom-In-Competition")
            .header(ContentType::TEXT_PLAIN)
            .body(format!(
                "Halo {full_name},\n\nKode OTP verifikasi akun Telkom-In-Competition kamu adalah:\n\n{otp_code}\n\nKode ini berlaku selama {} menit. Jangan bagikan kode ini kepada siapa pun.",
                config.otp_ttl_minutes
            ))
            .map_err(|e| AppError::Internal(format!("email build failed: {e}")))?;

        let mut builder = AsyncSmtpTransport::<Tokio1Executor>::starttls_relay(host)
            .map_err(|e| AppError::Internal(format!("smtp relay error: {e}")))?
            .port(config.smtp_port);

        if let (Some(user), Some(pass)) =
            (config.smtp_username.as_deref(), config.smtp_password.as_deref())
        {
            builder = builder.credentials(Credentials::new(user.to_string(), pass.to_string()));
        }

        let mailer = builder.build();
        mailer
            .send(email)
            .await
            .map_err(|e| AppError::Internal(format!("smtp send failed: {e}")))?;

        tracing::info!("verification OTP email delivered via SMTP");
        return Ok(None);
    }

    tracing::info!("SMTP_HOST not configured; OTP issued in local development mode");
    if config.otp_dev_expose {
        Ok(Some(otp_code.to_string()))
    } else {
        Ok(None)
    }
}

#[derive(Deserialize)]
struct TurnstileVerifyResponse {
    success: bool,
}

async fn verify_turnstile(config: &Config, token: Option<&str>) -> Result<(), AppError> {
    let Some(secret) = config.turnstile_secret_key.as_deref() else {
        return Ok(());
    };
    let token = token
        .map(str::trim)
        .filter(|s| !s.is_empty() && s.len() <= 2048)
        .ok_or(AppError::BadRequest("Please complete the security verification."))?;

    let client = reqwest::Client::builder()
        .timeout(std::time::Duration::from_secs(10))
        .build()
        .map_err(|e| AppError::Internal(format!("turnstile http client error: {e}")))?;

    let resp = client
        .post("https://challenges.cloudflare.com/turnstile/v0/siteverify")
        .form(&[("secret", secret), ("response", token)])
        .send()
        .await
        .map_err(|e| AppError::Internal(format!("turnstile verify request failed: {e}")))?;

    let parsed: TurnstileVerifyResponse = resp
        .json()
        .await
        .map_err(|e| AppError::Internal(format!("turnstile parse error: {e}")))?;

    if !parsed.success {
        return Err(AppError::BadRequest(
            "Security verification failed. Please try again.",
        ));
    }
    Ok(())
}

async fn hash_password_async(password: String) -> Result<String, AppError> {
    tokio::task::spawn_blocking(move || hash_password(&password))
        .await
        .map_err(|e| AppError::Internal(format!("password hash task failed: {e}")))?
}

async fn verify_password_async(password: String, hash: String) -> Result<(), AppError> {
    tokio::task::spawn_blocking(move || verify_password(&password, &hash))
        .await
        .map_err(|e| AppError::Internal(format!("password verify task failed: {e}")))?
}

fn verify_password(password: &str, hash: &str) -> Result<(), AppError> {
    let parsed = PasswordHash::new(hash)
        .map_err(|e| AppError::Internal(format!("invalid stored password hash: {e}")))?;
    Argon2::default()
        .verify_password(password.as_bytes(), &parsed)
        .map_err(|_| AppError::Unauthorized("Invalid email or password"))
}
