use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use http_body_util::BodyExt;
use tower::ServiceExt;

#[tokio::test]
async fn get_v_returns_name_and_version() {
    let response = server::app()
        .oneshot(Request::builder().uri("/v").body(Body::empty()).unwrap())
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();

    assert_eq!(value["name"], "server");
    assert_eq!(value["version"], "0.1.0");
}

#[tokio::test]
async fn get_conversation_returns_20_items() {
    let response = server::app()
        .oneshot(
            Request::builder()
                .uri("/conversation")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();
    let conversations = value.as_array().unwrap();

    assert_eq!(conversations.len(), 20);
    assert_eq!(conversations[0]["title"], "模拟会话 1");
    assert_eq!(conversations[0]["lastMsg"], "这是第 1 条会话的最后一条消息");
    assert_eq!(conversations[0]["time"], "2026-03-18 08:00");
}
