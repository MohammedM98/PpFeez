//! Excel ledger (SPEC §6.8.7, docs/PLAN-excel-ledger.md): send transactions straight into an
//! Excel workbook the owner keeps, in the order they were selected; read its numbers; add, edit
//! and delete its rows from PpFeez.
//!
//! The file is the source of truth: every read and every write starts from the bytes on disk.
//! The database only keeps the list of files (`ledger_files`) and a mirror of which PayPal id is
//! in which file (`ledger_file_rows`), refreshed after every read and successful write.
//!
//! Writing never inserts or deletes `<row>` elements and never touches a formula cell: sending
//! fills the template rows after the last used row (keeping each cell's style), deleting shifts
//! the literal values of the following rows up and renumbers the "#" column. Every other part of
//! the package is copied byte for byte (`xlsx::Package`).
//!
//! Layouts: the owner's existing workbook (`legacy`, one merged "status" column) is read and
//! written here. Columns are found by header name (`role_of`), and the type / status of a row
//! goes through one pair of functions (`read_kind_status` / `kind_status_cells`), so the layout
//! PpFeez will create (`v2`, separate type and status columns, a per-row rate) plugs into the
//! same paths.

use super::append::{patch_workbook_xml, remove_calc_chain, Fitter};
use super::ledger_v2;
use super::model::{serial, St};
use super::xlsx::{
    self, apply_edits, cell_empty, cell_num, cell_ref, cell_str, layout, rels_of, resolve, retag, shared_strings,
    tokens, workbook_info, Cell, CellValue, Kind, Package, Row, SheetDoc, StylesDoc,
};
use super::{export_failed, file_locked, is_lock_error, keep_previous, save_atomic, validate_xlsx_path};
use crate::clock::parse_iso;
use crate::commission::CommissionMode;
use crate::customers::{customer_ref, CustomerRef};
use crate::error::{is_unique_violation, AppError, AppResult, ErrorCode};
use crate::money::{decimals, format_amount, parse_amount};
use crate::transactions::{get_dto, Transaction, TxnType};
use crate::Core;
use chrono::{Duration, NaiveDate};
use rusqlite::{params, Connection, OptionalExtension};
use serde::{Deserialize, Deserializer, Serialize};
use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet};
use std::path::Path;

// ===== Contract types (UI-CONTRACT §3 «دفتر Excel») =====

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LedgerLayout {
    Legacy,
    V2,
}

impl LedgerLayout {
    pub fn as_str(self) -> &'static str {
        match self {
            LedgerLayout::Legacy => "legacy",
            LedgerLayout::V2 => "v2",
        }
    }

    pub fn parse(s: &str) -> Option<Self> {
        match s {
            "legacy" => Some(LedgerLayout::Legacy),
            "v2" => Some(LedgerLayout::V2),
            _ => None,
        }
    }
}

/// حوالة · دفعة · معاملة إرسال · رصيد مُرحّل
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LedgerKind {
    Transfer,
    Payout,
    Sent,
    Carried,
}

impl LedgerKind {
    pub fn label_ar(self) -> &'static str {
        match self {
            LedgerKind::Transfer => "حوالة",
            LedgerKind::Payout => "دفعة",
            LedgerKind::Sent => "معاملة إرسال",
            LedgerKind::Carried => "رصيد مُرحّل",
        }
    }
}

/// مكتملة · قيد الانتظار · فشل · مرجعة
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LedgerStatus {
    Completed,
    Pending,
    Failed,
    Refunded,
}

impl LedgerStatus {
    pub fn label_ar(self) -> &'static str {
        match self {
            LedgerStatus::Completed => "مكتملة",
            LedgerStatus::Pending => "قيد الانتظار",
            LedgerStatus::Failed => "فشل",
            LedgerStatus::Refunded => "مرجعة",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LedgerMatch {
    Matched,
    Unmatched,
    Unreviewed,
}

impl LedgerMatch {
    pub fn label_ar(self) -> &'static str {
        match self {
            LedgerMatch::Matched => "مطابق",
            LedgerMatch::Unmatched => "غير مطابق",
            LedgerMatch::Unreviewed => "غير مراجع",
        }
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerFile {
    pub id: i64,
    pub path: String,
    pub label: String,
    pub customer: Option<CustomerRef>,
    pub is_default: bool,
    pub exists: bool,
    pub layout: Option<LedgerLayout>,
    pub commission_bps: Option<i64>,
    pub row_count: i64,
    pub updated_at: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerRowRef {
    pub sheet: String,
    pub row: u32,
    pub fingerprint: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerRow {
    pub sheet: String,
    pub row: u32,
    pub fingerprint: String,
    pub seq: Option<i64>,
    pub date: Option<String>,
    pub date_text: Option<String>,
    pub name: Option<String>,
    pub kind: LedgerKind,
    pub status: Option<LedgerStatus>,
    #[serde(rename = "match")]
    pub matched: Option<LedgerMatch>,
    pub full_minor: Option<i64>,
    pub value_minor: Option<i64>,
    pub commission_bps: Option<i64>,
    pub commission_minor: Option<i64>,
    pub net_minor: Option<i64>,
    pub balance_minor: Option<i64>,
    pub notes: Option<String>,
    pub description: Option<String>,
    pub paypal_txn_id: Option<String>,
    pub payer_email: Option<String>,
    pub method: Option<String>,
    pub network: Option<String>,
    pub payout_ref: Option<String>,
    pub wallet: Option<String>,
    pub txn_id: Option<i64>,
}

impl LedgerRow {
    pub fn to_ref(&self) -> LedgerRowRef {
        LedgerRowRef { sheet: self.sheet.clone(), row: self.row, fingerprint: self.fingerprint.clone() }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerStats {
    pub currency: String,
    pub gross_minor: i64,
    pub commission_minor: i64,
    pub net_minor: i64,
    pub paid_minor: i64,
    pub sent_minor: i64,
    pub carried_minor: i64,
    pub remaining_minor: i64,
    /// Completed transfers (like «عدد الحوالات» in the file).
    pub transfers: i64,
    pub payouts: i64,
    pub sent: i64,
    pub pending: i64,
    pub failed: i64,
    pub refunded: i64,
    pub unmatched: i64,
    pub missing_value: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerSheet {
    pub name: String,
    pub currency: String,
    pub value_currency: String,
    pub used: i64,
    pub capacity: i64,
    pub rows: Vec<LedgerRow>,
    pub stats: LedgerStats,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerFileView {
    pub file: LedgerFile,
    pub sheets: Vec<LedgerSheet>,
    pub total: LedgerStats,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerToAdd {
    pub txn_id: i64,
    pub sheet: String,
    pub seq: i64,
    pub date: String,
    pub name: Option<String>,
    pub full_minor: i64,
    pub value_minor: Option<i64>,
    pub currency: String,
    pub warnings: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerDuplicate {
    pub txn_id: i64,
    pub sheet: String,
    pub seq: Option<i64>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerNotAllowed {
    pub txn_id: i64,
    pub reason_ar: String,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerFree {
    pub sheet: String,
    pub free: i64,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerSendPreview {
    pub file: LedgerFile,
    pub to_add: Vec<LedgerToAdd>,
    pub duplicates: Vec<LedgerDuplicate>,
    pub not_allowed: Vec<LedgerNotAllowed>,
    pub free_after: Vec<LedgerFree>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerSent {
    pub path: String,
    pub added: i64,
    pub skipped_duplicates: i64,
    pub sheets: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerDeleted {
    pub deleted: i64,
}

/// A manual row or an edit; every field is optional in an edit, and `""` clears the cell.
#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerRowInput {
    pub kind: Option<LedgerKind>,
    pub status: Option<LedgerStatus>,
    #[serde(rename = "match")]
    pub matched: Option<LedgerMatch>,
    pub date: Option<String>,
    pub name: Option<String>,
    pub full_text: Option<String>,
    pub value_text: Option<String>,
    pub commission_text: Option<String>,
    pub notes: Option<String>,
    pub description: Option<String>,
    pub method: Option<String>,
    pub network: Option<String>,
    pub payout_ref: Option<String>,
    pub wallet: Option<String>,
}

/// `ledger_file_update`: an absent `customerId` keeps the link, `null` removes it.
#[derive(Debug, Clone, Default, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LedgerFilePatch {
    pub label: Option<String>,
    #[serde(default, deserialize_with = "present")]
    pub customer_id: Option<Option<i64>>,
    pub is_default: Option<bool>,
}

fn present<'de, D: Deserializer<'de>>(d: D) -> Result<Option<Option<i64>>, D::Error> {
    Option::<i64>::deserialize(d).map(Some)
}

// ===== Errors =====

fn layout_err(e: xlsx::Layout) -> AppError {
    AppError::new(ErrorCode::ExcelLayout, e.0)
}

fn changed() -> AppError {
    AppError::new(ErrorCode::LedgerChanged, "الملف تغيّر في Excel — حدّث الصفحة ثم أعد المحاولة")
}

fn full(sheet: &str) -> AppError {
    AppError::new(
        ErrorCode::LedgerFull,
        format!("الورقة «{sheet}» ممتلئة: لا صفوف فارغة باقية في القالب. اختر «ترقية الملف» أو «ملف جديد برصيد مرحّل»."),
    )
}

fn full_reason(sheet: &str) -> String {
    format!("الورقة «{sheet}» ممتلئة — «ترقية الملف» أو «ملف جديد برصيد مرحّل»")
}

// ===== Columns, found by header name =====

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum Role {
    Seq,
    Date,
    Name,
    Full,
    Value,
    Commission,
    Net,
    Balance,
    SentFlag,
    Kind,
    Status,
    Match,
    Notes,
    Description,
    TxnId,
    Key,
    PayerEmail,
    RecipientEmail,
    PaypalCurrency,
    MessageId,
    MessageStatus,
    ExchangeRate,
    Rate,
    Method,
    Network,
    PayoutRef,
    Wallet,
}

/// The header as matched: first line (Arabic), or what precedes " / ", trimmed.
fn header_text(raw: &str) -> String {
    let first = raw.split('\n').next().unwrap_or("");
    let first = first.split(" / ").next().unwrap_or("");
    first.split_whitespace().collect::<Vec<_>>().join(" ")
}

/// Text compared without Arabic diacritics and tatweel ("رصيد مُرحّل" = "رصيد مرحل").
fn plain(s: &str) -> String {
    s.chars()
        .filter(|c| !('\u{064B}'..='\u{0652}').contains(c) && *c != '\u{0640}')
        .collect::<String>()
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
}

fn role_of(header: &str) -> Option<Role> {
    let h = plain(header);
    Some(match h.as_str() {
        "الرقم" => Role::Seq,
        "التاريخ" => Role::Date,
        "اسم المرسل" => Role::Name,
        "المبلغ الكامل من PayPal" => Role::Full,
        "قيمة التحويل" => Role::Value,
        "الصافي" => Role::Net,
        "الرصيد" => Role::Balance,
        "تم الإرسال" => Role::SentFlag,
        "نوع الحركة" => Role::Kind,
        "الحالة" | "حالة الحوالة" => Role::Status,
        "المطابقة" => Role::Match,
        "ملاحظات" => Role::Notes,
        "البيان" => Role::Description,
        "رقم المعاملة" => Role::TxnId,
        "معرف الحوالة في البرنامج" => Role::Key,
        "بريد المرسل" => Role::PayerEmail,
        "بريد المستلم" => Role::RecipientEmail,
        "عملة PayPal" => Role::PaypalCurrency,
        "معرف الرسالة" => Role::MessageId,
        "الحالة في الرسالة" => Role::MessageStatus,
        "سعر الصرف" => Role::ExchangeRate,
        "نسبة العمولة" => Role::Rate,
        "طريقة الدفع" => Role::Method,
        "الشبكة" => Role::Network,
        "رقم حوالة الدفعة" => Role::PayoutRef,
        "عنوان المحفظة" => Role::Wallet,
        _ if h.starts_with("القيمة بالدولار") => Role::Value,
        _ if h.starts_with("المبلغ ب") => Role::Full,
        _ if h.starts_with("العمولة") => Role::Commission,
        _ => return None,
    })
}

/// Columns every ledger sheet needs (the name shown when one is missing).
fn required(layout: LedgerLayout) -> Vec<(Role, &'static str)> {
    let mut r = vec![
        (Role::Seq, "الرقم"),
        (Role::Date, "التاريخ"),
        (Role::Name, "اسم المرسل"),
        (Role::Value, "قيمة التحويل"),
        (Role::Status, "الحالة"),
        (Role::TxnId, "رقم المعاملة"),
    ];
    if layout == LedgerLayout::V2 {
        r.push((Role::Kind, "نوع الحركة"));
    }
    r
}

/// Cell holding the file's commission rate (both layouts).
const RATE_CELL: (u32, u32) = (13, 1);

// ===== Type and status: the only layout-specific mapping =====

fn parse_kind(text: &str) -> Option<LedgerKind> {
    let t = plain(text);
    [LedgerKind::Transfer, LedgerKind::Payout, LedgerKind::Sent, LedgerKind::Carried]
        .into_iter()
        .find(|k| plain(k.label_ar()) == t)
}

fn parse_status(text: &str) -> Option<LedgerStatus> {
    let t = plain(text);
    [LedgerStatus::Completed, LedgerStatus::Pending, LedgerStatus::Failed, LedgerStatus::Refunded]
        .into_iter()
        .find(|s| s.label_ar() == t)
}

fn read_kind_status(
    layout: LedgerLayout,
    kind_text: Option<&str>,
    status_text: Option<&str>,
) -> (LedgerKind, Option<LedgerStatus>) {
    match layout {
        // One merged column: a status for transfers, the type for everything else.
        LedgerLayout::Legacy => {
            let t = status_text.unwrap_or("");
            if let Some(s) = parse_status(t) {
                return (LedgerKind::Transfer, Some(s));
            }
            match parse_kind(t) {
                Some(LedgerKind::Transfer) | None => (LedgerKind::Transfer, None),
                Some(k) => (k, None),
            }
        }
        LedgerLayout::V2 => {
            let kind = kind_text.and_then(parse_kind).unwrap_or(LedgerKind::Transfer);
            let status = if kind == LedgerKind::Transfer { status_text.and_then(parse_status) } else { None };
            (kind, status)
        }
    }
}

fn kind_status_cells(layout: LedgerLayout, kind: LedgerKind, status: Option<LedgerStatus>) -> Vec<(Role, W)> {
    let status = (kind == LedgerKind::Transfer).then(|| status.unwrap_or(LedgerStatus::Completed));
    match layout {
        LedgerLayout::Legacy => {
            let text = match status {
                Some(s) => s.label_ar(),
                None => kind.label_ar(),
            };
            vec![(Role::Status, W::Str(text.into()))]
        }
        LedgerLayout::V2 => vec![
            (Role::Kind, W::Str(kind.label_ar().into())),
            (Role::Status, status.map(|s| W::Str(s.label_ar().into())).unwrap_or(W::Blank)),
        ],
    }
}

fn parse_match(v: &CellValue) -> Option<LedgerMatch> {
    match v {
        CellValue::Other(b) if b == "1" || b.eq_ignore_ascii_case("true") => Some(LedgerMatch::Matched),
        CellValue::Other(b) if b == "0" || b.eq_ignore_ascii_case("false") => Some(LedgerMatch::Unmatched),
        CellValue::Str(s) => match plain(s).as_str() {
            "مطابق" | "مراجع" => Some(LedgerMatch::Matched),
            "غير مطابق" => Some(LedgerMatch::Unmatched),
            "غير مراجع" => Some(LedgerMatch::Unreviewed),
            _ => None,
        },
        _ => None,
    }
}

/// The file's formulas, in f64 like Excel: (commission, net) of a row with a value.
fn row_calc(kind: LedgerKind, status: Option<LedgerStatus>, value: f64, rate: f64) -> (f64, f64) {
    match kind {
        LedgerKind::Payout | LedgerKind::Sent => (0.0, -value.abs()),
        LedgerKind::Carried => (0.0, value),
        LedgerKind::Transfer => {
            let signed = if status == Some(LedgerStatus::Refunded) { -value.abs() } else { value };
            let commission = signed * rate;
            (commission, signed - commission)
        }
    }
}

/// Rows the running balance and the totals count: completed and refunded transfers, payouts,
/// sent transactions and carried balances.
fn counted(kind: LedgerKind, status: Option<LedgerStatus>) -> bool {
    match kind {
        LedgerKind::Transfer => matches!(status, Some(LedgerStatus::Completed) | Some(LedgerStatus::Refunded)),
        _ => true,
    }
}

// ===== Values written =====

#[derive(Debug, Clone)]
enum W {
    Str(String),
    Num(f64),
    Date(NaiveDate),
    Blank,
}

fn to_minor(x: f64, currency: &str) -> i64 {
    (x * 10f64.powi(decimals(currency) as i32)).round() as i64
}

fn num(minor: i64, currency: &str) -> f64 {
    super::to_number(minor, currency)
}

fn fnv(s: &str) -> String {
    let mut h: u64 = 0xcbf29ce484222325;
    for b in s.as_bytes() {
        h ^= *b as u64;
        h = h.wrapping_mul(0x100000001b3);
    }
    format!("{h:016x}")
}

fn date_of_serial(v: f64, date1904: bool) -> Option<NaiveDate> {
    if !(1.0..2_958_466.0).contains(&v) {
        return None;
    }
    let base = if date1904 { NaiveDate::from_ymd_opt(1904, 1, 1)? } else { NaiveDate::from_ymd_opt(1899, 12, 30)? };
    base.checked_add_signed(Duration::days(v.floor() as i64))
}

fn parse_text_date(s: &str) -> Option<NaiveDate> {
    let s = s.trim();
    NaiveDate::parse_from_str(s, "%Y-%m-%d").ok().or_else(|| NaiveDate::parse_from_str(s, "%d/%m/%Y").ok())
}

// ===== Workbook model =====

#[derive(Debug, Clone)]
struct RowData {
    r: u32,
    seq: Option<i64>,
    date: Option<NaiveDate>,
    date_text: Option<String>,
    name: Option<String>,
    kind: LedgerKind,
    status: Option<LedgerStatus>,
    matched: Option<LedgerMatch>,
    full: Option<f64>,
    value: Option<f64>,
    row_rate: Option<f64>,
    notes: Option<String>,
    description: Option<String>,
    txn_id: Option<String>,
    payer_email: Option<String>,
    method: Option<String>,
    network: Option<String>,
    payout_ref: Option<String>,
    wallet: Option<String>,
    fingerprint: String,
}

struct LSheet {
    name: String,
    path: String,
    doc: SheetDoc,
    index: HashMap<u32, usize>,
    cols: HashMap<Role, u32>,
    layout: LedgerLayout,
    header_row: u32,
    /// Template rows (a formula in the net column) of the data area, ascending.
    templates: Vec<u32>,
    template_set: HashSet<u32>,
    /// Cell format of each column (`<cols>`, v2): a cell the writer creates takes it.
    col_styles: HashMap<u32, u32>,
    /// Last row of the data area (before the totals block).
    end_row: u32,
    currency: String,
    value_currency: String,
    rate: Option<f64>,
    /// Used rows (a literal name or value), ascending.
    rows: Vec<RowData>,
    last_used: u32,
    max_seq: i64,
    edits: BTreeMap<u32, BTreeMap<u32, String>>,
}

/// A sheet whose header row was found, before its columns are checked.
struct Found {
    name: String,
    path: String,
    doc: SheetDoc,
    header_row: u32,
    cols: HashMap<Role, u32>,
}

struct Book {
    pkg: Package,
    date1904: bool,
    sst: Vec<String>,
    styles_path: String,
    styles: StylesDoc,
    sheets: Vec<LSheet>,
    layout: LedgerLayout,
}

fn text_of(v: CellValue) -> Option<String> {
    match v {
        CellValue::Str(s) => Some(s.trim().to_string()).filter(|s| !s.is_empty()),
        CellValue::Num(n) => Some(xlsx::num_text(n)),
        CellValue::Other(s) => Some(s.trim().to_string()).filter(|s| !s.is_empty()),
        CellValue::Empty => None,
    }
}

fn number_of(v: &CellValue) -> Option<f64> {
    match v {
        CellValue::Num(n) => Some(*n),
        CellValue::Str(s) => s.trim().replace(',', "").parse::<f64>().ok(),
        _ => None,
    }
}

impl LSheet {
    fn row(&self, r: u32) -> Option<&Row> {
        self.index.get(&r).map(|&i| &self.doc.rows[i])
    }

    fn cell(&self, r: u32, role: Role) -> Option<&Cell> {
        let col = *self.cols.get(&role)?;
        self.row(r)?.cell(col)
    }

    /// A value the owner typed (formula cells read as nothing).
    fn literal(&self, sst: &[String], r: u32, role: Role) -> CellValue {
        match self.cell(r, role) {
            Some(c) if c.f.is_none() => c.value(sst),
            _ => CellValue::Empty,
        }
    }

    fn text(&self, sst: &[String], r: u32, role: Role) -> Option<String> {
        text_of(self.literal(sst, r, role))
    }

    fn has_literal(&self, r: u32, role: Role) -> bool {
        self.cell(r, role).is_some_and(|c| c.has_literal())
    }

    fn is_used(&self, r: u32) -> bool {
        self.has_literal(r, Role::Name) || self.has_literal(r, Role::Value)
    }

    fn is_exchange(&self) -> bool {
        self.value_currency != self.currency
    }

    fn data_rows(&self) -> impl Iterator<Item = &Row> {
        let (a, b) = (self.header_row, self.end_row);
        self.doc.rows.iter().filter(move |r| r.r > a && r.r <= b)
    }

    fn free_rows(&self) -> Vec<u32> {
        self.templates.iter().copied().filter(|r| *r > self.last_used).collect()
    }

    fn row_data(&self, sst: &[String], date1904: bool, r: u32) -> RowData {
        let seq_v = self.literal(sst, r, Role::Seq);
        let seq = number_of(&seq_v).filter(|n| n.fract() == 0.0).map(|n| n as i64);
        let (date, date_text) = match self.literal(sst, r, Role::Date) {
            CellValue::Num(n) => match date_of_serial(n, date1904) {
                Some(d) => (Some(d), None),
                None => (None, Some(xlsx::num_text(n))),
            },
            v => match text_of(v) {
                Some(t) => match parse_text_date(&t) {
                    Some(d) => (Some(d), None),
                    None => (None, Some(t)),
                },
                None => (None, None),
            },
        };
        let (kind, status) = read_kind_status(
            self.layout,
            self.text(sst, r, Role::Kind).as_deref(),
            self.text(sst, r, Role::Status).as_deref(),
        );
        let value_v = self.literal(sst, r, Role::Value);
        let name = self.text(sst, r, Role::Name);
        let txn_id = self.text(sst, r, Role::TxnId);
        let fingerprint = fnv(&format!(
            "{}\u{1f}{}\u{1f}{}\u{1f}{}",
            text_of(seq_v).unwrap_or_default(),
            name.clone().unwrap_or_default(),
            text_of(value_v.clone()).unwrap_or_default(),
            txn_id.clone().unwrap_or_default()
        ));
        RowData {
            r,
            seq,
            date,
            date_text,
            name,
            kind,
            status,
            matched: parse_match(&self.literal(sst, r, Role::Match)),
            full: number_of(&self.literal(sst, r, Role::Full)),
            value: number_of(&value_v),
            row_rate: number_of(&self.literal(sst, r, Role::Rate)),
            notes: self.text(sst, r, Role::Notes),
            description: self.text(sst, r, Role::Description),
            txn_id,
            payer_email: self.text(sst, r, Role::PayerEmail),
            method: self.text(sst, r, Role::Method),
            network: self.text(sst, r, Role::Network),
            payout_ref: self.text(sst, r, Role::PayoutRef),
            wallet: self.text(sst, r, Role::Wallet),
            fingerprint,
        }
    }

    fn used_row(&self, r: u32) -> Option<&RowData> {
        self.rows.binary_search_by_key(&r, |d| d.r).ok().map(|i| &self.rows[i])
    }

    /// Check a reference read earlier against the file as it is now.
    fn check_ref(&self, rf: &LedgerRowRef) -> AppResult<&RowData> {
        match self.used_row(rf.row) {
            Some(d) if d.fingerprint == rf.fingerprint => Ok(d),
            _ => Err(changed()),
        }
    }

    fn set(&mut self, r: u32, col: u32, xml: String) {
        self.edits.entry(r).or_default().insert(col, xml);
    }

    /// Write one value into the row's cell of `role`, keeping the cell's style. Missing columns
    /// and formula cells are skipped. Returns whether something was written.
    fn write(&mut self, fitter: &mut Fitter<'_>, date1904: bool, r: u32, role: Role, v: &W) -> bool {
        let Some(&col) = self.cols.get(&role) else { return false };
        let existing = self.row(r).and_then(|row| row.cell(col));
        if existing.is_some_and(|c| c.f.is_some()) {
            return false;
        }
        let s = existing.and_then(|c| c.s).or_else(|| self.col_styles.get(&col).copied());
        let xml = match v {
            W::Str(t) => cell_str(col, r, s, t),
            W::Num(n) => cell_num(col, r, s, *n),
            W::Date(d) => {
                let s = fitter.fit(s, St::Date);
                cell_num(col, r, s, serial(d.and_hms_opt(0, 0, 0).expect("midnight"), date1904))
            }
            W::Blank => {
                if existing.is_none() {
                    return false;
                }
                cell_empty(col, r, s)
            }
        };
        self.set(r, col, xml);
        true
    }

    /// The worksheet XML with the edits applied (rows are rebuilt cell by cell, their other
    /// cells copied as they are; `spans` is kept when it still covers the row).
    fn apply(&self) -> String {
        let xml = self.doc.xml.as_str();
        let mut edits: Vec<(usize, usize, String)> = vec![];
        let mut inserts: BTreeMap<usize, String> = BTreeMap::new();
        for (r, changes) in &self.edits {
            match self.row(*r) {
                Some(row) => edits.push((row.start, row.end, rebuild_row(xml, row, changes))),
                None => {
                    let pos = self.doc.rows.iter().find(|x| x.r > *r).map(|x| x.start).unwrap_or(self.doc.data_close);
                    let cells: String = changes.values().cloned().collect();
                    inserts.entry(pos).or_default().push_str(&format!(r#"<row r="{r}">{cells}</row>"#));
                }
            }
        }
        if let Some((s, e)) = self.doc.data_empty {
            let all: String = inserts.values().cloned().collect();
            edits.push((s, e, format!("<sheetData>{all}</sheetData>")));
        } else {
            for (pos, text) in inserts {
                edits.push((pos, pos, text));
            }
        }
        apply_edits(xml, edits)
    }
}

fn rebuild_row(xml: &str, row: &Row, changes: &BTreeMap<u32, String>) -> String {
    let mut cells: BTreeMap<u32, String> = row.cells.iter().map(|c| (c.col, xml[c.start..c.end].to_string())).collect();
    for (col, x) in changes {
        cells.insert(*col, x.clone());
    }
    let spans_ok = row
        .tok
        .attr("spans")
        .and_then(|s| {
            let (a, b) = s.split_once(':')?;
            Some((a.trim().parse::<u32>().ok()?, b.trim().parse::<u32>().ok()?))
        })
        .is_some_and(|(a, b)| cells.keys().all(|c| *c >= a && *c <= b));
    let head = if row.tok.kind == Kind::Start && spans_ok {
        xml[row.tok.start..row.tok.end].to_string()
    } else {
        let mut tok = row.tok.clone();
        tok.kind = Kind::Start;
        if spans_ok {
            retag(&tok, &[], &[])
        } else {
            retag(&tok, &[], &["spans"])
        }
    };
    format!("{head}{}</row>", cells.into_values().collect::<String>())
}

/// A literal cell moved to another row: the same XML with its reference changed.
fn moved_cell(xml: &str, cell: &Cell, col: u32, r: u32) -> String {
    let raw = &xml[cell.start..cell.end];
    match tokens(raw).ok().and_then(|t| t.into_iter().next()) {
        Some(t) => format!("{}{}", retag(&t, &[("r", cell_ref(col, r))], &[]), &raw[t.end..]),
        None => cell_empty(col, r, cell.s),
    }
}

/// `style` of the `<col>` elements of a worksheet (single columns or short ranges).
fn col_styles(xml: &str) -> HashMap<u32, u32> {
    let mut out = HashMap::new();
    let Some(a) = xml.find("<cols>") else { return out };
    let Some(b) = xml[a..].find("</cols>") else { return out };
    let Ok(toks) = tokens(&xml[a..a + b + "</cols>".len()]) else { return out };
    for t in toks.iter().filter(|t| t.name == "col" && t.kind != Kind::End) {
        let n = |k: &str| t.attr(k).and_then(|v| v.parse::<u32>().ok());
        if let (Some(min), Some(max), Some(style)) = (n("min"), n("max"), n("style")) {
            if max >= min && max - min < 256 {
                for c in min..=max {
                    out.insert(c, style);
                }
            }
        }
    }
    out
}

fn currency_from_format(code: &str) -> Option<&'static str> {
    if code.contains('₪') {
        Some("ILS")
    } else if code.contains('€') {
        Some("EUR")
    } else if code.contains('$') {
        Some("USD")
    } else if code.contains('£') {
        Some("GBP")
    } else if code.contains('₺') {
        Some("TRY")
    } else {
        None
    }
}

fn currency_from_name(name: &str) -> Option<&'static str> {
    if name.contains('₪') || name.contains("شيكل") {
        Some("ILS")
    } else if name.contains('€') || name.contains("يورو") {
        Some("EUR")
    } else if name.contains('$') || name.contains("دولار") || name.contains("USD") {
        Some("USD")
    } else {
        None
    }
}

impl Book {
    fn open(bytes: Vec<u8>) -> AppResult<Book> {
        Self::parse(bytes).map_err(layout_err)?
    }

    fn parse(bytes: Vec<u8>) -> xlsx::LResult<AppResult<Book>> {
        let mut pkg = Package::open(bytes)?;
        let wb = workbook_info(&mut pkg)?;
        let sst = shared_strings(&mut pkg)?;
        let wb_rels = rels_of(&mut pkg, "xl/workbook.xml")?;
        let styles_path = wb_rels
            .iter()
            .find(|r| r.typ.ends_with("/styles"))
            .map(|r| resolve("xl/workbook.xml", &r.target))
            .ok_or_else(|| layout("ملف Excel بلا أنماط (styles)."))?;
        let styles = StylesDoc::parse(pkg.read(&styles_path)?.ok_or_else(|| layout("ملف Excel بلا أنماط."))?)?;
        let mut found: Vec<Found> = vec![];
        for s in &wb.sheets {
            let Some(xml) = pkg.read(&s.path)? else { continue };
            let doc = SheetDoc::parse(xml)?;
            let header = doc.rows.iter().take_while(|r| r.r <= 10).find(|r| {
                let names: Vec<String> = r
                    .cells
                    .iter()
                    .filter_map(|c| match c.value(&sst) {
                        CellValue::Str(t) => Some(plain(&header_text(&t))),
                        _ => None,
                    })
                    .collect();
                names.iter().any(|n| n == "اسم المرسل") && names.iter().any(|n| n == "الرقم")
            });
            let Some(header) = header else { continue };
            let mut cols: HashMap<Role, u32> = HashMap::new();
            for c in &header.cells {
                if let CellValue::Str(t) = c.value(&sst) {
                    if let Some(role) = role_of(&header_text(&t)) {
                        cols.entry(role).or_insert(c.col);
                    }
                }
            }
            let hr = header.r;
            found.push(Found { name: s.name.clone(), path: s.path.clone(), doc, header_row: hr, cols });
        }
        if found.is_empty() {
            return Ok(Err(AppError::new(
                ErrorCode::ExcelLayout,
                "لم أجد في الملف ورقة دفتر (صف عناوين فيه «الرقم» و«اسم المرسل» في أول 10 صفوف). اختر ملف الدفتر الصحيح.",
            )));
        }
        let v2 = found.iter().any(|f| f.cols.contains_key(&Role::Kind))
            || xlsx::custom_property(&mut pkg, "PpFeezLedger")?.as_deref() == Some("2");
        let layout_kind = if v2 { LedgerLayout::V2 } else { LedgerLayout::Legacy };
        let mut sheets = vec![];
        for Found { name, path, doc, header_row: hr, cols } in found {
            for (role, label) in required(layout_kind) {
                if !cols.contains_key(&role) {
                    return Ok(Err(AppError::new(
                        ErrorCode::ExcelLayout,
                        format!("لم أجد عمود «{label}» في ورقة «{name}». أعد العنوان كما كان ثم أعد المحاولة."),
                    )));
                }
            }
            match LSheet::build(name, path, doc, hr, cols, layout_kind, &sst, &styles, wb.date1904) {
                Ok(s) => sheets.push(s),
                Err(e) => return Ok(Err(e)),
            }
        }
        Ok(Ok(Book { pkg, date1904: wb.date1904, sst, styles_path, styles, sheets, layout: layout_kind }))
    }

    fn sheet_index(&self, name: &str) -> AppResult<usize> {
        self.sheets.iter().position(|s| s.name == name).ok_or_else(|| AppError::not_found(&format!("الورقة «{name}»")))
    }

    fn rate_bps(&self) -> Option<i64> {
        self.sheets.iter().find_map(|s| s.rate).map(|r| (r * 10_000.0).round() as i64)
    }

    fn row_count(&self) -> i64 {
        self.sheets.iter().map(|s| s.rows.len() as i64).sum()
    }

    /// Every PayPal id in the data area of every sheet: (id, sheet, seq).
    fn paypal_ids(&self) -> Vec<(String, String, Option<i64>)> {
        let mut out = vec![];
        for s in &self.sheets {
            for row in s.data_rows() {
                if let Some(id) = s.text(&self.sst, row.r, Role::TxnId) {
                    let seq = number_of(&s.literal(&self.sst, row.r, Role::Seq))
                        .filter(|n| n.fract() == 0.0)
                        .map(|n| n as i64);
                    out.push((id, s.name.clone(), seq));
                }
            }
        }
        out
    }

    /// The new package: edited sheets, recalculation on open, no calcChain.
    fn finish(mut self) -> AppResult<Vec<u8>> {
        let edited: Vec<(String, String)> =
            self.sheets.iter().filter(|s| !s.edits.is_empty()).map(|s| (s.path.clone(), s.apply())).collect();
        for (path, xml) in edited {
            self.pkg.put(&path, xml);
        }
        let wb_xml =
            self.pkg.read("xl/workbook.xml").map_err(layout_err)?.ok_or_else(|| export_failed("workbook.xml"))?;
        self.pkg.put("xl/workbook.xml", patch_workbook_xml(&wb_xml, &[]).map_err(layout_err)?);
        remove_calc_chain(&mut self.pkg).map_err(layout_err)?;
        if self.styles.is_changed() {
            let styles_path = self.styles_path.clone();
            self.pkg.put(&styles_path, self.styles.serialize());
        }
        self.pkg.finish().map_err(export_failed)
    }
}

impl LSheet {
    #[allow(clippy::too_many_arguments)]
    fn build(
        name: String,
        path: String,
        doc: SheetDoc,
        header_row: u32,
        cols: HashMap<Role, u32>,
        layout: LedgerLayout,
        sst: &[String],
        styles: &StylesDoc,
        date1904: bool,
    ) -> AppResult<LSheet> {
        let index: HashMap<u32, usize> = doc.rows.iter().enumerate().map(|(i, r)| (r.r, i)).collect();
        let date_col = cols[&Role::Date];
        // The data area ends before the totals block («الإجمالي» in the date column).
        let totals = doc.rows.iter().filter(|r| r.r > header_row).find(|r| {
            r.cell(date_col)
                .is_some_and(|c| matches!(c.value(sst), CellValue::Str(t) if t.trim().starts_with("الإجمالي")))
        });
        let net_col = cols.get(&Role::Net).copied();
        let is_template = |r: &Row| match net_col {
            Some(c) => r.cell(c).is_some_and(|c| c.f.is_some()),
            None => true,
        };
        // v2 has no totals block: the data area ends at the last template row, so whatever the
        // owner writes below the table is not part of it.
        let last_template = || doc.rows.iter().rev().find(|r| r.r > header_row && is_template(r)).map(|r| r.r);
        let end_row = match (totals, layout) {
            (Some(t), _) => t.r - 1,
            (None, LedgerLayout::V2) => last_template().unwrap_or(header_row),
            (None, LedgerLayout::Legacy) => doc.rows.last().map(|r| r.r).unwrap_or(header_row),
        };
        let templates: Vec<u32> =
            doc.rows.iter().filter(|r| r.r > header_row && r.r <= end_row && is_template(r)).map(|r| r.r).collect();
        let col_styles = if layout == LedgerLayout::V2 { col_styles(&doc.xml) } else { HashMap::new() };
        let mut sheet = LSheet {
            name,
            path,
            doc,
            index,
            cols,
            layout,
            header_row,
            template_set: templates.iter().copied().collect(),
            col_styles,
            templates,
            end_row,
            currency: String::new(),
            value_currency: String::new(),
            rate: None,
            rows: vec![],
            last_used: header_row,
            max_seq: 0,
            edits: BTreeMap::new(),
        };
        let used: Vec<u32> = sheet.data_rows().map(|r| r.r).filter(|r| sheet.is_used(*r)).collect();
        sheet.rows = used.iter().map(|r| sheet.row_data(sst, date1904, *r)).collect();
        sheet.last_used = used.last().copied().unwrap_or(header_row);
        sheet.max_seq = sheet.rows.iter().filter_map(|d| d.seq).max().unwrap_or(0);
        sheet.rate = sheet
            .row(RATE_CELL.1)
            .and_then(|r| r.cell(RATE_CELL.0))
            .and_then(|c| number_of(&c.value(sst)))
            .filter(|r| (0.0..=1.0).contains(r));
        // Currency: majority of «عملة PayPal», else the amount column's format, else the name.
        let mut votes: BTreeMap<String, usize> = BTreeMap::new();
        for d in &sheet.rows {
            if let Some(c) = sheet.text(sst, d.r, Role::PaypalCurrency) {
                let c = c.to_ascii_uppercase();
                if c.len() == 3 && c.chars().all(|x| x.is_ascii_alphabetic()) {
                    *votes.entry(c).or_default() += 1;
                }
            }
        }
        let by_votes = votes.into_iter().max_by_key(|(_, n)| *n).map(|(c, _)| c);
        let by_format = || {
            let col = sheet.cols.get(&Role::Full).or_else(|| sheet.cols.get(&Role::Value))?;
            let row = sheet.templates.first().copied()?;
            let s = sheet
                .row(row)
                .and_then(|r| r.cell(*col))
                .and_then(|c| c.s)
                .or_else(|| sheet.col_styles.get(col).copied())? as usize;
            let code = styles.fmt_code(styles.xf_num_fmt(s))?;
            currency_from_format(&code).map(str::to_string)
        };
        let currency = by_votes.or_else(by_format).or_else(|| currency_from_name(&sheet.name).map(str::to_string));
        let Some(currency) = currency else {
            return Err(AppError::new(
                ErrorCode::ExcelLayout,
                format!("لم أعرف عملة ورقة «{}». اكتب رمز العملة في تنسيق عمود المبلغ أو في اسم الورقة.", sheet.name),
            ));
        };
        sheet.value_currency =
            if sheet.cols.contains_key(&Role::ExchangeRate) { "USD".to_string() } else { currency.clone() };
        sheet.currency = currency;
        Ok(sheet)
    }
}

// ===== Numbers =====

#[derive(Debug, Clone, Default)]
struct Acc {
    gross: f64,
    commission: f64,
    net: f64,
    paid: f64,
    sent: f64,
    carried: f64,
    transfers: i64,
    payouts: i64,
    sent_n: i64,
    pending: i64,
    failed: i64,
    refunded: i64,
    unmatched: i64,
    missing: i64,
}

impl Acc {
    fn add(&mut self, o: &Acc) {
        self.gross += o.gross;
        self.commission += o.commission;
        self.net += o.net;
        self.paid += o.paid;
        self.sent += o.sent;
        self.carried += o.carried;
        self.transfers += o.transfers;
        self.payouts += o.payouts;
        self.sent_n += o.sent_n;
        self.pending += o.pending;
        self.failed += o.failed;
        self.refunded += o.refunded;
        self.unmatched += o.unmatched;
        self.missing += o.missing;
    }

    fn stats(&self, currency: &str) -> LedgerStats {
        let m = |x: f64| to_minor(x, currency);
        LedgerStats {
            currency: currency.to_string(),
            gross_minor: m(self.gross),
            commission_minor: m(self.commission),
            net_minor: m(self.net),
            paid_minor: m(self.paid),
            sent_minor: m(self.sent),
            carried_minor: m(self.carried),
            remaining_minor: m(self.net - self.paid - self.sent + self.carried),
            transfers: self.transfers,
            payouts: self.payouts,
            sent: self.sent_n,
            pending: self.pending,
            failed: self.failed,
            refunded: self.refunded,
            unmatched: self.unmatched,
            missing_value: self.missing,
        }
    }
}

/// The sheet's rows with the file's formulas computed (commission, net, running balance) and
/// its totals, like rows 1–2 / 404–413 of the owner's workbook.
fn sheet_view(s: &LSheet, txn_ids: &HashMap<String, i64>) -> (Vec<LedgerRow>, Acc) {
    let file_rate = s.rate.unwrap_or(0.0);
    let mut acc = Acc::default();
    let mut balance = 0.0;
    let mut rows = vec![];
    for d in &s.rows {
        let rate = d.row_rate.unwrap_or(file_rate);
        let mut calc = None;
        if let Some(v) = d.value {
            let (c, n) = row_calc(d.kind, d.status, v, rate);
            if counted(d.kind, d.status) {
                balance += n;
                match d.kind {
                    LedgerKind::Transfer => {
                        acc.commission += c;
                        acc.net += n;
                        acc.gross += c + n;
                    }
                    LedgerKind::Payout => acc.paid -= n,
                    LedgerKind::Sent => acc.sent -= n,
                    LedgerKind::Carried => acc.carried += n,
                }
            }
            calc = Some((c, n, balance));
        } else {
            acc.missing += 1;
        }
        match (d.kind, d.status) {
            (LedgerKind::Transfer, Some(LedgerStatus::Completed)) if d.name.is_some() => acc.transfers += 1,
            (LedgerKind::Transfer, Some(LedgerStatus::Pending)) => acc.pending += 1,
            (LedgerKind::Transfer, Some(LedgerStatus::Failed)) => acc.failed += 1,
            (LedgerKind::Transfer, Some(LedgerStatus::Refunded)) => acc.refunded += 1,
            (LedgerKind::Payout, _) if d.value.is_some() => acc.payouts += 1,
            (LedgerKind::Sent, _) if d.value.is_some() => acc.sent_n += 1,
            _ => {}
        }
        if d.name.is_some() && matches!(d.matched, Some(LedgerMatch::Unmatched) | Some(LedgerMatch::Unreviewed)) {
            acc.unmatched += 1;
        }
        let vc = &s.value_currency;
        rows.push(LedgerRow {
            sheet: s.name.clone(),
            row: d.r,
            fingerprint: d.fingerprint.clone(),
            seq: d.seq,
            date: d.date.map(|x| x.format("%Y-%m-%d").to_string()),
            date_text: d.date_text.clone(),
            name: d.name.clone(),
            kind: d.kind,
            status: d.status,
            matched: d.matched,
            full_minor: d.full.map(|x| to_minor(x, &s.currency)),
            value_minor: d.value.map(|x| to_minor(x, vc)),
            commission_bps: d.row_rate.map(|r| (r * 10_000.0).round() as i64),
            commission_minor: calc.map(|c| to_minor(c.0, vc)),
            net_minor: calc.map(|c| to_minor(c.1, vc)),
            balance_minor: calc.filter(|_| counted(d.kind, d.status)).map(|c| to_minor(c.2, vc)),
            notes: d.notes.clone(),
            description: d.description.clone(),
            paypal_txn_id: d.txn_id.clone(),
            payer_email: d.payer_email.clone(),
            method: d.method.clone(),
            network: d.network.clone(),
            payout_ref: d.payout_ref.clone(),
            wallet: d.wallet.clone(),
            txn_id: d.txn_id.as_ref().and_then(|t| txn_ids.get(t).copied()),
        });
    }
    (rows, acc)
}

/// The rate column of a v2 row sent to a customer's ledger (PLAN §5): empty means the file's
/// rate (`M1`); the program writes it only when the commission of the transaction, assigned to
/// that customer, differs from it. A fixed commission is written as its exact share of the value,
/// so the file's own formula gives back the fixed amount without the formula cell being touched.
fn row_rate(
    layout: LedgerLayout,
    s: &LSheet,
    file_customer: Option<i64>,
    t: &Transaction,
    value_minor: Option<i64>,
    warnings: &mut Vec<String>,
) -> Option<f64> {
    if layout != LedgerLayout::V2 || !s.cols.contains_key(&Role::Rate) {
        return None;
    }
    let customer = file_customer?;
    if t.customer.as_ref().map(|c| c.id) != Some(customer) {
        return None;
    }
    let file_bps = s.rate.map(|r| (r * 10_000.0).round() as i64);
    match t.commission_mode? {
        CommissionMode::Percent => {
            let bps = t.commission_bps?;
            (Some(bps) != file_bps).then_some(bps as f64 / 10_000.0)
        }
        CommissionMode::Fixed => {
            let c = t.commission_minor?;
            match value_minor {
                Some(v) if v != 0 => {
                    let rate = c as f64 / v as f64;
                    (Some(rate) != s.rate).then_some(rate)
                }
                _ => {
                    warnings.push(format!(
                        "عمولة ثابتة {} — اكتبها بعد إدخال القيمة بالدولار",
                        format_amount(c, &t.currency)
                    ));
                    None
                }
            }
        }
    }
}

/// Every sheet with its rows and numbers, and the file's total (the sheets valued in USD, or
/// in the first sheet's currency when none is).
fn book_view(book: &Book, txn_ids: &HashMap<String, i64>) -> (Vec<LedgerSheet>, LedgerStats) {
    let total_currency = book
        .sheets
        .iter()
        .map(|s| s.value_currency.clone())
        .find(|c| c == "USD")
        .or_else(|| book.sheets.first().map(|s| s.value_currency.clone()))
        .unwrap_or_else(|| "USD".into());
    let mut total = Acc::default();
    let mut sheets = vec![];
    for s in &book.sheets {
        let (rows, acc) = sheet_view(s, txn_ids);
        if s.value_currency == total_currency {
            total.add(&acc);
        }
        sheets.push(LedgerSheet {
            name: s.name.clone(),
            currency: s.currency.clone(),
            value_currency: s.value_currency.clone(),
            used: s.rows.len() as i64,
            capacity: s.templates.len() as i64,
            rows,
            stats: acc.stats(&s.value_currency),
        });
    }
    (sheets, total.stats(&total_currency))
}

/// The cells of a row copied from another ledger into a v2 sheet (`ledger_file_convert`): every
/// literal value by column name, the merged legacy status split into type + status, a date the
/// engine understood as a real date (anything else kept as it was). Formula columns are skipped
/// by the writer itself.
fn copy_cells(src: &LSheet, sst: &[String], d: &RowData) -> Vec<(Role, W)> {
    let mut out: Vec<(Role, W)> = vec![];
    let mut roles: Vec<Role> = src.cols.keys().copied().collect();
    roles.sort();
    for role in roles {
        if matches!(
            role,
            Role::Kind
                | Role::Status
                | Role::Match
                | Role::Date
                | Role::SentFlag
                | Role::Commission
                | Role::Net
                | Role::Balance
                | Role::ExchangeRate
        ) {
            continue;
        }
        match src.literal(sst, d.r, role) {
            CellValue::Empty => {}
            CellValue::Num(n) => out.push((role, W::Num(n))),
            CellValue::Str(t) | CellValue::Other(t) => {
                if !t.is_empty() {
                    out.push((role, W::Str(t)));
                }
            }
        }
    }
    match (d.date, src.literal(sst, d.r, Role::Date)) {
        (Some(date), _) => out.push((Role::Date, W::Date(date))),
        (None, CellValue::Num(n)) => out.push((Role::Date, W::Num(n))),
        (None, CellValue::Str(t) | CellValue::Other(t)) if !t.is_empty() => out.push((Role::Date, W::Str(t))),
        _ => {}
    }
    // Type and status: a status the engine does not know is kept as typed (it reads the same).
    out.push((Role::Kind, W::Str(d.kind.label_ar().into())));
    let status_text = src.text(sst, d.r, Role::Status);
    let status = match (d.kind, d.status) {
        (LedgerKind::Transfer, Some(st)) => W::Str(st.label_ar().into()),
        (LedgerKind::Transfer, None) => match status_text {
            Some(t) if parse_kind(&t).is_none() => W::Str(t),
            _ => W::Blank,
        },
        _ => W::Blank,
    };
    out.push((Role::Status, status));
    let matched = match (d.matched, src.text(sst, d.r, Role::Match)) {
        (Some(m), _) => W::Str(m.label_ar().into()),
        (None, Some(t)) => W::Str(t),
        (None, None) => W::Blank,
    };
    out.push((Role::Match, matched));
    out
}

/// Sheets of the v2 file that replaces `book` (same names and currencies).
fn specs_of(book: &Book) -> AppResult<Vec<ledger_v2::SheetSpec>> {
    book.sheets
        .iter()
        .map(|s| {
            if ledger_v2::money_format(&s.currency).is_none() {
                return Err(AppError::new(
                    ErrorCode::ExcelLayout,
                    format!("لا أستطيع إنشاء ورقة بعملة {} في الشكل الجديد", s.currency),
                ));
            }
            Ok(ledger_v2::SheetSpec { name: s.name.clone(), currency: s.currency.clone(), exchange: s.is_exchange() })
        })
        .collect()
}

/// "#" and PayPal id of a row, to check an upgrade kept every row in its place.
type SeqAndId = (Option<i64>, Option<String>);

fn path_taken() -> AppError {
    AppError::new(ErrorCode::Duplicate, "يوجد ملف بهذا الاسم في هذا المجلد؛ اختر اسماً آخر").with_field("path")
}

// ===== Database =====

struct FileRec {
    id: i64,
    path: String,
    label: String,
    customer_id: Option<i64>,
    is_default: bool,
    layout: Option<String>,
    commission_bps: Option<i64>,
    row_count: i64,
    updated_at: Option<String>,
}

const FILE_COLS: &str = "id, path, label, customer_id, is_default, layout, commission_bps, row_count, updated_at";

fn file_from(r: &rusqlite::Row<'_>) -> rusqlite::Result<FileRec> {
    Ok(FileRec {
        id: r.get(0)?,
        path: r.get(1)?,
        label: r.get(2)?,
        customer_id: r.get(3)?,
        is_default: r.get(4)?,
        layout: r.get(5)?,
        commission_bps: r.get(6)?,
        row_count: r.get(7)?,
        updated_at: r.get(8)?,
    })
}

fn file_rec(conn: &Connection, id: i64) -> AppResult<FileRec> {
    conn.query_row(&format!("SELECT {FILE_COLS} FROM ledger_files WHERE id = ?1"), params![id], file_from)
        .optional()?
        .ok_or_else(|| AppError::not_found("ملف الدفتر"))
}

fn to_file(conn: &Connection, f: FileRec) -> AppResult<LedgerFile> {
    let customer = match f.customer_id {
        Some(id) => customer_ref(conn, id).ok(),
        None => None,
    };
    Ok(LedgerFile {
        id: f.id,
        exists: Path::new(&f.path).is_file(),
        path: f.path,
        label: f.label,
        customer,
        is_default: f.is_default,
        layout: f.layout.as_deref().and_then(LedgerLayout::parse),
        commission_bps: f.commission_bps,
        row_count: f.row_count,
        updated_at: f.updated_at,
    })
}

fn read_bytes(path: &str) -> AppResult<Vec<u8>> {
    std::fs::read(path).map_err(|e| {
        if e.kind() == std::io::ErrorKind::NotFound {
            AppError::new(ErrorCode::NotFound, format!("لم أجد ملف الدفتر في {path}. اربط الملف من مكانه الجديد"))
        } else if is_lock_error(&e) {
            file_locked()
        } else {
            export_failed(e)
        }
    })
}

/// One transaction prepared for a sheet row.
struct Planned {
    txn: Transaction,
    sheet: usize,
    row: u32,
    seq: i64,
    date: NaiveDate,
    name: Option<String>,
    full_minor: i64,
    value_minor: Option<i64>,
    warnings: Vec<String>,
    mailbox_email: Option<String>,
    /// v2 file of the transaction's customer: the row's own rate when it differs from the file's.
    rate: Option<f64>,
}

struct SendPlan {
    add: Vec<Planned>,
    duplicates: Vec<LedgerDuplicate>,
    not_allowed: Vec<LedgerNotAllowed>,
    /// Sheets that ran out of template rows.
    full: Vec<String>,
    free_after: Vec<LedgerFree>,
}

impl Core {
    // ----- helpers -----

    fn ledger_file_get(&self, id: i64) -> AppResult<LedgerFile> {
        let conn = self.conn();
        let f = file_rec(&conn, id)?;
        to_file(&conn, f)
    }

    fn ledger_path(&self, id: i64) -> AppResult<String> {
        Ok(file_rec(&self.conn(), id)?.path)
    }

    /// Refresh the cached layout / rate / row count and the PayPal id mirror from the file.
    fn ledger_refresh(&self, id: i64, book: &Book, wrote: bool) -> AppResult<()> {
        let now = self.now_iso();
        let conn = self.conn();
        let tx = conn.unchecked_transaction()?;
        tx.execute(
            "UPDATE ledger_files SET layout = ?1, commission_bps = ?2, row_count = ?3,
             updated_at = CASE WHEN ?4 THEN ?5 ELSE updated_at END WHERE id = ?6",
            params![book.layout.as_str(), book.rate_bps(), book.row_count(), wrote, now, id],
        )?;
        tx.execute("DELETE FROM ledger_file_rows WHERE file_id = ?1", params![id])?;
        {
            let mut stmt = tx.prepare(
                "INSERT OR IGNORE INTO ledger_file_rows (file_id, paypal_txn_id, sheet, seq) VALUES (?1, ?2, ?3, ?4)",
            )?;
            for (pid, sheet, seq) in book.paypal_ids() {
                stmt.execute(params![id, pid, sheet, seq])?;
            }
        }
        tx.commit()?;
        Ok(())
    }

    /// Build, verify with an independent reader, then save (`.previous.xlsx`, temp + rename).
    /// Returns the file as written, read back.
    fn ledger_save(&self, path: &str, book: Book, verify: impl FnOnce(&Book) -> Result<(), String>) -> AppResult<Book> {
        // Sheets left alone are copied byte for byte; the independent reader checks the others.
        let names: Vec<String> = book.sheets.iter().filter(|s| !s.edits.is_empty()).map(|s| s.name.clone()).collect();
        let bytes = book.finish()?;
        let check = Book::open(bytes.clone()).map_err(|e| export_failed(format!("self-check: {}", e.message_ar)))?;
        verify(&check).map_err(|e| export_failed(format!("self-check: {e}")))?;
        {
            use calamine::{Reader, Xlsx};
            let mut wb: Xlsx<_> = Xlsx::new(std::io::Cursor::new(bytes.clone()))
                .map_err(|e| export_failed(format!("self-check: {e}")))?;
            for n in &names {
                wb.worksheet_range(n).map_err(|e| export_failed(format!("self-check {n}: {e}")))?;
            }
        }
        if let Some(e) = self.excel_fault.lock().unwrap_or_else(|e| e.into_inner()).clone() {
            return Err(e);
        }
        let p = Path::new(path);
        if p.exists() {
            keep_previous(p)?;
        }
        save_atomic(&bytes, p)?;
        Ok(check)
    }

    fn txn_ids_by_paypal(&self, book: &Book) -> AppResult<HashMap<String, i64>> {
        let ids: Vec<String> =
            book.sheets.iter().flat_map(|s| s.rows.iter().filter_map(|d| d.txn_id.clone())).collect();
        if ids.is_empty() {
            return Ok(HashMap::new());
        }
        let conn = self.conn();
        let mut stmt = conn.prepare(
            "SELECT paypal_txn_id, id FROM paypal_transactions WHERE paypal_txn_id IN (SELECT value FROM json_each(?1))",
        )?;
        let json = serde_json::to_string(&ids)?;
        let rows = stmt.query_map(params![json], |r| Ok((r.get::<_, String>(0)?, r.get::<_, i64>(1)?)))?;
        Ok(rows.collect::<Result<_, _>>()?)
    }

    fn local_date(&self, iso: &str) -> NaiveDate {
        parse_iso(iso).map(|d| self.clock.utc_to_local(d).date()).unwrap_or_else(|| self.clock.today())
    }

    // ----- the list of files -----

    pub fn ledger_files(&self) -> AppResult<Vec<LedgerFile>> {
        let conn = self.conn();
        let recs: Vec<FileRec> = {
            let mut stmt = conn.prepare(&format!(
                "SELECT {FILE_COLS} FROM ledger_files ORDER BY is_default DESC, label COLLATE NOCASE, id"
            ))?;
            let v = stmt.query_map([], file_from)?.collect::<Result<_, _>>()?;
            v
        };
        recs.into_iter().map(|f| to_file(&conn, f)).collect()
    }

    /// Register an existing ledger workbook. The first file becomes the default.
    pub fn ledger_file_link(&self, path: &str, label: Option<&str>, customer_id: Option<i64>) -> AppResult<LedgerFile> {
        let path = validate_xlsx_path(path)?;
        if !Path::new(&path).is_file() {
            return Err(AppError::new(ErrorCode::NotFound, "الملف غير موجود").with_field("path"));
        }
        self.ledger_check_new(&path, customer_id)?;
        let book = Book::open(read_bytes(&path)?)?;
        let id = self.ledger_insert(&path, label, customer_id, "ledger_file.link")?;
        self.ledger_refresh(id, &book, false)?;
        self.ledger_file_get(id)
    }

    /// Path checks shared by link and create: not registered yet; the customer exists.
    fn ledger_check_new(&self, path: &str, customer_id: Option<i64>) -> AppResult<()> {
        let conn = self.conn();
        if let Some(l) = conn
            .query_row("SELECT label FROM ledger_files WHERE path = ?1", params![path], |r| r.get::<_, String>(0))
            .optional()?
        {
            return Err(
                AppError::new(ErrorCode::Duplicate, format!("هذا الملف مربوط أصلاً باسم «{l}»")).with_field("path")
            );
        }
        if let Some(c) = customer_id {
            customer_ref(&conn, c)?;
        }
        Ok(())
    }

    /// Add a file to the registry (the first one becomes the default).
    fn ledger_insert(&self, path: &str, label: Option<&str>, customer_id: Option<i64>, action: &str) -> AppResult<i64> {
        let label = label
            .map(str::trim)
            .filter(|l| !l.is_empty())
            .map(str::to_string)
            .or_else(|| Path::new(&path).file_stem().map(|s| s.to_string_lossy().to_string()))
            .unwrap_or_else(|| "دفتر Excel".into());
        let now = self.now_iso();
        let conn = self.conn();
        {
            let has_default: bool =
                conn.query_row("SELECT EXISTS(SELECT 1 FROM ledger_files WHERE is_default = 1)", [], |r| r.get(0))?;
            conn.execute(
                "INSERT INTO ledger_files (path, label, customer_id, is_default, created_at) VALUES (?1, ?2, ?3, ?4, ?5)",
                params![path, label, customer_id, !has_default, now],
            )
            .map_err(|e| {
                if is_unique_violation(&e) {
                    AppError::new(ErrorCode::Duplicate, "هذا الملف مربوط أصلاً").with_field("path")
                } else {
                    e.into()
                }
            })?;
        }
        let id = conn.last_insert_rowid();
        crate::audit::log(&conn, &now, action, "ledger_file", Some(id), serde_json::json!({ "path": path }))?;
        Ok(id)
    }

    /// A new ledger in the v2 layout (PLAN §5). With `carry_from_file_id`, its first row is a
    /// carried balance equal to what remains in that file.
    pub fn ledger_file_create(
        &self,
        path: &str,
        label: Option<&str>,
        customer_id: Option<i64>,
        commission_bps: i64,
        carry_from_file_id: Option<i64>,
    ) -> AppResult<LedgerFile> {
        if !(0..=10_000).contains(&commission_bps) {
            return Err(AppError::validation("commissionBps", "النسبة بين 0% و100%"));
        }
        let path = validate_xlsx_path(path)?;
        if Path::new(&path).exists() {
            return Err(path_taken());
        }
        self.ledger_check_new(&path, customer_id)?;
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let carry = match carry_from_file_id {
            Some(id) => {
                let from = file_rec(&self.conn(), id)?;
                let prev = Book::open(read_bytes(&from.path)?)?;
                let (_, total) = book_view(&prev, &HashMap::new());
                Some((from.label, total))
            }
            None => None,
        };
        let title = label.map(str::trim).filter(|l| !l.is_empty()).unwrap_or("دفتر Excel");
        let bytes = ledger_v2::workbook(&ledger_v2::default_sheets(), commission_bps, title)?;
        let mut book = Book::open(bytes)?;
        let mut expect: Option<(String, u32)> = None;
        if let Some((from, total)) = &carry {
            let si = book
                .sheets
                .iter()
                .position(|s| s.value_currency == total.currency && !s.is_exchange())
                .or_else(|| book.sheets.iter().position(|s| s.value_currency == total.currency))
                .ok_or_else(|| export_failed("no sheet for the carried balance"))?;
            let row = *book.sheets[si].templates.first().ok_or_else(|| full(&book.sheets[si].name))?;
            let cells = vec![
                (Role::Seq, W::Num(1.0)),
                (Role::Date, W::Date(self.clock.today())),
                (Role::Name, W::Str(format!("رصيد مُرحّل من «{from}»"))),
                (Role::Value, W::Num(num(total.remaining_minor, &total.currency))),
                (Role::Kind, W::Str(LedgerKind::Carried.label_ar().into())),
                (Role::Status, W::Blank),
                (Role::Description, W::Str(LedgerKind::Carried.label_ar().into())),
            ];
            let Book { styles, sheets, date1904, .. } = &mut book;
            let mut fitter = Fitter::new(styles);
            for (role, v) in &cells {
                sheets[si].write(&mut fitter, *date1904, row, *role, v);
            }
            expect = Some((sheets[si].name.clone(), row));
        }
        let remaining = carry.as_ref().map(|(_, t)| t.remaining_minor);
        let saved = self.ledger_save(&path, book, |b| {
            if b.layout != LedgerLayout::V2 {
                return Err("not v2".into());
            }
            if let Some((sheet, row)) = &expect {
                let s = b.sheets.iter().find(|s| &s.name == sheet).ok_or("sheet missing")?;
                let d = s.used_row(*row).ok_or("carried row missing")?;
                let got = d.value.map(|v| to_minor(v, &s.value_currency));
                if d.kind != LedgerKind::Carried || got != remaining {
                    return Err(format!("carried row: {:?} {got:?}", d.kind));
                }
            }
            Ok(())
        })?;
        let id = self.ledger_insert(&path, label, customer_id, "ledger_file.create")?;
        self.ledger_refresh(id, &saved, true)?;
        self.ledger_file_get(id)
    }

    /// «ترقية الملف»: a new v2 file at `path` holding every row of the legacy file, in the same
    /// order and with the same numbers. It takes the old file's place in the registry (same id,
    /// label, customer, default); the old file stays on disk as it is.
    pub fn ledger_file_convert(&self, file_id: i64, path: &str) -> AppResult<LedgerFile> {
        let path = validate_xlsx_path(path)?;
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let old = file_rec(&self.conn(), file_id)?;
        if Path::new(&path).exists() {
            return Err(path_taken());
        }
        let taken: bool =
            self.conn()
                .query_row("SELECT EXISTS(SELECT 1 FROM ledger_files WHERE path = ?1)", params![path], |r| r.get(0))?;
        if taken {
            return Err(AppError::new(ErrorCode::Duplicate, "هذا المسار مربوط أصلاً بملف آخر").with_field("path"));
        }
        let src = Book::open(read_bytes(&old.path)?)?;
        if src.layout == LedgerLayout::V2 {
            return Err(AppError::validation("fileId", "هذا الملف بالشكل الجديد أصلاً"));
        }
        let rate = src.rate_bps().unwrap_or(0);
        let bytes = ledger_v2::workbook(&specs_of(&src)?, rate, &old.label)?;
        let mut book = Book::open(bytes)?;
        {
            let Book { styles, sheets, date1904, .. } = &mut book;
            let mut fitter = Fitter::new(styles);
            for from in &src.sheets {
                let to =
                    sheets.iter_mut().find(|s| s.name == from.name).ok_or_else(|| export_failed("sheet missing"))?;
                if from.rows.len() > to.templates.len() {
                    return Err(full(&to.name));
                }
                let rows: Vec<u32> = to.templates.clone();
                for (d, row) in from.rows.iter().zip(rows) {
                    for (role, v) in copy_cells(from, &src.sst, d) {
                        to.write(&mut fitter, *date1904, row, role, &v);
                    }
                }
            }
        }
        let (before, before_total) = book_view(&src, &HashMap::new());
        let order: Vec<(String, Vec<SeqAndId>)> = src
            .sheets
            .iter()
            .map(|s| (s.name.clone(), s.rows.iter().map(|d| (d.seq, d.txn_id.clone())).collect()))
            .collect();
        let saved = self.ledger_save(&path, book, |b| {
            if b.layout != LedgerLayout::V2 {
                return Err("not v2".into());
            }
            for (name, rows) in &order {
                let s = b.sheets.iter().find(|s| &s.name == name).ok_or("sheet missing")?;
                let got: Vec<SeqAndId> = s.rows.iter().map(|d| (d.seq, d.txn_id.clone())).collect();
                if &got != rows {
                    return Err(format!("{name}: rows differ"));
                }
            }
            let (after, after_total) = book_view(b, &HashMap::new());
            for (x, y) in before.iter().zip(&after) {
                if x.stats != y.stats {
                    return Err(format!("{}: numbers differ", x.name));
                }
            }
            if before_total != after_total {
                return Err("totals differ".into());
            }
            Ok(())
        })?;
        {
            let conn = self.conn();
            conn.execute("UPDATE ledger_files SET path = ?1 WHERE id = ?2", params![path, file_id]).map_err(|e| {
                if is_unique_violation(&e) {
                    AppError::new(ErrorCode::Duplicate, "هذا المسار مربوط أصلاً بملف آخر").with_field("path")
                } else {
                    e.into()
                }
            })?;
            crate::audit::log(
                &conn,
                &self.now_iso(),
                "ledger_file.convert",
                "ledger_file",
                Some(file_id),
                serde_json::json!({ "from": old.path, "to": path }),
            )?;
        }
        self.ledger_refresh(file_id, &saved, true)?;
        self.ledger_file_get(file_id)
    }

    pub fn ledger_file_update(&self, file_id: i64, patch: &LedgerFilePatch) -> AppResult<LedgerFile> {
        {
            let conn = self.conn();
            file_rec(&conn, file_id)?;
            let tx = conn.unchecked_transaction()?;
            if let Some(label) = &patch.label {
                let label = label.trim();
                if label.is_empty() {
                    return Err(AppError::validation("label", "اكتب اسماً للملف"));
                }
                tx.execute("UPDATE ledger_files SET label = ?1 WHERE id = ?2", params![label, file_id])?;
            }
            if let Some(customer) = patch.customer_id {
                if let Some(c) = customer {
                    customer_ref(&tx, c)?;
                }
                tx.execute("UPDATE ledger_files SET customer_id = ?1 WHERE id = ?2", params![customer, file_id])?;
            }
            match patch.is_default {
                Some(true) => {
                    tx.execute("UPDATE ledger_files SET is_default = (id = ?1)", params![file_id])?;
                }
                Some(false) => {
                    tx.execute("UPDATE ledger_files SET is_default = 0 WHERE id = ?1", params![file_id])?;
                }
                None => {}
            }
            tx.commit()?;
        }
        self.ledger_file_get(file_id)
    }

    pub fn ledger_file_remove(&self, file_id: i64) -> AppResult<()> {
        let conn = self.conn();
        let f = file_rec(&conn, file_id)?;
        conn.execute("DELETE FROM ledger_files WHERE id = ?1", params![file_id])?;
        crate::audit::log(
            &conn,
            &self.now_iso(),
            "ledger_file.remove",
            "ledger_file",
            Some(file_id),
            serde_json::json!({ "path": f.path }),
        )?;
        Ok(())
    }

    /// Write the commission rate into M1 of every sheet (formula cells are left alone).
    pub fn ledger_file_set_rate(&self, file_id: i64, commission_bps: i64) -> AppResult<LedgerFile> {
        if !(0..=10_000).contains(&commission_bps) {
            return Err(AppError::validation("commissionBps", "النسبة بين 0% و100%"));
        }
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let path = self.ledger_path(file_id)?;
        let mut book = Book::open(read_bytes(&path)?)?;
        let rate = commission_bps as f64 / 10_000.0;
        let mut wrote = 0;
        for s in book.sheets.iter_mut() {
            let (col, r) = RATE_CELL;
            let cell = s.row(r).and_then(|row| row.cell(col));
            if cell.is_some_and(|c| c.f.is_some()) || s.row(r).is_none() {
                continue;
            }
            let st = cell.and_then(|c| c.s);
            s.set(r, col, cell_num(col, r, st, rate));
            wrote += 1;
        }
        if wrote == 0 {
            return Err(AppError::new(
                ErrorCode::ExcelLayout,
                "خلية نسبة العمولة (M1) معادلة في كل الأوراق؛ عدّلها في Excel",
            ));
        }
        let saved = self.ledger_save(&path, book, |b| {
            let got = b.rate_bps();
            if got == Some(commission_bps) {
                Ok(())
            } else {
                Err(format!("M1 = {got:?}"))
            }
        })?;
        self.ledger_refresh(file_id, &saved, true)?;
        self.ledger_file_get(file_id)
    }

    // ----- reading -----

    /// Rows and numbers of every sheet, computed from the file's literal values.
    pub fn ledger_view(&self, file_id: i64) -> AppResult<LedgerFileView> {
        let path = self.ledger_path(file_id)?;
        let book = Book::open(read_bytes(&path)?)?;
        self.ledger_refresh(file_id, &book, false)?;
        let ids = self.txn_ids_by_paypal(&book)?;
        let (sheets, total) = book_view(&book, &ids);
        Ok(LedgerFileView { file: self.ledger_file_get(file_id)?, sheets, total })
    }

    // ----- sending -----

    fn plan_send(&self, book: &Book, txn_ids: &[i64], file_customer: Option<i64>) -> AppResult<SendPlan> {
        let mut in_file: HashMap<String, (String, Option<i64>)> = HashMap::new();
        for (id, sheet, seq) in book.paypal_ids() {
            in_file.entry(id).or_insert((sheet, seq));
        }
        let mut free: Vec<std::collections::VecDeque<u32>> =
            book.sheets.iter().map(|s| s.free_rows().into_iter().collect()).collect();
        let mut next_seq: Vec<i64> = book.sheets.iter().map(|s| s.max_seq + 1).collect();
        let mut plan =
            SendPlan { add: vec![], duplicates: vec![], not_allowed: vec![], full: vec![], free_after: vec![] };
        let mut seen: HashSet<i64> = HashSet::new();
        let conn = self.conn();
        for &id in txn_ids {
            if !seen.insert(id) {
                continue;
            }
            let Ok(t) = get_dto(&conn, id) else {
                plan.not_allowed
                    .push(LedgerNotAllowed { txn_id: id, reason_ar: "المعاملة غير موجودة".into() });
                continue;
            };
            if let Some((sheet, seq)) = in_file.get(&t.paypal_txn_id) {
                plan.duplicates.push(LedgerDuplicate { txn_id: id, sheet: sheet.clone(), seq: *seq });
                continue;
            }
            let Some(si) = book.sheets.iter().position(|s| s.currency == t.currency) else {
                plan.not_allowed.push(LedgerNotAllowed {
                    txn_id: id,
                    reason_ar: format!("لا توجد في الملف ورقة لعملة {}", t.currency),
                });
                continue;
            };
            let s = &book.sheets[si];
            let Some(row) = free[si].pop_front() else {
                if !plan.full.contains(&s.name) {
                    plan.full.push(s.name.clone());
                }
                plan.not_allowed.push(LedgerNotAllowed { txn_id: id, reason_ar: full_reason(&s.name) });
                continue;
            };
            let seq = next_seq[si];
            next_seq[si] += 1;
            in_file.insert(t.paypal_txn_id.clone(), (s.name.clone(), Some(seq)));
            let mut warnings = vec![];
            if t.kind == TxnType::Payment && t.fee_minor.is_none() {
                warnings.push("سحب إلى بنك/بطاقة — بلا صافٍ (تنزل بالمبلغ الأصلي)".to_string());
            }
            if t.needs_review {
                warnings.push("تحتاج مراجعة".to_string());
            }
            if t.hold_status.is_some() {
                warnings.push("محجوزة لدى PayPal — تنزل «قيد الانتظار»".to_string());
            }
            let gross = t.gross_minor.abs();
            let net = t.net_minor.map(i64::abs);
            let (full_minor, value_minor) = if s.is_exchange() {
                warnings.push("أدخل القيمة بالدولار من «تعديل» بعد الإرسال".to_string());
                (net.unwrap_or(gross), None)
            } else {
                (gross, Some(net.unwrap_or(gross)))
            };
            let mailbox_email: Option<String> = match &t.mailbox {
                Some(m) => conn
                    .query_row("SELECT email FROM mailboxes WHERE id = ?1", params![m.id], |r| r.get(0))
                    .optional()?,
                None => None,
            };
            let name = t
                .payer_name
                .clone()
                .filter(|n| !n.trim().is_empty())
                .or_else(|| t.payer_email.clone().filter(|e| !e.trim().is_empty()));
            let rate = row_rate(book.layout, s, file_customer, &t, value_minor, &mut warnings);
            plan.add.push(Planned {
                date: self.local_date(&t.occurred_at),
                txn: t,
                sheet: si,
                row,
                seq,
                name,
                full_minor,
                value_minor,
                warnings,
                mailbox_email,
                rate,
            });
        }
        plan.free_after = book
            .sheets
            .iter()
            .enumerate()
            .map(|(i, s)| LedgerFree { sheet: s.name.clone(), free: free[i].len() as i64 })
            .collect();
        Ok(plan)
    }

    /// What `ledger_send` would do, in the order given (the selection order).
    pub fn ledger_send_preview(&self, file_id: i64, txn_ids: &[i64]) -> AppResult<LedgerSendPreview> {
        let path = self.ledger_path(file_id)?;
        let book = Book::open(read_bytes(&path)?)?;
        let customer = file_rec(&self.conn(), file_id)?.customer_id;
        let plan = self.plan_send(&book, txn_ids, customer)?;
        let to_add = plan
            .add
            .iter()
            .map(|p| LedgerToAdd {
                txn_id: p.txn.id,
                sheet: book.sheets[p.sheet].name.clone(),
                seq: p.seq,
                date: p.date.format("%Y-%m-%d").to_string(),
                name: p.name.clone(),
                full_minor: p.full_minor,
                value_minor: p.value_minor,
                currency: p.txn.currency.clone(),
                warnings: p.warnings.clone(),
            })
            .collect();
        Ok(LedgerSendPreview {
            file: self.ledger_file_get(file_id)?,
            to_add,
            duplicates: plan.duplicates,
            not_allowed: plan.not_allowed,
            free_after: plan.free_after,
        })
    }

    /// Write the transactions into the next template rows, exactly in the order given. Rows
    /// already in the file (PayPal id in any sheet) are skipped; a full sheet writes nothing.
    pub fn ledger_send(&self, file_id: i64, txn_ids: &[i64]) -> AppResult<LedgerSent> {
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let path = self.ledger_path(file_id)?;
        let mut book = Book::open(read_bytes(&path)?)?;
        let customer = file_rec(&self.conn(), file_id)?.customer_id;
        let plan = self.plan_send(&book, txn_ids, customer)?;
        if let Some(sheet) = plan.full.first() {
            return Err(full(sheet));
        }
        if plan.add.is_empty() {
            // Nothing left after the duplicates and the refused ones: nothing is written.
            let reason = match plan.not_allowed.first() {
                Some(n) => n.reason_ar.clone(),
                None if !plan.duplicates.is_empty() => "كل المعاملات المحددة موجودة أصلاً في هذا الملف".into(),
                None => "لا شيء للإرسال".into(),
            };
            return Err(AppError::validation("txnIds", reason));
        }
        let layout_kind = book.layout;
        let Book { styles, sheets, date1904, .. } = &mut book;
        let date1904 = *date1904;
        let mut fitter = Fitter::new(styles);
        let mut written: Vec<String> = vec![];
        for p in &plan.add {
            let s = &mut sheets[p.sheet];
            let t = &p.txn;
            let (kind, status) = match t.kind {
                TxnType::Payment if t.hold_status.is_some() => (LedgerKind::Transfer, LedgerStatus::Pending),
                TxnType::Payment => (LedgerKind::Transfer, LedgerStatus::Completed),
                TxnType::Refund | TxnType::Reversal => (LedgerKind::Transfer, LedgerStatus::Refunded),
            };
            let matched = if t.matched { LedgerMatch::Matched } else { LedgerMatch::Unreviewed };
            let mut notes = t.note.clone().filter(|n| !n.trim().is_empty());
            if s.is_exchange() {
                let orig = format!("الأصلي: {}", format_amount(t.gross_minor.abs(), &t.currency));
                notes = Some(match notes {
                    Some(n) => format!("{orig} — {n}"),
                    None => orig,
                });
            }
            let description = t.payer_note.clone().filter(|n| !n.trim().is_empty()).unwrap_or_else(|| {
                match t.kind {
                    TxnType::Payment => "حوالة واردة",
                    TxnType::Refund => "استرداد",
                    TxnType::Reversal => "عكس/نزاع",
                }
                .to_string()
            });
            let key = match &p.mailbox_email {
                Some(m) => format!("{m}|{}", t.paypal_txn_id),
                None => t.paypal_txn_id.clone(),
            };
            let mut cells: Vec<(Role, W)> = vec![
                (Role::Seq, W::Num(p.seq as f64)),
                (Role::Date, W::Date(p.date)),
                (Role::Full, W::Num(num(p.full_minor, &s.currency))),
                (Role::Match, W::Str(matched.label_ar().into())),
                (Role::Description, W::Str(description)),
                (Role::TxnId, W::Str(t.paypal_txn_id.clone())),
                (Role::Key, W::Str(key)),
                (Role::PaypalCurrency, W::Str(t.currency.clone())),
            ];
            cells.extend(kind_status_cells(layout_kind, kind, Some(status)));
            if let Some(n) = &p.name {
                cells.push((Role::Name, W::Str(n.clone())));
            }
            if let Some(v) = p.value_minor {
                cells.push((Role::Value, W::Num(num(v, &s.value_currency))));
            }
            if let Some(n) = notes {
                cells.push((Role::Notes, W::Str(n)));
            }
            if let Some(e) = t.payer_email.clone().filter(|e| !e.trim().is_empty()) {
                cells.push((Role::PayerEmail, W::Str(e)));
            }
            if let Some(m) = &p.mailbox_email {
                cells.push((Role::RecipientEmail, W::Str(m.clone())));
            }
            if let Some(r) = p.rate {
                cells.push((Role::Rate, W::Num(r)));
            }
            for (role, v) in &cells {
                s.write(&mut fitter, date1904, p.row, *role, v);
            }
            if !written.contains(&s.name) {
                written.push(s.name.clone());
            }
        }
        drop(fitter);
        let expect: Vec<(String, u32, String)> =
            plan.add.iter().map(|p| (book.sheets[p.sheet].name.clone(), p.row, p.txn.paypal_txn_id.clone())).collect();
        let saved = self.ledger_save(&path, book, |b| {
            for (sheet, row, id) in &expect {
                let s = b.sheets.iter().find(|s| &s.name == sheet).ok_or("sheet missing")?;
                if s.used_row(*row).and_then(|d| d.txn_id.as_deref()) != Some(id.as_str()) {
                    return Err(format!("{id} not found in {sheet} row {row}"));
                }
            }
            Ok(())
        })?;
        self.ledger_refresh(file_id, &saved, true)?;
        {
            let conn = self.conn();
            crate::audit::log(
                &conn,
                &self.now_iso(),
                "ledger_file.send",
                "ledger_file",
                Some(file_id),
                serde_json::json!({ "path": path, "txnIds": plan.add.iter().map(|p| p.txn.id).collect::<Vec<_>>(),
                                    "duplicates": plan.duplicates.len() }),
            )?;
        }
        Ok(LedgerSent {
            path,
            added: plan.add.len() as i64,
            skipped_duplicates: plan.duplicates.len() as i64,
            sheets: written,
        })
    }

    // ----- manual rows, edits, deletion -----

    /// Cells of a manual row or an edit (`""` clears in an edit).
    fn input_cells(
        &self,
        s: &LSheet,
        layout_kind: LedgerLayout,
        input: &LedgerRowInput,
        current: Option<&RowData>,
    ) -> AppResult<Vec<(Role, W)>> {
        let mut out: Vec<(Role, W)> = vec![];
        let text = |v: &Option<String>| v.as_ref().map(|t| t.trim().to_string());
        if let Some(c) = text(&input.commission_text).filter(|c| !c.is_empty()) {
            if layout_kind == LedgerLayout::Legacy || !s.cols.contains_key(&Role::Rate) {
                return Err(AppError::validation(
                    "commissionText",
                    "العمولة في هذا الملف معادلة من نسبة الملف (M1)؛ غيّر النسبة بدلاً من ذلك",
                ));
            }
            // "2.5" / "2.5%" → 250 bps (a percent with two decimals is a basis-point count).
            let bps = parse_amount(c.trim_end_matches('%'), "USD")
                .filter(|b| (0..=10_000).contains(b))
                .ok_or_else(|| AppError::validation("commissionText", "نسبة غير صالحة"))?;
            out.push((Role::Rate, W::Num(bps as f64 / 10_000.0)));
        }
        if let Some(d) = text(&input.date) {
            if d.is_empty() {
                out.push((Role::Date, W::Blank));
            } else {
                let date = parse_text_date(&d).ok_or_else(|| AppError::validation("date", "التاريخ غير صالح"))?;
                out.push((Role::Date, W::Date(date)));
            }
        }
        for (field, role, cur) in [("fullText", Role::Full, &s.currency), ("valueText", Role::Value, &s.value_currency)]
        {
            let v = if role == Role::Full { text(&input.full_text) } else { text(&input.value_text) };
            if let Some(v) = v {
                if v.is_empty() {
                    out.push((role, W::Blank));
                } else {
                    let minor = parse_amount(&v, cur).ok_or_else(|| AppError::invalid_amount(field))?;
                    out.push((role, W::Num(num(minor, cur))));
                }
            }
        }
        for (v, role) in [
            (&input.name, Role::Name),
            (&input.notes, Role::Notes),
            (&input.description, Role::Description),
            (&input.method, Role::Method),
            (&input.network, Role::Network),
            (&input.payout_ref, Role::PayoutRef),
            (&input.wallet, Role::Wallet),
        ] {
            if let Some(t) = text(v) {
                out.push((role, if t.is_empty() { W::Blank } else { W::Str(t) }));
            }
        }
        if let Some(m) = input.matched {
            out.push((Role::Match, W::Str(m.label_ar().into())));
        }
        if input.kind.is_some() || input.status.is_some() || current.is_none() {
            let kind = input.kind.or(current.map(|c| c.kind)).unwrap_or(LedgerKind::Transfer);
            let status = input.status.or(current.and_then(|c| c.status));
            out.extend(kind_status_cells(layout_kind, kind, status));
        }
        Ok(out)
    }

    /// Add a row by hand (payout, sent transaction, carried balance, manual transfer) after the
    /// last used row.
    pub fn ledger_row_add(&self, file_id: i64, sheet: &str, input: &LedgerRowInput) -> AppResult<LedgerRowRef> {
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let path = self.ledger_path(file_id)?;
        let mut book = Book::open(read_bytes(&path)?)?;
        let si = book.sheet_index(sheet)?;
        let layout_kind = book.layout;
        let mut cells = self.input_cells(&book.sheets[si], layout_kind, input, None)?;
        let kind = input.kind.unwrap_or(LedgerKind::Transfer);
        let has = |cells: &[(Role, W)], role: Role| cells.iter().any(|(r, v)| *r == role && !matches!(v, W::Blank));
        if !has(&cells, Role::Name) && kind == LedgerKind::Payout {
            cells.push((Role::Name, W::Str("payment".into())));
        }
        if !has(&cells, Role::Name) && !has(&cells, Role::Value) {
            return Err(AppError::validation("valueText", "أدخل القيمة أو الاسم"));
        }
        if !has(&cells, Role::Date) {
            cells.push((Role::Date, W::Date(self.clock.today())));
        }
        // An empty status clears the template's default («مكتملة») for a payout and the like.
        cells.retain(|(role, v)| *role == Role::Status || !matches!(v, W::Blank));
        let s = &book.sheets[si];
        let row = *s.free_rows().first().ok_or_else(|| full(&s.name))?;
        cells.push((Role::Seq, W::Num((s.max_seq + 1) as f64)));
        let Book { styles, sheets, date1904, .. } = &mut book;
        let mut fitter = Fitter::new(styles);
        for (role, v) in &cells {
            sheets[si].write(&mut fitter, *date1904, row, *role, v);
        }
        drop(fitter);
        let name = sheet.to_string();
        let saved = self.ledger_save(&path, book, |b| {
            let s = b.sheets.iter().find(|s| s.name == name).ok_or("sheet missing")?;
            s.used_row(row).map(|_| ()).ok_or_else(|| format!("row {row} not written"))
        })?;
        self.ledger_refresh(file_id, &saved, true)?;
        let s = &saved.sheets[saved.sheet_index(sheet)?];
        let d = s.used_row(row).ok_or_else(|| export_failed("row not written"))?;
        Ok(LedgerRowRef { sheet: s.name.clone(), row, fingerprint: d.fingerprint.clone() })
    }

    /// Change some cells of a row; the row must be as it was read (fingerprint).
    pub fn ledger_row_update(
        &self,
        file_id: i64,
        rf: &LedgerRowRef,
        patch: &LedgerRowInput,
    ) -> AppResult<LedgerRowRef> {
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let path = self.ledger_path(file_id)?;
        let mut book = Book::open(read_bytes(&path)?)?;
        let si = book.sheet_index(&rf.sheet)?;
        let layout_kind = book.layout;
        let current = book.sheets[si].check_ref(rf)?.clone();
        let cells = self.input_cells(&book.sheets[si], layout_kind, patch, Some(&current))?;
        // A row stays a row only with a name or a value (otherwise delete it).
        let after = |role: Role, now: bool| match cells.iter().rev().find(|(r, _)| *r == role) {
            Some((_, W::Blank)) => false,
            Some(_) => true,
            None => now,
        };
        if !after(Role::Name, current.name.is_some()) && !after(Role::Value, current.value.is_some()) {
            return Err(AppError::validation("valueText", "لا يمكن إفراغ الاسم والقيمة معاً؛ احذف الصف بدلاً من ذلك"));
        }
        let Book { styles, sheets, date1904, .. } = &mut book;
        let mut fitter = Fitter::new(styles);
        for (role, v) in &cells {
            sheets[si].write(&mut fitter, *date1904, rf.row, *role, v);
        }
        drop(fitter);
        if book.sheets[si].edits.is_empty() {
            return Ok(rf.clone());
        }
        let row = rf.row;
        let name = rf.sheet.clone();
        let saved = self.ledger_save(&path, book, |b| {
            let s = b.sheets.iter().find(|s| s.name == name).ok_or("sheet missing")?;
            s.used_row(row).map(|_| ()).ok_or_else(|| format!("row {row} lost"))
        })?;
        self.ledger_refresh(file_id, &saved, true)?;
        let s = &saved.sheets[saved.sheet_index(&rf.sheet)?];
        let d = s.used_row(row).ok_or_else(|| export_failed("row lost"))?;
        Ok(LedgerRowRef { sheet: s.name.clone(), row, fingerprint: d.fingerprint.clone() })
    }

    /// Delete rows: the literal values of the following rows move up (with their styles), the
    /// last used rows become template rows again, then "#" is renumbered 1..N. Formula cells
    /// are never touched. All references are checked before anything is written.
    pub fn ledger_rows_delete(&self, file_id: i64, rows: &[LedgerRowRef]) -> AppResult<LedgerDeleted> {
        if rows.is_empty() {
            return Err(AppError::validation("rows", "حدّد صفاً واحداً على الأقل"));
        }
        let _w = self.excel_write.lock().unwrap_or_else(|e| e.into_inner());
        let path = self.ledger_path(file_id)?;
        let mut book = Book::open(read_bytes(&path)?)?;
        let mut by_sheet: BTreeMap<usize, BTreeSet<u32>> = BTreeMap::new();
        for rf in rows {
            let si = book.sheet_index(&rf.sheet).map_err(|_| changed())?;
            book.sheets[si].check_ref(rf)?;
            by_sheet.entry(si).or_default().insert(rf.row);
        }
        let mut deleted = 0;
        let mut expect: Vec<(String, usize)> = vec![];
        for (si, dels) in &by_sheet {
            let s = &mut book.sheets[*si];
            shift_up(s, dels, &book.sst);
            deleted += dels.len() as i64;
            expect.push((s.name.clone(), s.rows.len() - dels.len()));
        }
        let saved = self.ledger_save(&path, book, |b| {
            for (name, n) in &expect {
                let s = b.sheets.iter().find(|s| &s.name == name).ok_or("sheet missing")?;
                if s.rows.len() != *n {
                    return Err(format!("{name}: {} rows, expected {n}", s.rows.len()));
                }
                let seqs: Vec<Option<i64>> = s.rows.iter().map(|d| d.seq).collect();
                let want: Vec<Option<i64>> = (1..=*n as i64).map(Some).collect();
                if s.cols.contains_key(&Role::Seq) && seqs != want {
                    return Err(format!("{name}: numbering not contiguous"));
                }
            }
            Ok(())
        })?;
        self.ledger_refresh(file_id, &saved, true)?;
        {
            let conn = self.conn();
            crate::audit::log(
                &conn,
                &self.now_iso(),
                "ledger_file.delete_rows",
                "ledger_file",
                Some(file_id),
                serde_json::json!({ "path": path, "rows": rows }),
            )?;
        }
        Ok(LedgerDeleted { deleted })
    }
}

/// The edits of a deletion (PLAN Q8): rows from the first deleted one to the last used one take
/// the literal cells of the next surviving row; the freed rows at the end take the template
/// row after the last used one (or are cleared when the sheet is full). Then every used row of
/// the sheet is renumbered 1..N in the "#" column.
fn shift_up(s: &mut LSheet, dels: &BTreeSet<u32>, sst: &[String]) {
    let first = *dels.iter().next().expect("at least one row");
    let last = s.last_used;
    let xml = s.doc.xml.clone();
    let template = Some(last + 1).filter(|r| s.template_set.contains(r) && !s.is_used(*r));
    let mut sources: Vec<Option<u32>> = (first..=last).filter(|r| !dels.contains(r)).map(Some).collect();
    while sources.len() < (last - first + 1) as usize {
        sources.push(template);
    }
    let mut final_source: HashMap<u32, Option<u32>> = HashMap::new();
    for (i, d) in (first..=last).enumerate() {
        let src = sources[i];
        final_source.insert(d, src);
        let dest = s.row(d);
        let src_row = src.and_then(|r| s.row(r));
        let mut cols: BTreeSet<u32> = BTreeSet::new();
        cols.extend(dest.map(|r| r.cells.iter().map(|c| c.col).collect::<Vec<_>>()).unwrap_or_default());
        cols.extend(src_row.map(|r| r.cells.iter().map(|c| c.col).collect::<Vec<_>>()).unwrap_or_default());
        let mut changes: Vec<(u32, String)> = vec![];
        for col in cols {
            let dcell = dest.and_then(|r| r.cell(col));
            if dcell.is_some_and(|c| c.f.is_some()) {
                continue;
            }
            let new = match src_row.and_then(|r| r.cell(col)) {
                Some(c) if c.f.is_none() => moved_cell(&xml, c, col, d),
                _ => match dcell {
                    Some(dc) => cell_empty(col, d, dc.s),
                    None => continue,
                },
            };
            if dcell.is_some_and(|dc| xml[dc.start..dc.end] == new) {
                continue;
            }
            changes.push((col, new));
        }
        for (col, x) in changes {
            s.set(d, col, x);
        }
    }
    // Renumber "#" over the final content.
    let Some(&seq_col) = s.cols.get(&Role::Seq) else { return };
    let rows: Vec<u32> = s.data_rows().map(|r| r.r).collect();
    let mut n = 0i64;
    for r in rows {
        let src = final_source.get(&r).copied().unwrap_or(Some(r));
        let Some(src) = src else { continue };
        if !s.is_used(src) {
            continue;
        }
        n += 1;
        let dest_cell = s.row(r).and_then(|row| row.cell(seq_col));
        if dest_cell.is_some_and(|c| c.f.is_some()) {
            continue;
        }
        let src_cell = s.row(src).and_then(|row| row.cell(seq_col));
        let current = src_cell.filter(|c| c.f.is_none()).and_then(|c| number_of(&c.value(sst)));
        if current == Some(n as f64) && src == r {
            continue;
        }
        if current == Some(n as f64) && s.edits.get(&r).is_some_and(|e| e.contains_key(&seq_col)) {
            continue;
        }
        let style = src_cell.and_then(|c| c.s).or_else(|| dest_cell.and_then(|c| c.s));
        s.set(r, seq_col, cell_num(seq_col, r, style, n as f64));
    }
}
