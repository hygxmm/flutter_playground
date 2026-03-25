use std::net::SocketAddr;

use axum::{
    Router,
    body::Body,
    http::{Request, StatusCode},
};
use futures_util::{SinkExt, StreamExt};
use http_body_util::BodyExt;
use serde_json::{Value, json};
use tokio::net::TcpListener;
use tokio_tungstenite::{connect_async, tungstenite::Message};
use tower::ServiceExt;

mod support;

#[tokio::test]
async fn chat_room_ws_rejects_chat_message_before_auth() {
    let _pool = support::prepare_database().await;
    let app_state = server::app::AppState::new();
    let app = server::app::app_with_state(app_state);
    let address = spawn_test_server(app.clone()).await;

    let (mut socket, _) = connect_async(format!("ws://{address}/chat_room/ws"))
        .await
        .expect("聊天室 WebSocket 握手应成功");

    socket
        .send(Message::Text(
            json!({
                "type": "CHAT_SEND",
                "content": "hello before auth"
            })
            .to_string()
            .into(),
        ))
        .await
        .expect("未鉴权消息仍应能发到服务端，由服务端决定拒绝");

    let reply = socket
        .next()
        .await
        .expect("服务端应返回未鉴权失败响应")
        .expect("失败响应应为有效帧")
        .into_text()
        .expect("失败响应应为文本帧");

    let payload: Value = serde_json::from_str(&reply).expect("失败响应应为合法 JSON");
    assert_eq!(payload["type"], "AUTH_FAIL");
}

#[tokio::test]
async fn chat_room_ws_rejects_invalid_jwt_token() {
    let _pool = support::prepare_database().await;
    let app_state = server::app::AppState::new();
    let app = server::app::app_with_state(app_state);
    let address = spawn_test_server(app).await;

    let (mut socket, _) = connect_async(format!("ws://{address}/chat_room/ws"))
        .await
        .expect("聊天室 WebSocket 握手应成功");

    socket
        .send(Message::Text(
            json!({
                "type": "AUTH",
                "token": "invalid-token"
            })
            .to_string()
            .into(),
        ))
        .await
        .expect("发送 AUTH 帧应成功");

    let reply = socket
        .next()
        .await
        .expect("服务端应返回鉴权失败响应")
        .expect("鉴权失败响应应为有效帧")
        .into_text()
        .expect("鉴权失败响应应为文本帧");

    let payload: Value = serde_json::from_str(&reply).expect("鉴权失败响应应为合法 JSON");
    assert_eq!(payload["type"], "AUTH_FAIL");
}

#[tokio::test]
async fn chat_room_ws_accepts_valid_token_and_returns_auth_ok() {
    let _pool = support::prepare_database().await;
    let app_state = server::app::AppState::new();
    let app = server::app::app_with_state(app_state);
    let token = login_and_get_token(&app, &support::unique_phone()).await;
    let address = spawn_test_server(app).await;

    let (mut socket, _) = connect_async(format!("ws://{address}/chat_room/ws"))
        .await
        .expect("聊天室 WebSocket 握手应成功");

    socket
        .send(Message::Text(
            json!({
                "type": "AUTH",
                "token": token
            })
            .to_string()
            .into(),
        ))
        .await
        .expect("发送 AUTH 帧应成功");

    let reply = socket
        .next()
        .await
        .expect("鉴权成功后应收到 AUTH_OK")
        .expect("AUTH_OK 应为有效帧")
        .into_text()
        .expect("AUTH_OK 应为文本帧");

    let payload: Value = serde_json::from_str(&reply).expect("AUTH_OK 应为合法 JSON");
    assert_eq!(payload["type"], "AUTH_OK");
    assert!(payload["userId"].as_str().unwrap().len() >= 8);
}

#[tokio::test]
async fn chat_room_ws_broadcasts_chat_message_between_authenticated_users() {
    let _pool = support::prepare_database().await;
    let app_state = server::app::AppState::new();
    let app = server::app::app_with_state(app_state);
    let token_a = login_and_get_token(&app, &support::unique_phone()).await;
    let token_b = login_and_get_token(&app, &support::unique_phone()).await;
    let address = spawn_test_server(app).await;

    let (mut socket_a, _) = connect_async(format!("ws://{address}/chat_room/ws"))
        .await
        .expect("用户 A 应能建立聊天室连接");
    let (mut socket_b, _) = connect_async(format!("ws://{address}/chat_room/ws"))
        .await
        .expect("用户 B 应能建立聊天室连接");

    authenticate_socket(&mut socket_a, &token_a).await;
    authenticate_socket(&mut socket_b, &token_b).await;

    socket_a
        .send(Message::Text(
            json!({
                "type": "CHAT_SEND",
                "content": "hello room"
            })
            .to_string()
            .into(),
        ))
        .await
        .expect("用户 A 发送聊天消息应成功");

    let reply = socket_b
        .next()
        .await
        .expect("用户 B 应收到聊天室广播")
        .expect("聊天室广播应为有效帧")
        .into_text()
        .expect("聊天室广播应为文本帧");

    let payload: Value = serde_json::from_str(&reply).expect("聊天室广播应为合法 JSON");
    assert_eq!(payload["type"], "CHAT_MESSAGE");
    assert_eq!(payload["content"], "hello room");
    assert!(payload["userId"].as_str().unwrap().len() >= 8);
}

async fn authenticate_socket(
    socket: &mut tokio_tungstenite::WebSocketStream<
        tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>,
    >,
    token: &str,
) {
    socket
        .send(Message::Text(
            json!({
                "type": "AUTH",
                "token": token
            })
            .to_string()
            .into(),
        ))
        .await
        .expect("发送 AUTH 帧应成功");

    let reply = socket
        .next()
        .await
        .expect("鉴权后应收到响应")
        .expect("鉴权响应应为有效帧")
        .into_text()
        .expect("鉴权响应应为文本帧");

    let payload: Value = serde_json::from_str(&reply).expect("鉴权响应应为合法 JSON");
    assert_eq!(payload["type"], "AUTH_OK");
}

async fn spawn_test_server(app: Router) -> SocketAddr {
    let listener = TcpListener::bind("127.0.0.1:0")
        .await
        .expect("测试服务应成功绑定随机端口");
    let address = listener.local_addr().expect("测试服务应暴露监听地址");

    tokio::spawn(async move {
        axum::serve(listener, app)
            .await
            .expect("测试服务应能正常运行");
    });

    address
}

async fn login_and_get_token(app: &Router, phone: &str) -> String {
    let sms_response = send_json_request(app, "/auth/sms", json!({ "phone": phone })).await;
    assert_eq!(sms_response.status(), StatusCode::OK);

    let sms_body = sms_response.into_body().collect().await.unwrap().to_bytes();
    let sms_value: Value = serde_json::from_slice(&sms_body).unwrap();
    let code = sms_value["code"].as_str().unwrap();

    let login_response = send_json_request(
        app,
        "/auth/login",
        json!({
            "phone": phone,
            "code": code
        }),
    )
    .await;
    assert_eq!(login_response.status(), StatusCode::OK);

    let login_body = login_response
        .into_body()
        .collect()
        .await
        .unwrap()
        .to_bytes();
    let login_value: Value = serde_json::from_slice(&login_body).unwrap();

    login_value["token"]
        .as_str()
        .expect("登录成功响应应包含 token")
        .to_string()
}

async fn send_json_request(app: &Router, path: &str, payload: Value) -> axum::response::Response {
    app.clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri(path)
                .header("content-type", "application/json")
                .body(Body::from(payload.to_string()))
                .unwrap(),
        )
        .await
        .unwrap()
}
