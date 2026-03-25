use server::auth::{
    jwt::decode_token,
    service::{AuthService, AuthServiceError},
};
use server::config::default_jwt_secret;

mod support;

#[tokio::test]
async fn request_sms_code_with_empty_phone_returns_bad_request() {
    let pool = support::prepare_database().await;
    let service = AuthService::new(pool, default_jwt_secret().into());

    let result = service.issue_sms_code("   ").await;

    assert_eq!(result, Err(AuthServiceError::BadRequest));
}

#[tokio::test]
async fn login_with_sms_code_returns_token_user_id_and_must_set_password() {
    let pool = support::prepare_database().await;
    let service = AuthService::new(pool, default_jwt_secret().into());
    let phone = support::unique_phone();
    let code = service.issue_sms_code(&phone).await.unwrap();

    let session = service
        .login_with_sms_code(&phone, &code)
        .await
        .expect("验证码登录应成功");

    let claims = decode_token(default_jwt_secret().as_str(), &session.token).unwrap();
    assert_eq!(claims.sub, session.user_id);
    assert_eq!(claims.phone, phone);
    assert!(session.must_set_password);
}

#[tokio::test]
async fn authenticate_token_returns_current_user() {
    let pool = support::prepare_database().await;
    let service = AuthService::new(pool, default_jwt_secret().into());
    let phone = support::unique_phone();
    let code = service.issue_sms_code(&phone).await.unwrap();
    let session = service
        .login_with_sms_code(&phone, &code)
        .await
        .expect("验证码登录应成功");

    let user = service
        .authenticate_token(&session.token)
        .await
        .expect("有效 token 应解析出当前用户");

    assert_eq!(user.user_id, session.user_id);
    assert_eq!(user.phone, phone);
}
