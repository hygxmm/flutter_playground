use axum::{Router, routing::get};

use crate::{app::AppState, system::handlers::get_version, ws::ws_handler};

pub fn router() -> Router<AppState> {
    Router::new()
        .route("/v", get(get_version))
        .route("/ws", get(ws_handler))
}
