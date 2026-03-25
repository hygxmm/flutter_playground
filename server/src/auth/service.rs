use axum::extract::FromRef;
use chrono::{Duration, Utc};
use rand::Rng;
use std::sync::Arc;

use crate::auth::{
    jwt::{decode_token, extract_bearer_token, generate_token},
    models::MockUser,
    password::{hash_password, validate_password, verify_password},
    repository::AuthRepository,
};
use crate::{config::default_jwt_secret, db::DatabasePool};

#[derive(Clone)]
pub struct AuthService {
    repository: AuthRepository,
    jwt_secret: Arc<String>,
}

#[derive(Debug, Eq, PartialEq)]
pub enum AuthServiceError {
    BadRequest,
    Unauthorized,
    Conflict,
    Internal,
}

pub struct LoginSession {
    pub token: String,
    pub user_id: String,
    pub must_set_password: bool,
}

impl AuthService {
    pub fn new(pool: DatabasePool, jwt_secret: Arc<String>) -> Self {
        Self {
            repository: AuthRepository::new(pool),
            jwt_secret,
        }
    }

    pub async fn issue_sms_code(&self, phone: &str) -> Result<String, AuthServiceError> {
        let normalized_phone = normalize_phone(phone).ok_or(AuthServiceError::BadRequest)?;

        let code = format!("{:06}", rand::thread_rng().gen_range(0..1_000_000));
        self.repository
            .save_sms_code(
                normalized_phone.as_str(),
                &code,
                Utc::now() + Duration::minutes(5),
            )
            .await
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(code)
    }

    pub async fn login_with_sms_code(
        &self,
        phone: &str,
        code: &str,
    ) -> Result<LoginSession, AuthServiceError> {
        let normalized_phone = normalize_phone(phone).ok_or(AuthServiceError::BadRequest)?;
        let normalized_code = code.trim();
        if normalized_code.len() != 6 || !normalized_code.chars().all(|ch| ch.is_ascii_digit()) {
            return Err(AuthServiceError::BadRequest);
        }

        let Some(stored_code) = self
            .repository
            .find_latest_active_sms_code(normalized_phone.as_str())
            .await
            .map_err(|_| AuthServiceError::Internal)?
        else {
            return Err(AuthServiceError::Unauthorized);
        };

        if stored_code.code != normalized_code {
            return Err(AuthServiceError::Unauthorized);
        }

        self.repository
            .consume_sms_code(&stored_code.id)
            .await
            .map_err(|_| AuthServiceError::Internal)?;

        let user = match self
            .repository
            .find_user_by_phone(normalized_phone.as_str())
            .await
            .map_err(|_| AuthServiceError::Internal)?
        {
            Some(user) => user,
            None => self
                .repository
                .create_user_with_phone(normalized_phone.as_str())
                .await
                .map_err(|_| AuthServiceError::Internal)?,
        };
        let has_password = self
            .repository
            .user_has_password(&user.user_id)
            .await
            .map_err(|_| AuthServiceError::Internal)?;
        let token = generate_token(self.jwt_secret.as_str(), &user.user_id, &user.phone)
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(LoginSession {
            token,
            user_id: user.user_id,
            must_set_password: !has_password,
        })
    }

    pub async fn login_with_password(
        &self,
        phone: &str,
        password: &str,
    ) -> Result<LoginSession, AuthServiceError> {
        let normalized_phone = normalize_phone(phone).ok_or(AuthServiceError::BadRequest)?;
        if !validate_password(password) {
            return Err(AuthServiceError::BadRequest);
        }

        let Some((user, password_hash)) = self
            .repository
            .find_password_login_user(normalized_phone.as_str())
            .await
            .map_err(|_| AuthServiceError::Internal)?
        else {
            return Err(AuthServiceError::Unauthorized);
        };

        let password_matches =
            verify_password(password, &password_hash).map_err(|_| AuthServiceError::Internal)?;
        if !password_matches {
            return Err(AuthServiceError::Unauthorized);
        }

        let token = generate_token(self.jwt_secret.as_str(), &user.user_id, &user.phone)
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(LoginSession {
            token,
            user_id: user.user_id,
            must_set_password: false,
        })
    }

    pub async fn set_password(
        &self,
        user_id: &str,
        password: &str,
    ) -> Result<(), AuthServiceError> {
        if !validate_password(password) {
            return Err(AuthServiceError::BadRequest);
        }

        if self
            .repository
            .user_has_password(user_id)
            .await
            .map_err(|_| AuthServiceError::Internal)?
        {
            return Err(AuthServiceError::Conflict);
        }

        let password_hash = hash_password(password).map_err(|_| AuthServiceError::Internal)?;
        self.repository
            .create_password(user_id, &password_hash)
            .await
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(())
    }

    pub async fn change_password(
        &self,
        user_id: &str,
        current_password: &str,
        new_password: &str,
    ) -> Result<(), AuthServiceError> {
        if !validate_password(current_password) || !validate_password(new_password) {
            return Err(AuthServiceError::BadRequest);
        }

        let Some(current_hash) = self
            .repository
            .find_password_hash_by_user_id(user_id)
            .await
            .map_err(|_| AuthServiceError::Internal)?
        else {
            return Err(AuthServiceError::Conflict);
        };

        let current_matches = verify_password(current_password, &current_hash)
            .map_err(|_| AuthServiceError::Internal)?;
        if !current_matches {
            return Err(AuthServiceError::Unauthorized);
        }

        let next_hash = hash_password(new_password).map_err(|_| AuthServiceError::Internal)?;
        self.repository
            .update_password(user_id, &next_hash)
            .await
            .map_err(|_| AuthServiceError::Internal)?;

        Ok(())
    }

    pub async fn authenticate_authorization_header(
        &self,
        header_value: Option<&str>,
    ) -> Result<MockUser, AuthServiceError> {
        let token = extract_bearer_token(header_value).ok_or(AuthServiceError::Unauthorized)?;
        self.authenticate_token(token).await
    }

    pub async fn authenticate_token(&self, token: &str) -> Result<MockUser, AuthServiceError> {
        let claims = decode_token(self.jwt_secret.as_str(), token)
            .map_err(|_| AuthServiceError::Unauthorized)?;

        self.repository
            .find_user_by_id(&claims.sub)
            .await
            .map_err(|_| AuthServiceError::Internal)?
            .ok_or(AuthServiceError::Unauthorized)
    }

    pub async fn has_password(&self, user_id: &str) -> Result<bool, AuthServiceError> {
        self.repository
            .user_has_password(user_id)
            .await
            .map_err(|_| AuthServiceError::Internal)
    }
}

impl FromRef<DatabasePool> for AuthService {
    fn from_ref(input: &DatabasePool) -> Self {
        Self::new(input.clone(), default_jwt_secret().into())
    }
}

fn normalize_phone(phone: &str) -> Option<String> {
    let normalized_phone = phone.trim();
    let is_valid_phone = normalized_phone.len() == 11
        && normalized_phone.starts_with('1')
        && normalized_phone.chars().all(|ch| ch.is_ascii_digit());

    is_valid_phone.then(|| normalized_phone.to_string())
}
