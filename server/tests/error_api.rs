use axum::{http::StatusCode, response::IntoResponse};
use server::{
    auth::service::AuthServiceError,
    error::{ApiError, AppError},
};

#[test]
fn auth_bad_request_maps_to_http_400() {
    let response = ApiError::from(AppError::from(AuthServiceError::BadRequest)).into_response();

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[test]
fn auth_unauthorized_maps_to_http_401() {
    let response = ApiError::from(AppError::from(AuthServiceError::Unauthorized)).into_response();

    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[test]
fn auth_conflict_maps_to_http_409() {
    let response = ApiError::from(AppError::from(AuthServiceError::Conflict)).into_response();

    assert_eq!(response.status(), StatusCode::CONFLICT);
}

#[test]
fn auth_internal_maps_to_http_500() {
    let response = ApiError::from(AppError::from(AuthServiceError::Internal)).into_response();

    assert_eq!(response.status(), StatusCode::INTERNAL_SERVER_ERROR);
}
