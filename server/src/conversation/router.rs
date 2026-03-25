use axum::{Router, routing::get};

use crate::{app::AppState, conversation::handlers::get_conversations};

pub fn router() -> Router<AppState> {
    Router::new().route("/conversation", get(get_conversations))
}
