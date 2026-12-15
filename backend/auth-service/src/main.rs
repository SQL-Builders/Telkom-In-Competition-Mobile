mod auth;
mod config;
mod error;
mod jwt;

use axum::{
    routing::{delete, get, post},
    Router,
};
use sqlx::postgres::PgPoolOptions;
use tokio::net::TcpListener;
use tracing_subscriber::EnvFilter;

use crate::{auth::AppState, config::Config};

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt()
        .with_env_filter(EnvFilter::from_default_env())
        .init();

    let config = Config::from_env().expect("invalid configuration");

    let pool = PgPoolOptions::new()
        .max_connections(10)
        .connect(&config.database_url)
        .await
        .expect("failed to connect to PostgreSQL");

    if let Err(err) = auth::ensure_bootstrap_admin(&pool, &config).await {
        tracing::warn!(error = ?err, "bootstrap admin setup skipped");
    }

    let state = AppState {
        pool,
        config: config.clone(),
    };

    let app = Router::new()
        .route("/auth/health", get(auth::health))
        .route("/auth/register", post(auth::register))
        .route("/auth/verify-otp", post(auth::verify_otp))
        .route("/auth/resend-otp", post(auth::resend_otp))
        .route("/auth/login", post(auth::login))
        .route("/auth/refresh", post(auth::refresh))
        .route("/auth/logout", post(auth::logout))
        .route("/auth/me", get(auth::me))
        .route("/auth/forgot-password", post(auth::forgot_password))
        .route("/auth/reset-password", post(auth::reset_password))
        .route("/auth/admin/reviewers", post(auth::create_reviewer))
        .route("/auth/admin/reviewers/{id}", delete(auth::demote_reviewer))
        .with_state(state);

    let listener = TcpListener::bind(&config.bind_addr)
        .await
        .expect("failed to bind TCP listener");

    tracing::info!(addr = %config.bind_addr, "auth-service listening");
    axum::serve(listener, app)
        .with_graceful_shutdown(shutdown_signal())
        .await
        .expect("server error");
}

async fn shutdown_signal() {
    let _ = tokio::signal::ctrl_c().await;
    tracing::info!("shutdown signal received");
}
