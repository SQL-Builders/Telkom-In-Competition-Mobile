use axum::{
    http::StatusCode,
    response::{IntoResponse, Response},
    Json,
};
use serde::Serialize;

#[derive(Debug)]
pub enum AppError {
    BadRequest(&'static str),
    Unauthorized(&'static str),
    Forbidden(&'static str),
    Conflict(&'static str),
    TooManyRequests(&'static str),
    Internal(String),
}

#[derive(Serialize)]
struct ErrorBody {
    error: &'static str,
}

impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        match self {
            AppError::BadRequest(msg) => (StatusCode::BAD_REQUEST, Json(ErrorBody { error: msg })).into_response(),
            AppError::Unauthorized(msg) => (StatusCode::UNAUTHORIZED, Json(ErrorBody { error: msg })).into_response(),
            AppError::Forbidden(msg) => (StatusCode::FORBIDDEN, Json(ErrorBody { error: msg })).into_response(),
            AppError::Conflict(msg) => (StatusCode::CONFLICT, Json(ErrorBody { error: msg })).into_response(),
            AppError::TooManyRequests(msg) => (StatusCode::TOO_MANY_REQUESTS, Json(ErrorBody { error: msg })).into_response(),
            AppError::Internal(detail) => {
                tracing::error!(error = %detail, "internal server error");
                (
                    StatusCode::INTERNAL_SERVER_ERROR,
                    Json(ErrorBody {
                        error: "Internal server error",
                    }),
                )
                    .into_response()
            }
        }
    }
}

impl From<sqlx::Error> for AppError {
    fn from(err: sqlx::Error) -> Self {
        AppError::Internal(err.to_string())
    }
}
