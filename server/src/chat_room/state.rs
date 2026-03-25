use std::{
    collections::HashMap,
    sync::Arc,
    time::{SystemTime, UNIX_EPOCH},
};

use tokio::sync::{Mutex, mpsc};

use crate::{auth::models::MockUser, chat_room::protocol::ChatRoomServerMessage};

#[derive(Default)]
struct ChatRoomStore {
    next_connection_id: u64,
    next_message_id: u64,
    clients: HashMap<u64, ChatRoomClient>,
}

#[derive(Clone)]
struct ChatRoomClient {
    sender: mpsc::UnboundedSender<String>,
}

#[derive(Clone, Default)]
pub struct ChatRoomState {
    store: Arc<Mutex<ChatRoomStore>>,
}

impl ChatRoomState {
    pub fn new() -> Self {
        Self::default()
    }

    pub async fn register_connection(&self, sender: mpsc::UnboundedSender<String>) -> u64 {
        let mut store = self.store.lock().await;
        store.next_connection_id += 1;
        let connection_id = store.next_connection_id;
        store
            .clients
            .insert(connection_id, ChatRoomClient { sender });
        connection_id
    }

    pub async fn remove_connection(&self, connection_id: u64) {
        let mut store = self.store.lock().await;
        store.clients.remove(&connection_id);
    }

    pub async fn broadcast_chat_message(
        &self,
        user: &MockUser,
        content: &str,
    ) -> Result<(), serde_json::Error> {
        let payload = {
            let mut store = self.store.lock().await;
            store.next_message_id += 1;
            ChatRoomServerMessage::ChatMessage {
                message_id: format!("message-{}", store.next_message_id),
                user_id: user.user_id.clone(),
                nickname: user.nickname.clone(),
                content: content.to_string(),
                sent_at: current_epoch_secs(),
            }
            .to_json()?
        };

        self.broadcast_raw(payload).await;
        Ok(())
    }

    pub async fn send_to_connection(
        &self,
        connection_id: u64,
        message: ChatRoomServerMessage,
    ) -> Result<(), serde_json::Error> {
        let payload = message.to_json()?;
        let mut store = self.store.lock().await;

        let should_remove = store
            .clients
            .get(&connection_id)
            .is_none_or(|client| client.sender.send(payload).is_err());

        if should_remove {
            store.clients.remove(&connection_id);
        }

        Ok(())
    }

    async fn broadcast_raw(&self, payload: String) {
        let mut store = self.store.lock().await;
        store
            .clients
            .retain(|_, client| client.sender.send(payload.clone()).is_ok());
    }
}

fn current_epoch_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
