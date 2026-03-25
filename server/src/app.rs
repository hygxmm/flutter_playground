use axum::{
    Json, Router,
    extract::FromRef,
    extract::Query,
    routing::{get, post},
};
use serde::Serialize;

use crate::auth::{
    handlers::{get_user_profile, login_with_sms_code, send_sms_code},
    state::AuthState,
};
use crate::chat_room::{handler::chat_room_ws_handler, state::ChatRoomState};
use crate::system_info::version_info;
use crate::update::{UpdateQuery, UpdateResponse, resolve_update_response};
use crate::ws::ws_handler;

#[derive(Serialize)]
struct ConversationItem {
    title: String,
    #[serde(rename = "lastMsg")]
    last_msg: String,
    time: String,
}

#[derive(Serialize)]
struct VersionResponse {
    name: &'static str,
    version: &'static str,
}

#[derive(Clone)]
pub struct AppState {
    pub auth_state: AuthState,
    pub chat_room_state: ChatRoomState,
}

impl FromRef<AppState> for AuthState {
    fn from_ref(input: &AppState) -> Self {
        input.auth_state.clone()
    }
}

impl FromRef<AppState> for ChatRoomState {
    fn from_ref(input: &AppState) -> Self {
        input.chat_room_state.clone()
    }
}

impl Default for AppState {
    fn default() -> Self {
        Self::new()
    }
}

impl AppState {
    pub fn new() -> Self {
        Self {
            auth_state: AuthState::new(),
            chat_room_state: ChatRoomState::new(),
        }
    }
}

pub fn app() -> Router {
    app_with_state(AppState::new())
}

pub fn app_with_state(state: AppState) -> Router {
    let router: Router<AppState> = Router::new()
        .route("/v", get(get_version))
        .route("/conversation", get(get_conversations))
        .route("/app/update", get(get_app_update))
        .route("/ws", get(ws_handler))
        .route("/chat_room/ws", get(chat_room_ws_handler))
        .route("/auth/sms", post(send_sms_code))
        .route("/auth/login", post(login_with_sms_code))
        .route("/user/profile", get(get_user_profile));

    router.with_state(state)
}

async fn get_version() -> Json<VersionResponse> {
    let info = version_info();

    Json(VersionResponse {
        name: info.name,
        version: info.version,
    })
}

async fn get_conversations() -> Json<Vec<ConversationItem>> {
    Json(build_mock_conversations())
}

async fn get_app_update(Query(query): Query<UpdateQuery>) -> Json<UpdateResponse> {
    Json(resolve_update_response(query))
}

fn build_mock_conversations() -> Vec<ConversationItem> {
    (1..=20)
        .map(|index| ConversationItem {
            title: format!("模拟会话 {index}"),
            last_msg: format!("这是第 {index} 条会话的最后一条消息"),
            time: format!(
                "2026-03-18 {:02}:{:02}",
                8 + (index - 1) / 2,
                ((index - 1) % 2) * 30
            ),
        })
        .collect()
}
