use axum::{Router, extract::FromRef};
use std::sync::Arc;

use crate::auth::{router::router as auth_router, service::AuthService, state::AuthState};
use crate::chat_room::{
    router::router as chat_room_router, service::ChatRoomService, state::ChatRoomState,
};
use crate::config::AppConfig;
use crate::conversation::router::router as conversation_router;
use crate::db::{DatabasePool, new_pool};
use crate::system::router::router as system_router;
use crate::update::router::router as update_router;

#[derive(Clone)]
pub struct AppState {
    pub auth_state: AuthState,
    pub chat_room_state: ChatRoomState,
    pub db_pool: DatabasePool,
    pub config: Arc<AppConfig>,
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

impl FromRef<AppState> for DatabasePool {
    fn from_ref(input: &AppState) -> Self {
        input.db_pool.clone()
    }
}

impl FromRef<AppState> for AuthService {
    fn from_ref(input: &AppState) -> Self {
        AuthService::new(input.db_pool.clone(), input.config.jwt_secret.clone())
    }
}

impl FromRef<AppState> for ChatRoomService {
    fn from_ref(input: &AppState) -> Self {
        ChatRoomService::new(input.chat_room_state.clone())
    }
}

impl FromRef<AppState> for AppConfig {
    fn from_ref(input: &AppState) -> Self {
        input.config.as_ref().clone()
    }
}

impl Default for AppState {
    fn default() -> Self {
        Self::new()
    }
}

impl AppState {
    pub fn new() -> Self {
        Self::from_config(AppConfig::default())
    }

    pub fn from_config(config: AppConfig) -> Self {
        let db_pool = new_pool(config.database_url.as_str()).expect("数据库连接池初始化失败");

        Self::from_config_with_pool(config, db_pool)
    }

    pub fn from_config_with_pool(config: AppConfig, db_pool: DatabasePool) -> Self {
        let config = Arc::new(config);

        Self {
            auth_state: AuthState::new(),
            chat_room_state: ChatRoomState::new(),
            db_pool,
            config,
        }
    }
}

pub fn app() -> Router {
    app_with_state(AppState::new())
}

pub fn app_with_state(state: AppState) -> Router {
    let router: Router<AppState> = Router::new()
        .merge(system_router())
        .merge(auth_router())
        .merge(chat_room_router())
        .merge(conversation_router())
        .merge(update_router());

    router.with_state(state)
}
