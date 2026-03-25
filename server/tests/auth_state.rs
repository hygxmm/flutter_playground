use std::time::Duration;

use server::auth::{models::SmsCodeRecord, state::AuthState};

#[test]
fn saved_sms_code_can_be_verified() {
    let state = AuthState::new();

    state.save_sms_code("13800138000".to_string(), "654321".to_string());

    assert!(state.verify_sms_code("13800138000", "654321"));
}

#[test]
fn verify_sms_code_returns_false_for_wrong_or_missing_code() {
    let state = AuthState::new();
    state.save_sms_code("13800138001".to_string(), "654321".to_string());

    assert!(!state.verify_sms_code("13800138001", "000000"));
    assert!(!state.verify_sms_code("13800138009", "654321"));
}

#[test]
fn verify_sms_code_returns_false_when_code_expired() {
    let state = AuthState::new();
    state.store.write().unwrap().sms_codes.insert(
        "13800138002".to_string(),
        SmsCodeRecord {
            code: "654321".to_string(),
            expires_at_epoch_secs: Duration::from_secs(1).as_secs() - 1,
        },
    );

    assert!(!state.verify_sms_code("13800138002", "654321"));
}

#[test]
fn find_or_create_user_by_phone_reuses_existing_user() {
    let state = AuthState::new();

    let first = state.find_or_create_user_by_phone("13800138003");
    let second = state.find_or_create_user_by_phone("13800138003");

    assert_eq!(first.user_id, second.user_id);
    assert_eq!(first.phone, second.phone);
}

#[test]
fn find_or_create_user_by_phone_generates_distinct_users_for_distinct_phones() {
    let state = AuthState::new();

    let first = state.find_or_create_user_by_phone("13800138004");
    let second = state.find_or_create_user_by_phone("13800138005");

    assert_ne!(first.user_id, second.user_id);
    assert_eq!(first.nickname, "13800138004");
    assert_eq!(second.nickname, "13800138005");
}
