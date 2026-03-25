use std::{
    sync::atomic::{AtomicU64, Ordering},
    time::{SystemTime, UNIX_EPOCH},
};

use sqlx::postgres::PgPoolOptions;
use tokio::sync::OnceCell;
use uuid::Uuid;

static MIGRATIONS_READY: OnceCell<()> = OnceCell::const_new();
static PHONE_COUNTER: AtomicU64 = AtomicU64::new(0);

pub async fn prepare_database() -> sqlx::Pool<sqlx::Postgres> {
    let pool = PgPoolOptions::new()
        .max_connections(5)
        .connect(server::config::default_database_url().as_str())
        .await
        .expect("测试数据库应可连接");

    MIGRATIONS_READY
        .get_or_init(|| async {
            server::db::run_migrations(&pool)
                .await
                .expect("测试数据库 migration 应成功");
        })
        .await;

    pool
}

pub fn unique_phone() -> String {
    let base = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_millis() as u64;
    let suffix = (base + PHONE_COUNTER.fetch_add(1, Ordering::Relaxed)) % 1_000_000_000;

    format!("13{suffix:09}")
}

#[allow(dead_code)]
pub fn unique_user_id() -> String {
    Uuid::new_v4().to_string()
}
