use axum::{
    Router,
    routing::{get, post},
};

use crate::{
    app::AppState,
    auth::handlers::{get_user_profile, login_with_sms_code, send_sms_code},
};

pub fn router() -> Router<AppState> {
    Router::new()
        .route("/auth/sms", post(send_sms_code))
        .route("/auth/login", post(login_with_sms_code))
        .route("/user/profile", get(get_user_profile))
}
