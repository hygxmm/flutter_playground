use std::net::SocketAddr;

use futures_util::{SinkExt, StreamExt};
use tokio::net::TcpListener;
use tokio_tungstenite::{connect_async, tungstenite::Message};

#[tokio::test]
async fn websocket_connection_receives_welcome_message() {
    let address = spawn_test_server().await;

    let (mut socket, _) = connect_async(format!("ws://{address}/ws"))
        .await
        .expect("WebSocket 握手应成功，当前实现应提供 /ws 端点");

    let message = socket
        .next()
        .await
        .expect("应收到欢迎消息")
        .expect("欢迎消息应为有效帧");

    assert_eq!(
        message.into_text().unwrap(),
        "欢迎连接到 playground WebSocket"
    );
}

#[tokio::test]
async fn websocket_text_message_returns_echo_payload() {
    let address = spawn_test_server().await;

    let (mut socket, _) = connect_async(format!("ws://{address}/ws"))
        .await
        .expect("WebSocket 握手应成功，当前实现应提供 /ws 端点");

    let _welcome_message = socket
        .next()
        .await
        .expect("应先收到欢迎消息")
        .expect("欢迎消息应为有效帧");

    socket
        .send(Message::Text("hello websocket".into()))
        .await
        .expect("发送文本消息应成功");

    let reply = socket
        .next()
        .await
        .expect("应收到 echo 响应")
        .expect("echo 响应应为有效帧");

    assert_eq!(reply.into_text().unwrap(), "echo: hello websocket");
}

async fn spawn_test_server() -> SocketAddr {
    let listener = TcpListener::bind("127.0.0.1:0")
        .await
        .expect("测试服务应成功绑定随机端口");
    let address = listener.local_addr().expect("测试服务应暴露本地监听地址");

    tokio::spawn(async move {
        axum::serve(listener, server::app())
            .await
            .expect("测试服务应能正常运行");
    });

    address
}
