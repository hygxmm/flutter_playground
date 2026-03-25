use std::time::{Duration, SystemTime, UNIX_EPOCH};

use jsonwebtoken::{Algorithm, EncodingKey, Header, encode};
use server::auth::jwt::{AuthClaims, decode_token, extract_bearer_token, generate_token};

const SECRET: &str = "test-secret";

#[test]
fn generate_token_result_can_be_decoded_to_original_claims() {
    let token = generate_token(SECRET, "user-7", "13800138000").unwrap();

    let claims = decode_token(SECRET, &token).unwrap();

    assert_eq!(claims.sub, "user-7");
    assert_eq!(claims.phone, "13800138000");
    assert!(claims.exp > current_epoch_secs() as usize);
}

#[test]
fn decode_token_rejects_invalid_token() {
    let result = decode_token(SECRET, "invalid-token");

    assert!(result.is_err());
}

#[test]
fn decode_token_rejects_expired_token() {
    let token = encode(
        &Header::new(Algorithm::HS256),
        &AuthClaims {
            sub: "user-7".to_string(),
            phone: "13800138000".to_string(),
            exp: (current_epoch_secs() - Duration::from_secs(120).as_secs()) as usize,
        },
        &EncodingKey::from_secret(SECRET.as_bytes()),
    )
    .unwrap();

    let result = decode_token(SECRET, &token);

    assert!(result.is_err());
}

#[test]
fn extract_bearer_token_only_accepts_standard_prefix() {
    assert_eq!(
        extract_bearer_token(Some("Bearer jwt-token")),
        Some("jwt-token")
    );
    assert_eq!(extract_bearer_token(Some("bearer jwt-token")), None);
    assert_eq!(extract_bearer_token(Some("Token jwt-token")), None);
    assert_eq!(extract_bearer_token(None), None);
}

fn current_epoch_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
