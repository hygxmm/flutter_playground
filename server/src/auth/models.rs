use serde::{Deserialize, Serialize};

#[derive(Deserialize)]
pub struct SendSmsRequest {
    pub phone: String,
}

#[derive(Serialize)]
pub struct SendSmsResponse {
    pub code: String,
}

#[derive(Deserialize)]
pub struct LoginRequest {
    #[serde(default)]
    pub login_type: Option<String>,
    pub phone: String,
    pub code: String,
}

#[derive(Serialize)]
pub struct LoginResponse {
    pub token: String,
    pub user_id: String,
    pub must_set_password: bool,
}

#[derive(Deserialize)]
pub struct PasswordLoginRequest {
    pub phone: String,
    pub password: String,
}

#[derive(Deserialize)]
pub struct SetPasswordRequest {
    pub password: String,
}

#[derive(Deserialize)]
pub struct ChangePasswordRequest {
    pub current_password: String,
    pub new_password: String,
}

#[derive(Clone)]
pub struct SmsCodeRecord {
    pub code: String,
    pub expires_at_epoch_secs: u64,
}

#[derive(Clone)]
pub struct MockUser {
    pub user_id: String,
    pub nickname: String,
    pub avatar: String,
    pub phone: String,
}

#[derive(Serialize)]
pub struct UserProfileResponse {
    pub user_id: String,
    pub nickname: String,
    pub avatar: String,
    pub phone: String,
    pub has_password: bool,
}
