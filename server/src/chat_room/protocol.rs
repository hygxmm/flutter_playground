use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
#[serde(tag = "type")]
pub enum ChatRoomClientMessage {
    #[serde(rename = "AUTH")]
    Auth { token: String },
    #[serde(rename = "PING")]
    Ping { timestamp: Option<u64> },
    #[serde(rename = "CHAT_SEND")]
    ChatSend { content: String },
}

#[derive(Clone, Debug, Serialize)]
#[serde(tag = "type")]
pub enum ChatRoomServerMessage {
    #[serde(rename = "AUTH_OK")]
    AuthOk {
        #[serde(rename = "userId")]
        user_id: String,
    },
    #[serde(rename = "AUTH_FAIL")]
    AuthFail { reason: String },
    #[serde(rename = "PONG")]
    Pong { timestamp: u64 },
    #[serde(rename = "CHAT_MESSAGE")]
    ChatMessage {
        #[serde(rename = "messageId")]
        message_id: String,
        #[serde(rename = "userId")]
        user_id: String,
        nickname: String,
        content: String,
        #[serde(rename = "sentAt")]
        sent_at: u64,
    },
    #[serde(rename = "SYSTEM_NOTICE")]
    SystemNotice { content: String },
}

impl ChatRoomServerMessage {
    pub fn auth_fail(reason: impl Into<String>) -> Self {
        Self::AuthFail {
            reason: reason.into(),
        }
    }

    pub fn to_json(&self) -> Result<String, serde_json::Error> {
        serde_json::to_string(self)
    }
}
