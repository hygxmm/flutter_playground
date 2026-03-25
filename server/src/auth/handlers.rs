use axum::{
    Json,
    extract::State,
    http::{HeaderMap, StatusCode},
};
use rand::Rng;

use crate::auth::{
    jwt::{decode_token, extract_bearer_token, generate_token},
    models::{LoginRequest, LoginResponse, SendSmsRequest, SendSmsResponse, UserProfileResponse},
    state::AuthState,
};

pub async fn send_sms_code(
    State(state): State<AuthState>,
    Json(payload): Json<SendSmsRequest>,
) -> Result<Json<SendSmsResponse>, StatusCode> {
    if payload.phone.trim().is_empty() {
        return Err(StatusCode::BAD_REQUEST);
    }

    let code = format!("{:06}", rand::thread_rng().gen_range(0..1_000_000));
    state.save_sms_code(payload.phone, code.clone());

    Ok(Json(SendSmsResponse { code }))
}

pub async fn login_with_sms_code(
    State(state): State<AuthState>,
    Json(payload): Json<LoginRequest>,
) -> Result<Json<LoginResponse>, StatusCode> {
    if payload.phone.trim().is_empty() || payload.code.trim().is_empty() {
        return Err(StatusCode::BAD_REQUEST);
    }

    if !state.verify_sms_code(&payload.phone, &payload.code) {
        return Err(StatusCode::UNAUTHORIZED);
    }

    let user = state.find_or_create_user_by_phone(&payload.phone);
    let token = generate_token(state.jwt_secret.as_str(), &user.user_id, &user.phone)
        .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?;

    Ok(Json(LoginResponse {
        token,
        user_id: user.user_id,
    }))
}

pub async fn get_user_profile(
    State(state): State<AuthState>,
    headers: HeaderMap,
) -> Result<Json<UserProfileResponse>, StatusCode> {
    let raw_authorization = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok());
    let Some(token) = extract_bearer_token(raw_authorization) else {
        return Err(StatusCode::UNAUTHORIZED);
    };

    let claims =
        decode_token(state.jwt_secret.as_str(), token).map_err(|_| StatusCode::UNAUTHORIZED)?;
    let user = state
        .get_user_by_id(&claims.sub)
        .ok_or(StatusCode::UNAUTHORIZED)?;

    Ok(Json(UserProfileResponse {
        user_id: user.user_id,
        nickname: user.nickname,
        avatar: user.avatar,
        phone: user.phone,
    }))
}
