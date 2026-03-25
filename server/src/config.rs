use std::sync::Arc;

const DEFAULT_PORT: u16 = 7000;
const DEFAULT_JWT_SECRET: &str = "playground-jwt-secret";

#[derive(Clone)]
pub struct AppConfig {
    pub port: u16,
    pub jwt_secret: Arc<String>,
}

impl Default for AppConfig {
    fn default() -> Self {
        Self {
            port: DEFAULT_PORT,
            jwt_secret: default_jwt_secret().into(),
        }
    }
}

impl AppConfig {
    pub fn from_env() -> Self {
        Self {
            port: std::env::var("PORT")
                .ok()
                .and_then(|value| value.parse::<u16>().ok())
                .unwrap_or(DEFAULT_PORT),
            jwt_secret: std::env::var("JWT_SECRET")
                .unwrap_or_else(|_| DEFAULT_JWT_SECRET.to_string())
                .into(),
        }
    }
}

pub fn default_jwt_secret() -> String {
    DEFAULT_JWT_SECRET.to_string()
}
