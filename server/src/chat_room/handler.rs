use std::time::{SystemTime, UNIX_EPOCH};

use axum::{
    extract::{
        State,
        ws::{Message, WebSocket, WebSocketUpgrade},
    },
    response::Response,
};
use futures_util::{SinkExt, StreamExt};
use tokio::sync::mpsc;

use crate::{
    auth::{jwt::decode_token, models::MockUser, state::AuthState},
    chat_room::{
        protocol::{ChatRoomClientMessage, ChatRoomServerMessage},
        state::ChatRoomState,
    },
};

pub async fn chat_room_ws_handler(
    State(auth_state): State<AuthState>,
    State(chat_room_state): State<ChatRoomState>,
    upgrade: WebSocketUpgrade,
) -> Response {
    upgrade.on_upgrade(move |socket| handle_socket(socket, auth_state, chat_room_state))
}

async fn handle_socket(socket: WebSocket, auth_state: AuthState, chat_room_state: ChatRoomState) {
    println!("聊天室 WebSocket 连接已建立");

    let (mut sender, mut receiver) = socket.split();
    let (outgoing_tx, mut outgoing_rx) = mpsc::unbounded_channel::<String>();

    let writer = tokio::spawn(async move {
        while let Some(payload) = outgoing_rx.recv().await {
            if sender.send(Message::Text(payload.into())).await.is_err() {
                break;
            }
        }
    });

    let mut current_user: Option<MockUser> = None;
    let mut connection_id: Option<u64> = None;

    while let Some(result) = receiver.next().await {
        match result {
            Ok(Message::Text(text)) => {
                let parsed = serde_json::from_str::<ChatRoomClientMessage>(&text);
                let Ok(message) = parsed else {
                    let _ = send_auth_fail(&outgoing_tx, "消息格式不合法").await;
                    break;
                };

                if current_user.is_none() {
                    match message {
                        ChatRoomClientMessage::Auth { token } => {
                            let Some(user) = authenticate_user(&auth_state, &token) else {
                                let _ = send_auth_fail(&outgoing_tx, "Token 无效或已过期").await;
                                break;
                            };

                            let registered_connection_id = chat_room_state
                                .register_connection(outgoing_tx.clone())
                                .await;

                            if chat_room_state
                                .send_to_connection(
                                    registered_connection_id,
                                    ChatRoomServerMessage::AuthOk {
                                        user_id: user.user_id.clone(),
                                    },
                                )
                                .await
                                .is_err()
                            {
                                break;
                            }

                            connection_id = Some(registered_connection_id);
                            current_user = Some(user);
                        }
                        _ => {
                            let _ = send_auth_fail(&outgoing_tx, "请先完成聊天室鉴权").await;
                            break;
                        }
                    }
                    continue;
                }

                match message {
                    ChatRoomClientMessage::Auth { .. } => {
                        let _ = send_auth_fail(&outgoing_tx, "聊天室连接已完成鉴权").await;
                        break;
                    }
                    ChatRoomClientMessage::Ping { timestamp } => {
                        let pong = ChatRoomServerMessage::Pong {
                            timestamp: timestamp.unwrap_or_else(current_epoch_secs),
                        };
                        if let Some(id) = connection_id {
                            let _ = chat_room_state.send_to_connection(id, pong).await;
                        }
                    }
                    ChatRoomClientMessage::ChatSend { content } => {
                        let normalized_content = content.trim();
                        if normalized_content.is_empty() {
                            continue;
                        }

                        if let Some(user) = current_user.as_ref() {
                            let _ = chat_room_state
                                .broadcast_chat_message(user, normalized_content)
                                .await;
                        }
                    }
                }
            }
            Ok(Message::Close(_)) => {
                break;
            }
            Ok(_) => {}
            Err(error) => {
                println!("聊天室 WebSocket 消息处理失败: {error}");
                break;
            }
        }
    }

    if let Some(id) = connection_id {
        chat_room_state.remove_connection(id).await;
    }

    drop(outgoing_tx);
    let _ = writer.await;
    println!("聊天室 WebSocket 连接已断开");
}

fn authenticate_user(auth_state: &AuthState, token: &str) -> Option<MockUser> {
    let claims = decode_token(auth_state.jwt_secret.as_str(), token).ok()?;
    auth_state.get_user_by_id(&claims.sub)
}

async fn send_auth_fail(
    outgoing_tx: &mpsc::UnboundedSender<String>,
    reason: &str,
) -> Result<(), serde_json::Error> {
    let payload = ChatRoomServerMessage::auth_fail(reason).to_json()?;
    let _ = outgoing_tx.send(payload);
    Ok(())
}

fn current_epoch_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
