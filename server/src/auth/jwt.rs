use std::time::{Duration, SystemTime, UNIX_EPOCH};

use jsonwebtoken::{Algorithm, DecodingKey, EncodingKey, Header, Validation, decode, encode};
use serde::{Deserialize, Serialize};

#[derive(Clone, Debug, Deserialize, Serialize)]
pub struct AuthClaims {
    pub sub: String,
    pub phone: String,
    pub exp: usize,
}

pub fn generate_token(
    secret: &str,
    user_id: &str,
    phone: &str,
) -> Result<String, jsonwebtoken::errors::Error> {
    let claims = AuthClaims {
        sub: user_id.to_string(),
        phone: phone.to_string(),
        exp: (current_epoch_secs() + Duration::from_secs(24 * 60 * 60).as_secs()) as usize,
    };

    encode(
        &Header::new(Algorithm::HS256),
        &claims,
        &EncodingKey::from_secret(secret.as_bytes()),
    )
}

pub fn decode_token(secret: &str, token: &str) -> Result<AuthClaims, jsonwebtoken::errors::Error> {
    let mut validation = Validation::new(Algorithm::HS256);
    validation.validate_exp = true;

    decode::<AuthClaims>(
        token,
        &DecodingKey::from_secret(secret.as_bytes()),
        &validation,
    )
    .map(|data| data.claims)
}

pub fn extract_bearer_token(header_value: Option<&str>) -> Option<&str> {
    let value = header_value?;
    value.strip_prefix("Bearer ")
}

fn current_epoch_secs() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs()
}
