use serde::Serialize;

#[derive(Serialize)]
pub struct ConversationItem {
    pub title: String,
    #[serde(rename = "lastMsg")]
    pub last_msg: String,
    pub time: String,
}
