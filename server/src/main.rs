use std::net::{Ipv4Addr, SocketAddr};

use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), std::io::Error> {
    let config = server::config::AppConfig::from_env();
    let port = config.port;
    let addr = SocketAddr::from((Ipv4Addr::UNSPECIFIED, port));
    let listener = TcpListener::bind(addr).await?;
    let db_pool = server::db::connect_pool(config.database_url.as_str())
        .await
        .map_err(std::io::Error::other)?;
    server::db::run_migrations(&db_pool)
        .await
        .map_err(std::io::Error::other)?;
    let app_state = server::app::AppState::from_config_with_pool(config, db_pool);

    println!("后端服务已启动，可通过以下地址访问：");
    for url in server::system_info::access_urls(port) {
        println!("{url}");
    }

    axum::serve(listener, server::app::app_with_state(app_state)).await
}
