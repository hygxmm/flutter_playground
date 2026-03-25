use std::net::{Ipv4Addr, SocketAddr};

use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), std::io::Error> {
    let config = server::config::AppConfig::from_env();
    let port = config.port;
    let addr = SocketAddr::from((Ipv4Addr::UNSPECIFIED, port));
    let listener = TcpListener::bind(addr).await?;

    println!("后端服务已启动，可通过以下地址访问：");
    for url in server::system_info::access_urls(port) {
        println!("{url}");
    }

    axum::serve(
        listener,
        server::app::app_with_state(server::app::AppState::from_config(config)),
    )
    .await
}
