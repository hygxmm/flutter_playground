use axum::{
    Router,
    routing::{get, post},
};

use crate::{
    app::AppState,
    auth::handlers::{
        change_password, get_user_profile, login_with_password, login_with_sms_code, send_sms_code,
        set_password,
    },
};

pub fn router() -> Router<AppState> {
    Router::new()
        .route("/auth/sms", post(send_sms_code))
        .route("/auth/login", post(login_with_sms_code))
        .route("/auth/password/login", post(login_with_password))
        .route("/auth/password/set", post(set_password))
        .route("/auth/password/change", post(change_password))
        .route("/user/profile", get(get_user_profile))
}
