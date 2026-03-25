use axum::{
    extract::ws::{Message, WebSocket, WebSocketUpgrade},
    response::Response,
};

const WELCOME_MESSAGE: &str = "欢迎连接到 playground WebSocket";

pub async fn ws_handler(upgrade: WebSocketUpgrade) -> Response {
    upgrade.on_upgrade(handle_socket)
}

async fn handle_socket(mut socket: WebSocket) {
    println!("WebSocket 连接已建立");

    if socket
        .send(Message::Text(WELCOME_MESSAGE.into()))
        .await
        .is_err()
    {
        println!("WebSocket 欢迎消息发送失败，连接提前关闭");
        println!("WebSocket 连接已断开");
        return;
    }

    while let Some(result) = socket.recv().await {
        match result {
            Ok(Message::Text(text)) => {
                if socket
                    .send(Message::Text(format!("echo: {text}").into()))
                    .await
                    .is_err()
                {
                    break;
                }
            }
            Ok(Message::Close(_)) => {
                break;
            }
            Ok(_) => {}
            Err(error) => {
                println!("WebSocket 消息处理失败: {error}");
                break;
            }
        }
    }

    println!("WebSocket 连接已断开");
}
