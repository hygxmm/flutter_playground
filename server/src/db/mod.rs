use sqlx::{Pool, Postgres, postgres::PgPoolOptions};

pub type DatabasePool = Pool<Postgres>;

pub fn new_pool(database_url: &str) -> Result<DatabasePool, sqlx::Error> {
    PgPoolOptions::new()
        .max_connections(5)
        .connect_lazy(database_url)
}

pub async fn connect_pool(database_url: &str) -> Result<DatabasePool, sqlx::Error> {
    PgPoolOptions::new()
        .max_connections(5)
        .connect(database_url)
        .await
}

pub async fn run_migrations(pool: &DatabasePool) -> Result<(), sqlx::Error> {
    sqlx::raw_sql(include_str!("../../migrations/0001_auth_schema.sql"))
        .execute(pool)
        .await?;

    Ok(())
}
