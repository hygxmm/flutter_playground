use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use http_body_util::BodyExt;
use tower::ServiceExt;

#[tokio::test]
async fn get_app_update_for_xiaomi_returns_brand_store_and_apk_url() {
    let response = server::app()
        .oneshot(
            Request::builder()
                .uri("/app/update?platform=android&brand=xiaomi&currentVersion=1.0.0&buildNumber=1")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();

    assert_eq!(value["stores"]["android"]["xiaomi"]["name"], "小米应用商店");
    assert_eq!(
        value["stores"]["android"]["xiaomi"]["url"],
        "mimarket://details?id=com.hygx.flash_im_playground"
    );
    assert_eq!(
        value["apkUrl"],
        "https://download.flashim.example.com/playground/flash-im-playground.apk"
    );
}

#[tokio::test]
async fn get_app_update_below_minimum_supported_version_returns_force_update() {
    let response = server::app()
        .oneshot(
            Request::builder()
                .uri("/app/update?platform=android&brand=oppo&currentVersion=0.9.0&buildNumber=1")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();

    assert_eq!(value["forceUpdate"], true);
    assert_eq!(value["minimumSupportedVersion"], "1.1.0");
    assert_eq!(value["latestVersion"], "1.2.0");
}
