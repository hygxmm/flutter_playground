use axum::{
    Router,
    body::Body,
    http::{Request, StatusCode},
    routing::{get, post},
};
use http_body_util::BodyExt;
use serde_json::{Value, json};
use server::auth::{
    handlers::{get_user_profile, login_with_sms_code, send_sms_code},
    jwt::generate_token,
    state::AuthState,
};
use server::config::default_jwt_secret;
use tower::ServiceExt;

#[tokio::test]
async fn post_auth_sms_returns_six_digit_code() {
    let app = server::app();
    let response = send_json_request(&app, "/auth/sms", json!({ "phone": "13800138000" })).await;

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: Value = serde_json::from_slice(&body).unwrap();
    let code = value["code"].as_str().unwrap();

    assert_eq!(code.len(), 6);
    assert!(code.chars().all(|ch| ch.is_ascii_digit()));
}

#[tokio::test]
async fn post_auth_sms_with_empty_phone_returns_400() {
    let app = server::app();

    let response = send_json_request(&app, "/auth/sms", json!({ "phone": "   " })).await;

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn post_auth_login_returns_token_and_user_id() {
    let app = server::app();
    let sms_response =
        send_json_request(&app, "/auth/sms", json!({ "phone": "13800138001" })).await;
    assert_eq!(sms_response.status(), StatusCode::OK);

    let sms_body = sms_response.into_body().collect().await.unwrap().to_bytes();
    let sms_value: Value = serde_json::from_slice(&sms_body).unwrap();
    let code = sms_value["code"].as_str().unwrap();

    let login_response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": "13800138001",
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

    assert!(!login_value["token"].as_str().unwrap().is_empty());
    assert_eq!(login_value["user_id"], "user-1");
}

#[tokio::test]
async fn post_auth_login_with_empty_phone_returns_400() {
    let app = server::app();

    let response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": " ",
            "code": "654321"
        }),
    )
    .await;

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn post_auth_login_with_empty_code_returns_400() {
    let app = server::app();

    let response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": "13800138002",
            "code": " "
        }),
    )
    .await;

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn post_auth_login_with_wrong_code_returns_401() {
    let app = server::app();
    let _sms_response =
        send_json_request(&app, "/auth/sms", json!({ "phone": "13800138002" })).await;

    let login_response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": "13800138002",
            "code": "000000"
        }),
    )
    .await;

    assert_eq!(login_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn post_auth_login_reuses_same_user_id_for_same_phone() {
    let app = server::app();
    let first_user_id = login_and_get_user_id(&app, "13800138020").await;
    let second_user_id = login_and_get_user_id(&app, "13800138020").await;

    assert_eq!(first_user_id, second_user_id);
}

#[tokio::test]
async fn get_user_profile_with_valid_bearer_token_returns_profile() {
    let app = server::app();
    let token = login_and_get_token(&app, "13800138003").await;

    let profile_response = send_get_request(&app, "/user/profile", Some(&token)).await;

    assert_eq!(profile_response.status(), StatusCode::OK);

    let profile_body = profile_response
        .into_body()
        .collect()
        .await
        .unwrap()
        .to_bytes();
    let profile_value: Value = serde_json::from_slice(&profile_body).unwrap();

    assert_eq!(profile_value["user_id"], "user-1");
    assert_eq!(profile_value["nickname"], "13800138003");
    assert_eq!(profile_value["phone"], "13800138003");
    assert!(!profile_value["avatar"].as_str().unwrap().is_empty());
}

#[tokio::test]
async fn get_user_profile_without_token_returns_401() {
    let app = server::app();

    let profile_response = send_get_request(&app, "/user/profile", None).await;

    assert_eq!(profile_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_invalid_token_returns_401() {
    let app = server::app();

    let profile_response = send_get_request(&app, "/user/profile", Some("invalid-token")).await;

    assert_eq!(profile_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_malformed_authorization_header_returns_401() {
    let app = server::app();
    let token = login_and_get_token(&app, "13800138030").await;

    let response =
        send_get_request_with_authorization(&app, "/user/profile", Some(&format!("Token {token}")))
            .await;

    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_valid_token_but_missing_user_returns_401() {
    let state = AuthState::new();
    let token = generate_token(default_jwt_secret().as_str(), "user-404", "13800138111").unwrap();
    let app = auth_app(state);

    let response = send_get_request(&app, "/user/profile", Some(&token)).await;

    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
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

async fn send_get_request(
    app: &Router,
    path: &str,
    bearer_token: Option<&str>,
) -> axum::response::Response {
    let authorization = bearer_token.map(|token| format!("Bearer {token}"));

    send_get_request_with_authorization(app, path, authorization.as_deref()).await
}

async fn send_get_request_with_authorization(
    app: &Router,
    path: &str,
    authorization: Option<&str>,
) -> axum::response::Response {
    let mut builder = Request::builder().method("GET").uri(path);
    if let Some(header_value) = authorization {
        builder = builder.header("authorization", header_value);
    }

    app.clone()
        .oneshot(builder.body(Body::empty()).unwrap())
        .await
        .unwrap()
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

    login_value["token"].as_str().unwrap().to_string()
}

async fn login_and_get_user_id(app: &Router, phone: &str) -> String {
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

    login_value["user_id"].as_str().unwrap().to_string()
}

fn auth_app(state: AuthState) -> Router {
    Router::new()
        .route("/auth/sms", post(send_sms_code))
        .route("/auth/login", post(login_with_sms_code))
        .route("/user/profile", get(get_user_profile))
        .with_state(state)
}
