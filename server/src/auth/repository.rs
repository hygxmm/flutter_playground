use chrono::{DateTime, Utc};
use sqlx::Row;
use uuid::Uuid;

use crate::{auth::models::MockUser, db::DatabasePool};

const DEFAULT_AVATAR_URL: &str = "https://static.flashim.example.com/avatar/default.png";

pub struct StoredSmsCode {
    pub id: String,
    pub code: String,
}

#[derive(Clone)]
pub struct AuthRepository {
    pool: DatabasePool,
}

impl AuthRepository {
    pub fn new(pool: DatabasePool) -> Self {
        Self { pool }
    }

    pub async fn save_sms_code(
        &self,
        phone: &str,
        code: &str,
        expires_at: DateTime<Utc>,
    ) -> Result<(), sqlx::Error> {
        sqlx::query(
            r#"
            INSERT INTO sms_codes (id, phone, code, expires_at)
            VALUES ($1, $2, $3, $4)
            "#,
        )
        .bind(Uuid::new_v4().to_string())
        .bind(phone)
        .bind(code)
        .bind(expires_at)
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn find_latest_active_sms_code(
        &self,
        phone: &str,
    ) -> Result<Option<StoredSmsCode>, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT id, code
            FROM sms_codes
            WHERE phone = $1
                AND consumed_at IS NULL
                AND expires_at >= NOW()
            ORDER BY created_at DESC
            LIMIT 1
            "#,
        )
        .bind(phone)
        .fetch_optional(&self.pool)
        .await?;

        Ok(row.map(|row| StoredSmsCode {
            id: row.get("id"),
            code: row.get("code"),
        }))
    }

    pub async fn consume_sms_code(&self, sms_code_id: &str) -> Result<(), sqlx::Error> {
        sqlx::query(
            r#"
            UPDATE sms_codes
            SET consumed_at = NOW()
            WHERE id = $1
            "#,
        )
        .bind(sms_code_id)
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn find_user_by_phone(&self, phone: &str) -> Result<Option<MockUser>, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT u.id, u.nickname, u.avatar_url, ai.identity_key AS phone
            FROM users u
            INNER JOIN auth_identities ai
                ON ai.user_id = u.id
               AND ai.identity_type = 'phone'
            WHERE ai.identity_key_normalized = $1
            LIMIT 1
            "#,
        )
        .bind(phone)
        .fetch_optional(&self.pool)
        .await?;

        Ok(row.as_ref().map(map_user_row))
    }

    pub async fn create_user_with_phone(&self, phone: &str) -> Result<MockUser, sqlx::Error> {
        let user_id = Uuid::new_v4().to_string();
        let nickname = phone.to_string();
        let avatar = DEFAULT_AVATAR_URL.to_string();

        sqlx::query(
            r#"
            INSERT INTO users (id, nickname, avatar_url, status)
            VALUES ($1, $2, $3, 'active')
            "#,
        )
        .bind(&user_id)
        .bind(&nickname)
        .bind(&avatar)
        .execute(&self.pool)
        .await?;

        sqlx::query(
            r#"
            INSERT INTO auth_identities (
                id,
                user_id,
                identity_type,
                identity_key,
                identity_key_normalized,
                is_verified
            )
            VALUES ($1, $2, 'phone', $3, $4, TRUE)
            "#,
        )
        .bind(Uuid::new_v4().to_string())
        .bind(&user_id)
        .bind(phone)
        .bind(phone)
        .execute(&self.pool)
        .await?;

        Ok(MockUser {
            user_id,
            nickname,
            avatar,
            phone: phone.to_string(),
        })
    }

    pub async fn find_user_by_id(&self, user_id: &str) -> Result<Option<MockUser>, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT
                u.id,
                u.nickname,
                u.avatar_url,
                COALESCE(ai.identity_key, '') AS phone
            FROM users u
            LEFT JOIN auth_identities ai
                ON ai.user_id = u.id
               AND ai.identity_type = 'phone'
            WHERE u.id = $1
            LIMIT 1
            "#,
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await?;

        Ok(row.as_ref().map(map_user_row))
    }

    pub async fn user_has_password(&self, user_id: &str) -> Result<bool, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT EXISTS (
                SELECT 1
                FROM password_credentials
                WHERE user_id = $1
            ) AS has_password
            "#,
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await?;

        Ok(row.get("has_password"))
    }

    pub async fn create_password(
        &self,
        user_id: &str,
        password_hash: &str,
    ) -> Result<(), sqlx::Error> {
        sqlx::query(
            r#"
            INSERT INTO password_credentials (
                user_id,
                password_hash,
                password_updated_at
            )
            VALUES ($1, $2, NOW())
            "#,
        )
        .bind(user_id)
        .bind(password_hash)
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn find_password_hash_by_user_id(
        &self,
        user_id: &str,
    ) -> Result<Option<String>, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT password_hash
            FROM password_credentials
            WHERE user_id = $1
            LIMIT 1
            "#,
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await?;

        Ok(row.map(|row| row.get("password_hash")))
    }

    pub async fn update_password(
        &self,
        user_id: &str,
        password_hash: &str,
    ) -> Result<(), sqlx::Error> {
        sqlx::query(
            r#"
            UPDATE password_credentials
            SET password_hash = $2, password_updated_at = NOW(), updated_at = NOW()
            WHERE user_id = $1
            "#,
        )
        .bind(user_id)
        .bind(password_hash)
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn find_password_login_user(
        &self,
        phone: &str,
    ) -> Result<Option<(MockUser, String)>, sqlx::Error> {
        let row = sqlx::query(
            r#"
            SELECT
                u.id,
                u.nickname,
                u.avatar_url,
                ai.identity_key AS phone,
                pc.password_hash
            FROM users u
            INNER JOIN auth_identities ai
                ON ai.user_id = u.id
               AND ai.identity_type = 'phone'
            INNER JOIN password_credentials pc
                ON pc.user_id = u.id
            WHERE ai.identity_key_normalized = $1
            LIMIT 1
            "#,
        )
        .bind(phone)
        .fetch_optional(&self.pool)
        .await?;

        Ok(row.map(|row| {
            let password_hash = row.get("password_hash");
            (map_user_row(&row), password_hash)
        }))
    }
}

fn map_user_row(row: &sqlx::postgres::PgRow) -> MockUser {
    MockUser {
        user_id: row.get("id"),
        nickname: row.get("nickname"),
        avatar: row.get("avatar_url"),
        phone: row.get("phone"),
    }
}
