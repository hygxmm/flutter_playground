use crate::update::models::{
    UpdateQuery, UpdateResponse, UpdateStoreGroup, UpdateStoreLink, UpdateStores,
};

const APP_NAME: &str = "Flash IM Playground";
const LATEST_VERSION: &str = "1.2.0";
const MINIMUM_SUPPORTED_VERSION: &str = "1.1.0";
const PUBLISHED_AT: &str = "2026-03-24T09:00:00+08:00";
const FALLBACK_URL: &str = "https://download.flashim.example.com/playground";
const APK_URL: &str = "https://download.flashim.example.com/playground/flash-im-playground.apk";

pub fn resolve_update_response(query: UpdateQuery) -> UpdateResponse {
    let force_update = is_version_lower(&query.current_version, MINIMUM_SUPPORTED_VERSION);
    let _ = (&query.platform, &query.brand, &query.build_number);

    UpdateResponse {
        app_name: APP_NAME,
        current_version: query.current_version,
        latest_version: LATEST_VERSION,
        minimum_supported_version: MINIMUM_SUPPORTED_VERSION,
        has_update: true,
        force_update,
        title: if force_update {
            "发现关键更新"
        } else {
            "发现新版本"
        },
        release_notes: vec![
            "新增更新系统演示页",
            "支持品牌商店优先更新",
            "支持 APK 应用内下载与安装",
        ],
        published_at: PUBLISHED_AT,
        fallback_url: FALLBACK_URL,
        apk_url: APK_URL,
        stores: build_store_config(),
    }
}

fn build_store_config() -> UpdateStores {
    UpdateStores {
        ios: UpdateStoreGroup {
            app_store: Some(UpdateStoreLink {
                name: "App Store",
                url: "https://apps.apple.com/app/id1234567890",
            }),
            xiaomi: None,
            huawei: None,
            oppo: None,
            vivo: None,
        },
        android: UpdateStoreGroup {
            app_store: None,
            xiaomi: Some(UpdateStoreLink {
                name: "小米应用商店",
                url: "mimarket://details?id=com.hygx.flash_im_playground",
            }),
            huawei: Some(UpdateStoreLink {
                name: "华为应用市场",
                url: "appmarket://details?id=com.hygx.flash_im_playground",
            }),
            oppo: Some(UpdateStoreLink {
                name: "OPPO 软件商店",
                url: "oppomarket://details?packagename=com.hygx.flash_im_playground",
            }),
            vivo: Some(UpdateStoreLink {
                name: "vivo 应用商店",
                url: "vivomarket://details?id=com.hygx.flash_im_playground",
            }),
        },
        harmonyos: UpdateStoreGroup {
            app_store: None,
            xiaomi: None,
            huawei: Some(UpdateStoreLink {
                name: "华为应用市场",
                url: "appmarket://details?id=com.hygx.flash_im_playground",
            }),
            oppo: None,
            vivo: None,
        },
    }
}

fn is_version_lower(current: &str, baseline: &str) -> bool {
    let current_parts = parse_version_parts(current);
    let baseline_parts = parse_version_parts(baseline);

    current_parts < baseline_parts
}

fn parse_version_parts(version: &str) -> Vec<u32> {
    version
        .split('.')
        .map(|segment| segment.parse::<u32>().unwrap_or_default())
        .collect()
}
