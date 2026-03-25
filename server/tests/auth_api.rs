use axum::{
    Router,
    body::Body,
    http::{Request, StatusCode},
};
use http_body_util::BodyExt;
use serde_json::{Value, json};
use server::auth::jwt::generate_token;
use server::config::default_jwt_secret;
use tower::ServiceExt;

mod support;

#[tokio::test]
async fn post_auth_sms_returns_six_digit_code() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let response = send_json_request(&app, "/auth/sms", json!({ "phone": phone })).await;

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: Value = serde_json::from_slice(&body).unwrap();
    let code = value["code"].as_str().unwrap();

    assert_eq!(code.len(), 6);
    assert!(code.chars().all(|ch| ch.is_ascii_digit()));
}

#[tokio::test]
async fn post_auth_sms_with_empty_phone_returns_400() {
    let _pool = support::prepare_database().await;
    let app = server::app();

    let response = send_json_request(&app, "/auth/sms", json!({ "phone": "   " })).await;

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn post_auth_login_returns_token_user_id_and_must_set_password() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let sms_response = send_json_request(&app, "/auth/sms", json!({ "phone": phone })).await;
    assert_eq!(sms_response.status(), StatusCode::OK);

    let sms_body = sms_response.into_body().collect().await.unwrap().to_bytes();
    let sms_value: Value = serde_json::from_slice(&sms_body).unwrap();
    let code = sms_value["code"].as_str().unwrap();

    let login_response = send_json_request(
        &app,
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

    assert!(!login_value["token"].as_str().unwrap().is_empty());
    assert!(login_value["user_id"].as_str().unwrap().len() >= 8);
    assert_eq!(login_value["must_set_password"], true);
}

#[tokio::test]
async fn post_auth_login_with_empty_phone_returns_400() {
    let _pool = support::prepare_database().await;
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
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();

    let response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": phone,
            "code": " "
        }),
    )
    .await;

    assert_eq!(response.status(), StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn post_auth_login_with_wrong_code_returns_401() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let _sms_response = send_json_request(&app, "/auth/sms", json!({ "phone": phone })).await;

    let login_response = send_json_request(
        &app,
        "/auth/login",
        json!({
            "phone": phone,
            "code": "000000"
        }),
    )
    .await;

    assert_eq!(login_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn post_auth_login_reuses_same_user_id_for_same_phone() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let first_user_id = login_and_get_user_id(&app, &phone).await;
    let second_user_id = login_and_get_user_id(&app, &phone).await;

    assert_eq!(first_user_id, second_user_id);
}

#[tokio::test]
async fn get_user_profile_with_valid_bearer_token_returns_profile() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let token = login_and_get_token(&app, &phone).await;

    let profile_response = send_get_request(&app, "/user/profile", Some(&token)).await;

    assert_eq!(profile_response.status(), StatusCode::OK);

    let profile_body = profile_response
        .into_body()
        .collect()
        .await
        .unwrap()
        .to_bytes();
    let profile_value: Value = serde_json::from_slice(&profile_body).unwrap();

    assert!(profile_value["user_id"].as_str().unwrap().len() >= 8);
    assert_eq!(profile_value["nickname"], phone);
    assert_eq!(profile_value["phone"], phone);
    assert!(!profile_value["avatar"].as_str().unwrap().is_empty());
    assert_eq!(profile_value["has_password"], false);
}

#[tokio::test]
async fn get_user_profile_without_token_returns_401() {
    let _pool = support::prepare_database().await;
    let app = server::app();

    let profile_response = send_get_request(&app, "/user/profile", None).await;

    assert_eq!(profile_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_invalid_token_returns_401() {
    let _pool = support::prepare_database().await;
    let app = server::app();

    let profile_response = send_get_request(&app, "/user/profile", Some("invalid-token")).await;

    assert_eq!(profile_response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_malformed_authorization_header_returns_401() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let token = login_and_get_token(&app, &phone).await;

    let response =
        send_get_request_with_authorization(&app, "/user/profile", Some(&format!("Token {token}")))
            .await;

    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn get_user_profile_with_valid_token_but_missing_user_returns_401() {
    let _pool = support::prepare_database().await;
    let missing_user_id = support::unique_user_id();
    let phone = support::unique_phone();
    let token = generate_token(default_jwt_secret().as_str(), &missing_user_id, &phone).unwrap();
    let app = server::app();

    let response = send_get_request(&app, "/user/profile", Some(&token)).await;

    assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn post_auth_password_set_and_login_updates_password_state() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let token = login_and_get_token(&app, &phone).await;

    let set_password_response = send_json_request_with_authorization(
        &app,
        "/auth/password/set",
        Some(&format!("Bearer {token}")),
        json!({ "password": "Password123" }),
    )
    .await;
    assert_eq!(set_password_response.status(), StatusCode::NO_CONTENT);

    let profile_response = send_get_request(&app, "/user/profile", Some(&token)).await;
    let profile_body = profile_response
        .into_body()
        .collect()
        .await
        .unwrap()
        .to_bytes();
    let profile_value: Value = serde_json::from_slice(&profile_body).unwrap();
    assert_eq!(profile_value["has_password"], true);

    let password_login_response = send_json_request(
        &app,
        "/auth/password/login",
        json!({
            "phone": phone,
            "password": "Password123"
        }),
    )
    .await;
    assert_eq!(password_login_response.status(), StatusCode::OK);

    let login_body = password_login_response
        .into_body()
        .collect()
        .await
        .unwrap()
        .to_bytes();
    let login_value: Value = serde_json::from_slice(&login_body).unwrap();
    assert_eq!(login_value["must_set_password"], false);
}

#[tokio::test]
async fn post_auth_password_set_twice_returns_409() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let token = login_and_get_token(&app, &phone).await;
    let authorization = format!("Bearer {token}");

    let first_response = send_json_request_with_authorization(
        &app,
        "/auth/password/set",
        Some(&authorization),
        json!({ "password": "Password123" }),
    )
    .await;
    assert_eq!(first_response.status(), StatusCode::NO_CONTENT);

    let second_response = send_json_request_with_authorization(
        &app,
        "/auth/password/set",
        Some(&authorization),
        json!({ "password": "Password456" }),
    )
    .await;
    assert_eq!(second_response.status(), StatusCode::CONFLICT);
}

#[tokio::test]
async fn post_auth_password_change_updates_login_password() {
    let _pool = support::prepare_database().await;
    let app = server::app();
    let phone = support::unique_phone();
    let token = login_and_get_token(&app, &phone).await;
    let authorization = format!("Bearer {token}");

    let set_password_response = send_json_request_with_authorization(
        &app,
        "/auth/password/set",
        Some(&authorization),
        json!({ "password": "Password123" }),
    )
    .await;
    assert_eq!(set_password_response.status(), StatusCode::NO_CONTENT);

    let wrong_change_response = send_json_request_with_authorization(
        &app,
        "/auth/password/change",
        Some(&authorization),
        json!({
            "current_password": "Password999",
            "new_password": "Password456"
        }),
    )
    .await;
    assert_eq!(wrong_change_response.status(), StatusCode::UNAUTHORIZED);

    let change_response = send_json_request_with_authorization(
        &app,
        "/auth/password/change",
        Some(&authorization),
        json!({
            "current_password": "Password123",
            "new_password": "Password456"
        }),
    )
    .await;
    assert_eq!(change_response.status(), StatusCode::NO_CONTENT);

    let old_password_login_response = send_json_request(
        &app,
        "/auth/password/login",
        json!({
            "phone": phone,
            "password": "Password123"
        }),
    )
    .await;
    assert_eq!(
        old_password_login_response.status(),
        StatusCode::UNAUTHORIZED
    );

    let new_password_login_response = send_json_request(
        &app,
        "/auth/password/login",
        json!({
            "phone": phone,
            "password": "Password456"
        }),
    )
    .await;
    assert_eq!(new_password_login_response.status(), StatusCode::OK);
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

async fn send_json_request_with_authorization(
    app: &Router,
    path: &str,
    authorization: Option<&str>,
    payload: Value,
) -> axum::response::Response {
    let mut builder = Request::builder()
        .method("POST")
        .uri(path)
        .header("content-type", "application/json");
    if let Some(header_value) = authorization {
        builder = builder.header("authorization", header_value);
    }

    app.clone()
        .oneshot(builder.body(Body::from(payload.to_string())).unwrap())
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
