use server::config::{AppConfig, default_database_url, default_jwt_secret};

#[test]
fn default_config_uses_expected_port_jwt_secret_and_database_url() {
    let config = AppConfig::default();

    assert_eq!(config.port, 7000);
    assert_eq!(config.jwt_secret, default_jwt_secret().into());
    assert_eq!(config.database_url, default_database_url().into());
}

#[test]
fn from_env_uses_database_url_override() {
    unsafe {
        std::env::set_var(
            "DATABASE_URL",
            "postgres://demo:demo@localhost:5432/demo_db",
        );
    }

    let config = AppConfig::from_env();

    assert_eq!(
        config.database_url,
        "postgres://demo:demo@localhost:5432/demo_db"
            .to_string()
            .into()
    );

    unsafe {
        std::env::remove_var("DATABASE_URL");
    }
}
