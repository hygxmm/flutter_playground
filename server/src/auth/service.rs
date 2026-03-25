use axum::extract::FromRef;
use rand::Rng;
use std::sync::Arc;

use crate::auth::{
    jwt::{decode_token, extract_bearer_token, generate_token},
    models::MockUser,
    state::AuthState,
};
use crate::config::default_jwt_secret;

#[derive(Clone)]
pub struct AuthService {
    state: AuthState,
    jwt_secret: Arc<String>,
}

#[derive(Debug, Eq, PartialEq)]
pub enum AuthServiceError {
    BadRequest,
    Unauthorized,
    Internal,
}

pub struct LoginSession {
    pub token: String,
    pub user_id: String,
}

impl AuthService {
    pub fn new(state: AuthState, jwt_secret: Arc<String>) -> Self {
        Self { state, jwt_secret }
    }

    pub fn issue_sms_code(&self, phone: &str) -> Result<String, AuthServiceError> {
        if phone.trim().is_empty() {
            return Err(AuthServiceError::BadRequest);
        }

        let code = format!("{:06}", rand::thread_rng().gen_range(0..1_000_000));
        self.state.save_sms_code(phone.to_string(), code.clone());

        Ok(code)
    }

    pub fn login_with_sms_code(
        &self,
        phone: &str,
        code: &str,
    ) -> Result<LoginSession, AuthServiceError> {
        if phone.trim().is_empty() || code.trim().is_empty() {
            return Err(AuthServiceError::BadRequest);
        }

        if !self.state.verify_sms_code(phone, code) {
            return Err(AuthServiceError::Unauthorized);
        }

        let user = self.state.find_or_create_user_by_phone(phone);
        let token = generate_token(self.jwt_secret.as_str(), &user.user_id, &user.phone)
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(LoginSession {
            token,
            user_id: user.user_id,
        })
    }

    pub fn authenticate_authorization_header(
        &self,
        header_value: Option<&str>,
    ) -> Result<MockUser, AuthServiceError> {
        let token = extract_bearer_token(header_value).ok_or(AuthServiceError::Unauthorized)?;
        self.authenticate_token(token)
    }

    pub fn authenticate_token(&self, token: &str) -> Result<MockUser, AuthServiceError> {
        let claims = decode_token(self.jwt_secret.as_str(), token)
            .map_err(|_| AuthServiceError::Unauthorized)?;

        self.state
            .get_user_by_id(&claims.sub)
            .ok_or(AuthServiceError::Unauthorized)
    }
}

impl FromRef<AuthState> for AuthService {
    fn from_ref(input: &AuthState) -> Self {
        Self::new(input.clone(), default_jwt_secret().into())
    }
}
