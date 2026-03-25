use std::time::Duration;

use serde_json::Value;
use server::{
    auth::models::MockUser,
    chat_room::{service::ChatRoomService, state::ChatRoomState},
};
use tokio::{sync::mpsc, time::timeout};

#[tokio::test]
async fn send_auth_ok_pushes_message_to_registered_connection() {
    let service = ChatRoomService::new(ChatRoomState::new());
    let (sender, mut receiver) = mpsc::unbounded_channel::<String>();
    let connection_id = service.register_connection(sender).await;

    service
        .send_auth_ok(connection_id, "user-1")
        .await
        .expect("发送 AUTH_OK 应成功");

    let payload = receiver.recv().await.expect("应收到 AUTH_OK 消息");
    let value: Value = serde_json::from_str(&payload).unwrap();

    assert_eq!(value["type"], "AUTH_OK");
    assert_eq!(value["userId"], "user-1");
}

#[tokio::test]
async fn broadcast_user_message_sends_chat_message_payload() {
    let service = ChatRoomService::new(ChatRoomState::new());
    let (sender, mut receiver) = mpsc::unbounded_channel::<String>();
    let _connection_id = service.register_connection(sender).await;

    service
        .broadcast_user_message(&mock_user("user-8", "小李"), "hello room")
        .await
        .expect("广播聊天消息应成功");

    let payload = receiver.recv().await.expect("应收到广播消息");
    let value: Value = serde_json::from_str(&payload).unwrap();

    assert_eq!(value["type"], "CHAT_MESSAGE");
    assert_eq!(value["userId"], "user-8");
    assert_eq!(value["nickname"], "小李");
    assert_eq!(value["content"], "hello room");
}

#[tokio::test]
async fn broadcast_user_message_ignores_blank_content() {
    let service = ChatRoomService::new(ChatRoomState::new());
    let (sender, mut receiver) = mpsc::unbounded_channel::<String>();
    let _connection_id = service.register_connection(sender).await;

    let delivered = service
        .broadcast_user_message(&mock_user("user-9", "小王"), "   ")
        .await
        .expect("空白消息应被正常忽略");

    assert!(!delivered);
    assert!(
        timeout(Duration::from_millis(50), receiver.recv())
            .await
            .is_err()
    );
}

fn mock_user(user_id: &str, nickname: &str) -> MockUser {
    MockUser {
        user_id: user_id.to_string(),
        nickname: nickname.to_string(),
        avatar: "https://static.flashim.example.com/avatar/default.png".to_string(),
        phone: "13800139009".to_string(),
    }
}
