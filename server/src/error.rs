use axum::{
    http::StatusCode,
    response::{IntoResponse, Response},
};

use crate::auth::service::AuthServiceError;

pub type AppResult<T> = Result<T, AppError>;
pub type ApiResult<T> = Result<T, ApiError>;

#[derive(Debug, Clone, Eq, PartialEq)]
pub enum AppError {
    BadRequest,
    Unauthorized,
    Conflict,
    Internal,
}

#[derive(Debug, Clone, Eq, PartialEq)]
pub struct ApiError {
    status: StatusCode,
}

impl ApiError {
    pub fn status(&self) -> StatusCode {
        self.status
    }
}

impl From<AppError> for ApiError {
    fn from(value: AppError) -> Self {
        let status = match value {
            AppError::BadRequest => StatusCode::BAD_REQUEST,
            AppError::Unauthorized => StatusCode::UNAUTHORIZED,
            AppError::Conflict => StatusCode::CONFLICT,
            AppError::Internal => StatusCode::INTERNAL_SERVER_ERROR,
        };

        Self { status }
    }
}

impl From<AuthServiceError> for AppError {
    fn from(value: AuthServiceError) -> Self {
        match value {
            AuthServiceError::BadRequest => AppError::BadRequest,
            AuthServiceError::Unauthorized => AppError::Unauthorized,
            AuthServiceError::Conflict => AppError::Conflict,
            AuthServiceError::Internal => AppError::Internal,
        }
    }
}

impl From<AuthServiceError> for ApiError {
    fn from(value: AuthServiceError) -> Self {
        AppError::from(value).into()
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        self.status.into_response()
    }
}
