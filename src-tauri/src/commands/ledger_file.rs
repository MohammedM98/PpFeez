//! Excel ledger (SPEC §6.8.7, docs/PLAN-excel-ledger.md). File reads and writes run off the
//! async runtime; the registry itself is a plain database call.

use crate::error::{runtime, AppResult};
use crate::state::AppState;
use ppfeez_core::excel::ledger::{
    LedgerDeleted, LedgerFile, LedgerFilePatch, LedgerFileView, LedgerRowInput, LedgerRowRef, LedgerSendPreview,
    LedgerSent,
};
use ppfeez_core::AppError;
use tauri::ipc::{InvokeBody, Request};
use tauri::State;

#[tauri::command]
pub async fn ledger_files(state: State<'_, AppState>) -> AppResult<Vec<LedgerFile>> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_files()).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_file_link(
    state: State<'_, AppState>,
    path: String,
    label: Option<String>,
    customer_id: Option<i64>,
) -> AppResult<LedgerFile> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_file_link(&path, label.as_deref(), customer_id))
        .await
        .map_err(runtime)?
}

/// A new ledger in the v2 layout; `carryFromFileId` starts it with that file's remaining balance.
#[tauri::command]
pub async fn ledger_file_create(
    state: State<'_, AppState>,
    path: String,
    label: Option<String>,
    customer_id: Option<i64>,
    commission_bps: i64,
    carry_from_file_id: Option<i64>,
) -> AppResult<LedgerFile> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || {
        core.ledger_file_create(&path, label.as_deref(), customer_id, commission_bps, carry_from_file_id)
    })
    .await
    .map_err(runtime)?
}

/// «ترقية الملف»: a v2 copy of a legacy ledger at `path`, which takes its place in the list.
#[tauri::command]
pub async fn ledger_file_convert(state: State<'_, AppState>, file_id: i64, path: String) -> AppResult<LedgerFile> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_file_convert(file_id, &path)).await.map_err(runtime)?
}

/// `{ fileId, label?, customerId?: number | null, isDefault? }`. Tauri's own argument parsing
/// cannot tell an absent `customerId` from `null`, so the patch is read from the raw body.
#[tauri::command]
pub async fn ledger_file_update(state: State<'_, AppState>, request: Request<'_>) -> AppResult<LedgerFile> {
    state.core.guard()?;
    let InvokeBody::Json(body) = request.body() else {
        return Err(AppError::validation("fileId", "طلب غير صالح"));
    };
    let file_id =
        body.get("fileId").and_then(|v| v.as_i64()).ok_or_else(|| AppError::validation("fileId", "الملف غير محدد"))?;
    let patch: LedgerFilePatch =
        serde_json::from_value(body.clone()).map_err(|e| AppError::validation("patch", e.to_string()))?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_file_update(file_id, &patch)).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_file_set_rate(
    state: State<'_, AppState>,
    file_id: i64,
    commission_bps: i64,
) -> AppResult<LedgerFile> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_file_set_rate(file_id, commission_bps))
        .await
        .map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_file_remove(state: State<'_, AppState>, file_id: i64) -> AppResult<()> {
    state.core.guard()?;
    state.core.ledger_file_remove(file_id)
}

#[tauri::command]
pub async fn ledger_view(state: State<'_, AppState>, file_id: i64) -> AppResult<LedgerFileView> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_view(file_id)).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_send_preview(
    state: State<'_, AppState>,
    file_id: i64,
    txn_ids: Vec<i64>,
) -> AppResult<LedgerSendPreview> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_send_preview(file_id, &txn_ids)).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_send(state: State<'_, AppState>, file_id: i64, txn_ids: Vec<i64>) -> AppResult<LedgerSent> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_send(file_id, &txn_ids)).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_row_add(
    state: State<'_, AppState>,
    file_id: i64,
    sheet: String,
    input: LedgerRowInput,
) -> AppResult<LedgerRowRef> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_row_add(file_id, &sheet, &input)).await.map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_row_update(
    state: State<'_, AppState>,
    file_id: i64,
    row: LedgerRowRef,
    patch: LedgerRowInput,
) -> AppResult<LedgerRowRef> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_row_update(file_id, &row, &patch))
        .await
        .map_err(runtime)?
}

#[tauri::command]
pub async fn ledger_rows_delete(
    state: State<'_, AppState>,
    file_id: i64,
    rows: Vec<LedgerRowRef>,
) -> AppResult<LedgerDeleted> {
    state.core.guard()?;
    let core = state.core.clone();
    tauri::async_runtime::spawn_blocking(move || core.ledger_rows_delete(file_id, &rows)).await.map_err(runtime)?
}
