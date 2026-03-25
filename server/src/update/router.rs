use axum::{Router, routing::get};

use crate::{app::AppState, update::handlers::get_app_update};

pub fn router() -> Router<AppState> {
    Router::new().route("/app/update", get(get_app_update))
}
