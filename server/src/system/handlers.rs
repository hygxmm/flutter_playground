use axum::Json;
use serde::Serialize;

use crate::system_info::version_info;

#[derive(Serialize)]
pub(crate) struct VersionResponse {
    name: &'static str,
    version: &'static str,
}

pub(crate) async fn get_version() -> Json<VersionResponse> {
    let info = version_info();

    Json(VersionResponse {
        name: info.name,
        version: info.version,
    })
}
