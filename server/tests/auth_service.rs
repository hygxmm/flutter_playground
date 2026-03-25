use server::auth::{
    jwt::decode_token,
    service::{AuthService, AuthServiceError},
    state::AuthState,
};
use server::config::default_jwt_secret;

#[test]
fn request_sms_code_with_empty_phone_returns_bad_request() {
    let service = AuthService::new(AuthState::new(), default_jwt_secret().into());

    let result = service.issue_sms_code("   ");

    assert_eq!(result, Err(AuthServiceError::BadRequest));
}

#[test]
fn login_with_sms_code_returns_token_and_user_id() {
    let service = AuthService::new(AuthState::new(), default_jwt_secret().into());
    let code = service.issue_sms_code("13800139000").unwrap();

    let session = service
        .login_with_sms_code("13800139000", &code)
        .expect("验证码登录应成功");

    let claims = decode_token(default_jwt_secret().as_str(), &session.token).unwrap();
    assert_eq!(claims.sub, session.user_id);
    assert_eq!(claims.phone, "13800139000");
}

#[test]
fn authenticate_token_returns_current_user() {
    let service = AuthService::new(AuthState::new(), default_jwt_secret().into());
    let code = service.issue_sms_code("13800139001").unwrap();
    let session = service
        .login_with_sms_code("13800139001", &code)
        .expect("验证码登录应成功");

    let user = service
        .authenticate_token(&session.token)
        .expect("有效 token 应解析出当前用户");

    assert_eq!(user.user_id, session.user_id);
    assert_eq!(user.phone, "13800139001");
}
