use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine};
use chrono::Utc;
use jsonwebtoken::{decode, encode, Algorithm, DecodingKey, EncodingKey, Header, Validation};
use rand::RngCore;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use uuid::Uuid;

use crate::error::AppError;

#[derive(Debug, Serialize, Deserialize)]
pub struct Claims {
    pub sub: String,
    pub role: String,
    pub iat: i64,
    pub exp: i64,
}

pub fn issue_access_token(
    user_id: Uuid,
    role: &str,
    secret: &str,
    ttl_seconds: i64,
) -> Result<(String, i64), AppError> {
    let now = Utc::now().timestamp();
    let exp = now + ttl_seconds;
    let claims = Claims {
        sub: user_id.to_string(),
        role: role.to_string(),
        iat: now,
        exp,
    };

    let token = encode(
        &Header::new(Algorithm::HS256),
        &claims,
        &EncodingKey::from_secret(secret.as_bytes()),
    )
    .map_err(|e| AppError::Internal(format!("jwt encode failed: {e}")))?;

    Ok((token, exp))
}

pub fn verify_access_token_claims(token: &str, secret: &str) -> Result<Claims, AppError> {
    let mut validation = Validation::new(Algorithm::HS256);
    validation.validate_exp = true;

    let data = decode::<Claims>(
        token,
        &DecodingKey::from_secret(secret.as_bytes()),
        &validation,
    )
    .map_err(|_| AppError::Unauthorized("Invalid or expired token"))?;

    if data.claims.role != "authenticated"
        && data.claims.role != "reviewer"
        && data.claims.role != "admin"
    {
        return Err(AppError::Unauthorized("Invalid token role"));
    }

    Ok(data.claims)
}

pub fn verify_access_token(token: &str, secret: &str) -> Result<Uuid, AppError> {
    let claims = verify_access_token_claims(token, secret)?;
    Uuid::parse_str(&claims.sub).map_err(|_| AppError::Unauthorized("Invalid token subject"))
}

pub fn generate_opaque_token() -> String {
    let mut bytes = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut bytes);
    URL_SAFE_NO_PAD.encode(bytes)
}

pub fn hash_token(raw: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(raw.as_bytes());
    hex::encode(hasher.finalize())
}
