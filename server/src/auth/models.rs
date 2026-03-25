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
    pub phone: String,
    pub code: String,
}

#[derive(Serialize)]
pub struct LoginResponse {
    pub token: String,
    pub user_id: String,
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
}
