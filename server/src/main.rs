use std::net::{Ipv4Addr, SocketAddr};

use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), std::io::Error> {
    let port = 7000;
    let addr = SocketAddr::from((Ipv4Addr::UNSPECIFIED, port));
    let listener = TcpListener::bind(addr).await?;

    println!("后端服务已启动，可通过以下地址访问：");
    for url in server::system_info::access_urls(port) {
        println!("{url}");
    }

    axum::serve(listener, server::app()).await
}
