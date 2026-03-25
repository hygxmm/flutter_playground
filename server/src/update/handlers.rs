use axum::{Json, extract::Query};

use crate::update::{UpdateQuery, UpdateResponse, resolve_update_response};

pub async fn get_app_update(Query(query): Query<UpdateQuery>) -> Json<UpdateResponse> {
    Json(resolve_update_response(query))
}
