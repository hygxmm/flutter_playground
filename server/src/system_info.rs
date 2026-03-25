use std::net::{IpAddr, Ipv4Addr, SocketAddr, UdpSocket};

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct VersionInfo {
    pub name: &'static str,
    pub version: &'static str,
}

pub fn version_info() -> VersionInfo {
    VersionInfo {
        name: env!("CARGO_PKG_NAME"),
        version: env!("CARGO_PKG_VERSION"),
    }
}

pub fn access_urls(port: u16) -> Vec<String> {
    let mut urls = vec![format!("http://127.0.0.1:{port}/v")];

    if let Some(ip) = local_ipv4() {
        let url = format!("http://{ip}:{port}/v");

        if !urls.contains(&url) {
            urls.push(url);
        }
    }

    urls
}

fn local_ipv4() -> Option<Ipv4Addr> {
    // 通过 UDP 套接字让系统选择出口网卡，从而拿到当前机器最可能可访问的局域网地址。
    let socket = UdpSocket::bind(SocketAddr::from((Ipv4Addr::UNSPECIFIED, 0))).ok()?;
    socket.connect(SocketAddr::from(([8, 8, 8, 8], 80))).ok()?;

    match socket.local_addr().ok()?.ip() {
        IpAddr::V4(ip) if !ip.is_loopback() => Some(ip),
        _ => None,
    }
}
