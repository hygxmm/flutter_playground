use server::config::{AppConfig, default_jwt_secret};

#[test]
fn default_config_uses_expected_port_and_jwt_secret() {
    let config = AppConfig::default();

    assert_eq!(config.port, 7000);
    assert_eq!(config.jwt_secret, default_jwt_secret().into());
}
