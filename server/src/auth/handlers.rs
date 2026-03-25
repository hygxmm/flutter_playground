use axum::{Json, extract::State, http::HeaderMap};

use crate::auth::{
    models::{
        ChangePasswordRequest, LoginRequest, LoginResponse, PasswordLoginRequest, SendSmsRequest,
        SendSmsResponse, SetPasswordRequest, UserProfileResponse,
    },
    service::AuthService,
};
use crate::error::ApiResult;

pub async fn send_sms_code(
    State(service): State<AuthService>,
    Json(payload): Json<SendSmsRequest>,
) -> ApiResult<Json<SendSmsResponse>> {
    let code = service.issue_sms_code(&payload.phone).await?;

    Ok(Json(SendSmsResponse { code }))
}

pub async fn login_with_sms_code(
    State(service): State<AuthService>,
    Json(payload): Json<LoginRequest>,
) -> ApiResult<Json<LoginResponse>> {
    if payload.login_type.as_deref().unwrap_or("sms_code") != "sms_code" {
        return Err(crate::auth::service::AuthServiceError::BadRequest.into());
    }

    let session = service
        .login_with_sms_code(&payload.phone, &payload.code)
        .await?;

    Ok(Json(LoginResponse {
        token: session.token,
        user_id: session.user_id,
        must_set_password: session.must_set_password,
    }))
}

pub async fn get_user_profile(
    State(service): State<AuthService>,
    headers: HeaderMap,
) -> ApiResult<Json<UserProfileResponse>> {
    let raw_authorization = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok());
    let user = service
        .authenticate_authorization_header(raw_authorization)
        .await?;
    let has_password = service.has_password(&user.user_id).await?;

    Ok(Json(UserProfileResponse {
        user_id: user.user_id,
        nickname: user.nickname,
        avatar: user.avatar,
        phone: user.phone,
        has_password,
    }))
}

pub async fn login_with_password(
    State(service): State<AuthService>,
    Json(payload): Json<PasswordLoginRequest>,
) -> ApiResult<Json<LoginResponse>> {
    let session = service
        .login_with_password(&payload.phone, &payload.password)
        .await?;

    Ok(Json(LoginResponse {
        token: session.token,
        user_id: session.user_id,
        must_set_password: session.must_set_password,
    }))
}

pub async fn set_password(
    State(service): State<AuthService>,
    headers: HeaderMap,
    Json(payload): Json<SetPasswordRequest>,
) -> ApiResult<axum::http::StatusCode> {
    let raw_authorization = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok());
    let user = service
        .authenticate_authorization_header(raw_authorization)
        .await?;

    service
        .set_password(&user.user_id, &payload.password)
        .await?;

    Ok(axum::http::StatusCode::NO_CONTENT)
}

pub async fn change_password(
    State(service): State<AuthService>,
    headers: HeaderMap,
    Json(payload): Json<ChangePasswordRequest>,
) -> ApiResult<axum::http::StatusCode> {
    let raw_authorization = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok());
    let user = service
        .authenticate_authorization_header(raw_authorization)
        .await?;

    service
        .change_password(
            &user.user_id,
            &payload.current_password,
            &payload.new_password,
        )
        .await?;

    Ok(axum::http::StatusCode::NO_CONTENT)
}
