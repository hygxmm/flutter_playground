use serde::{Deserialize, Serialize};

#[derive(Debug, Deserialize)]
pub struct UpdateQuery {
    pub platform: String,
    pub brand: String,
    #[serde(rename = "currentVersion")]
    pub current_version: String,
    #[serde(rename = "buildNumber")]
    pub build_number: String,
}

#[derive(Debug, Serialize)]
pub struct UpdateStoreLink {
    pub name: &'static str,
    pub url: &'static str,
}

#[derive(Debug, Serialize)]
pub struct UpdateStoreGroup {
    #[serde(skip_serializing_if = "Option::is_none", rename = "appStore")]
    pub app_store: Option<UpdateStoreLink>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub xiaomi: Option<UpdateStoreLink>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub huawei: Option<UpdateStoreLink>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub oppo: Option<UpdateStoreLink>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub vivo: Option<UpdateStoreLink>,
}

#[derive(Debug, Serialize)]
pub struct UpdateStores {
    pub ios: UpdateStoreGroup,
    pub android: UpdateStoreGroup,
    pub harmonyos: UpdateStoreGroup,
}

#[derive(Debug, Serialize)]
pub struct UpdateResponse {
    #[serde(rename = "appName")]
    pub app_name: &'static str,
    #[serde(rename = "currentVersion")]
    pub current_version: String,
    #[serde(rename = "latestVersion")]
    pub latest_version: &'static str,
    #[serde(rename = "minimumSupportedVersion")]
    pub minimum_supported_version: &'static str,
    #[serde(rename = "hasUpdate")]
    pub has_update: bool,
    #[serde(rename = "forceUpdate")]
    pub force_update: bool,
    pub title: &'static str,
    #[serde(rename = "releaseNotes")]
    pub release_notes: Vec<&'static str>,
    #[serde(rename = "publishedAt")]
    pub published_at: &'static str,
    #[serde(rename = "fallbackUrl")]
    pub fallback_url: &'static str,
    #[serde(rename = "apkUrl")]
    pub apk_url: &'static str,
    pub stores: UpdateStores,
}
