use axum::Json;

use crate::conversation::models::ConversationItem;

pub async fn get_conversations() -> Json<Vec<ConversationItem>> {
    Json(build_mock_conversations())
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
