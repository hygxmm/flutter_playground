use axum::extract::FromRef;
use tokio::sync::mpsc;

use crate::{
    auth::models::MockUser,
    chat_room::{protocol::ChatRoomServerMessage, state::ChatRoomState},
};

#[derive(Clone)]
pub struct ChatRoomService {
    state: ChatRoomState,
}

impl ChatRoomService {
    pub fn new(state: ChatRoomState) -> Self {
        Self { state }
    }

    pub async fn register_connection(&self, sender: mpsc::UnboundedSender<String>) -> u64 {
        self.state.register_connection(sender).await
    }

    pub async fn remove_connection(&self, connection_id: u64) {
        self.state.remove_connection(connection_id).await;
    }

    pub async fn send_auth_ok(
        &self,
        connection_id: u64,
        user_id: &str,
    ) -> Result<(), serde_json::Error> {
        self.state
            .send_to_connection(
                connection_id,
                ChatRoomServerMessage::AuthOk {
                    user_id: user_id.to_string(),
                },
            )
            .await
    }

    pub async fn send_auth_fail(
        &self,
        outgoing_tx: &mpsc::UnboundedSender<String>,
        reason: &str,
    ) -> Result<(), serde_json::Error> {
        let payload = ChatRoomServerMessage::auth_fail(reason).to_json()?;
        let _ = outgoing_tx.send(payload);
        Ok(())
    }

    pub async fn send_pong(
        &self,
        connection_id: u64,
        timestamp: u64,
    ) -> Result<(), serde_json::Error> {
        self.state
            .send_to_connection(connection_id, ChatRoomServerMessage::Pong { timestamp })
            .await
    }

    pub async fn broadcast_user_message(
        &self,
        user: &MockUser,
        content: &str,
    ) -> Result<bool, serde_json::Error> {
        let normalized_content = content.trim();
        if normalized_content.is_empty() {
            return Ok(false);
        }

        self.state
            .broadcast_chat_message(user, normalized_content)
            .await?;

        Ok(true)
    }
}

impl FromRef<ChatRoomState> for ChatRoomService {
    fn from_ref(input: &ChatRoomState) -> Self {
        Self::new(input.clone())
    }
}
