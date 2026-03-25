use axum::{Router, routing::get};

use crate::{app::AppState, chat_room::handler::chat_room_ws_handler};

pub fn router() -> Router<AppState> {
    Router::new().route("/chat_room/ws", get(chat_room_ws_handler))
}
