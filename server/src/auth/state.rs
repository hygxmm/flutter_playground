use std::{
    collections::HashMap,
    sync::{Arc, RwLock},
    time::{Duration, SystemTime, UNIX_EPOCH},
};

use crate::auth::models::{MockUser, SmsCodeRecord};

const DEFAULT_AVATAR_URL: &str = "https://static.flashim.example.com/avatar/default.png";

#[derive(Default)]
pub struct AuthStore {
    pub sms_codes: HashMap<String, SmsCodeRecord>,
    pub users_by_phone: HashMap<String, MockUser>,
    pub users_by_id: HashMap<String, MockUser>,
    pub next_user_id: u64,
}

#[derive(Clone)]
pub struct AuthState {
    pub store: Arc<RwLock<AuthStore>>,
    pub jwt_secret: Arc<String>,
}

impl Default for AuthState {
    fn default() -> Self {
        Self::new()
    }
}

impl AuthState {
    pub fn new() -> Self {
        Self {
            store: Arc::new(RwLock::new(AuthStore::default())),
            jwt_secret: Arc::new(
                std::env::var("JWT_SECRET").unwrap_or_else(|_| "playground-jwt-secret".to_string()),
            ),
        }
    }

    pub fn save_sms_code(&self, phone: String, code: String) {
        let mut store = self.store.write().unwrap();
        store.sms_codes.insert(
            phone,
            SmsCodeRecord {
                code,
                expires_at_epoch_secs: current_epoch_secs() + Duration::from_secs(300).as_secs(),
            },
        );
    }

    pub fn verify_sms_code(&self, phone: &str, code: &str) -> bool {
        let store = self.store.read().unwrap();
        let Some(record) = store.sms_codes.get(phone) else {
            return false;
        };

        record.code == code && record.expires_at_epoch_secs >= current_epoch_secs()
    }

    pub fn find_or_create_user_by_phone(&self, phone: &str) -> MockUser {
        let mut store = self.store.write().unwrap();

        if let Some(user) = store.users_by_phone.get(phone) {
            return user.clone();
        }

        store.next_user_id += 1;
        let user = MockUser {
            user_id: format!("user-{}", store.next_user_id),
            nickname: phone.to_string(),
            avatar: DEFAULT_AVATAR_URL.to_string(),
            phone: phone.to_string(),
        };

        store.users_by_phone.insert(phone.to_string(), user.clone());
        store.users_by_id.insert(user.user_id.clone(), user.clone());

        user
    }

    pub fn get_user_by_id(&self, user_id: &str) -> Option<MockUser> {
        let store = self.store.read().unwrap();
        store.users_by_id.get(user_id).cloned()
    }
}

fn current_epoch_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
