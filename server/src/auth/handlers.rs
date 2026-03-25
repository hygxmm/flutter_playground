use axum::{Json, extract::State, http::HeaderMap};

use crate::auth::{
    models::{LoginRequest, LoginResponse, SendSmsRequest, SendSmsResponse, UserProfileResponse},
    service::AuthService,
};
use crate::error::ApiResult;

pub async fn send_sms_code(
    State(service): State<AuthService>,
    Json(payload): Json<SendSmsRequest>,
) -> ApiResult<Json<SendSmsResponse>> {
    let code = service.issue_sms_code(&payload.phone)?;

    Ok(Json(SendSmsResponse { code }))
}

pub async fn login_with_sms_code(
    State(service): State<AuthService>,
    Json(payload): Json<LoginRequest>,
) -> ApiResult<Json<LoginResponse>> {
    let session = service.login_with_sms_code(&payload.phone, &payload.code)?;

    Ok(Json(LoginResponse {
        token: session.token,
        user_id: session.user_id,
    }))
}

pub async fn get_user_profile(
    State(service): State<AuthService>,
    headers: HeaderMap,
) -> ApiResult<Json<UserProfileResponse>> {
    let raw_authorization = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok());
    let user = service.authenticate_authorization_header(raw_authorization)?;

    Ok(Json(UserProfileResponse {
        user_id: user.user_id,
        nickname: user.nickname,
        avatar: user.avatar,
        phone: user.phone,
    }))
}
