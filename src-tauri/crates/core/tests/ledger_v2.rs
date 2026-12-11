//! docs/PLAN-excel-ledger.md session 2: the ledger layout PpFeez creates (`v2`, §5), the upgrade
//! of the owner's workbook (`ledger_file_convert`), a new file with a carried balance, and the
//! per-row commission rate. Legacy data comes from `tests/fixtures/excel/ledger_legacy.xlsx`;
//! results are read back with `calamine`.

mod common;

use calamine::{open_workbook, Data, Reader, Xlsx};
use common::{code, harness, Harness};
use ppfeez_core::error::ErrorCode;
use ppfeez_core::excel::ledger::{LedgerFile, LedgerFileView, LedgerKind, LedgerRowInput, LedgerSheet, LedgerStatus};
use ppfeez_core::excel::xlsx::{check_well_formed, SheetDoc};
use ppfeez_core::transactions::{CommissionInput, ManualTxnInput, Transaction};
use std::collections::BTreeMap;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};
use std::time::Instant;

const USD: &str = "PayPal Transfers";
const ILS: &str = "حوالات شيكل ₪";
const EUR: &str = "حوالات يورو €";

// v2 columns (1-based) of the dollar sheet.
const C_SEQ: u32 = 1;
const C_DATE: u32 = 2;
const C_NAME: u32 = 3;
const C_FULL: u32 = 4;
const C_VALUE: u32 = 5;
const C_RATE: u32 = 6;
const C_KIND: u32 = 10;
const C_STATUS: u32 = 11;
const C_MATCH: u32 = 12;
const C_TXN: u32 = 15;

// ===== helpers =====

fn fixture_bytes() -> Vec<u8> {
    let p: PathBuf = [env!("CARGO_MANIFEST_DIR"), "tests", "fixtures", "excel", "ledger_legacy.xlsx"].iter().collect();
    std::fs::read(p).unwrap()
}

fn parts_of(bytes: &[u8]) -> BTreeMap<String, Vec<u8>> {
    let mut z = zip::ZipArchive::new(std::io::Cursor::new(bytes.to_vec())).unwrap();
    let mut out = BTreeMap::new();
    for i in 0..z.len() {
        let mut f = z.by_index(i).unwrap();
        let mut b = vec![];
        f.read_to_end(&mut b).unwrap();
        out.insert(f.name().unwrap().to_string(), b);
    }
    out
}

fn part(path: &Path, name: &str) -> String {
    String::from_utf8(parts_of(&std::fs::read(path).unwrap()).remove(name).unwrap()).unwrap()
}

fn patched(edit: impl Fn(&str, String) -> String) -> Vec<u8> {
    let mut w = zip::ZipWriter::new(std::io::Cursor::new(Vec::new()));
    let opts = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
    for (name, bytes) in parts_of(&fixture_bytes()) {
        let text = String::from_utf8(bytes).unwrap();
        w.start_file(name.clone(), opts).unwrap();
        w.write_all(edit(&name, text).as_bytes()).unwrap();
    }
    w.finish().unwrap().into_inner()
}

fn linked_legacy(h: &Harness, bytes: Vec<u8>) -> (PathBuf, LedgerFile) {
    let path = h.dir.path().join("December-Paypal12.xlsx");
    std::fs::write(&path, bytes).unwrap();
    let f = h.core.ledger_file_link(&path.display().to_string(), None, None).unwrap();
    (path, f)
}

fn created(h: &Harness, name: &str, customer: Option<i64>, bps: i64) -> (PathBuf, LedgerFile) {
    let path = h.dir.path().join(name);
    let f = h.core.ledger_file_create(&path.display().to_string(), None, customer, bps, None).unwrap();
    (path, f)
}

fn txn(h: &Harness, paypal: &str, day: u32, currency: &str, gross: &str, fee: Option<&str>) -> Transaction {
    h.core
        .txn_create_manual(ManualTxnInput {
            occurred_at: format!("2026-12-{day:02} 10:30"),
            payer_name: Some(format!("Payer {paypal}")),
            payer_email: Some(format!("{}@example.com", paypal.to_lowercase())),
            payer_note: None,
            currency: currency.into(),
            gross_text: gross.into(),
            fee_text: fee.map(str::to_string),
            paypal_txn_id: Some(paypal.into()),
            note: None,
            raw_email_id: None,
        })
        .unwrap()
}

fn cell(path: &Path, sheet: &str, row: u32, col: u32) -> Data {
    let mut wb: Xlsx<_> = open_workbook(path).unwrap();
    let r = wb.worksheet_range(sheet).unwrap();
    r.get_value((row - 1, col - 1)).cloned().unwrap_or(Data::Empty)
}

fn f(d: &Data) -> Option<f64> {
    match d {
        Data::Float(x) => Some(*x),
        Data::Int(i) => Some(*i as f64),
        Data::DateTime(d) => Some(d.as_f64()),
        Data::String(s) => s.trim().parse().ok(),
        _ => None,
    }
}

fn s(d: &Data) -> String {
    match d {
        Data::String(s) => s.clone(),
        Data::Empty => String::new(),
        other => other.to_string(),
    }
}

fn view(h: &Harness, f: &LedgerFile) -> LedgerFileView {
    h.core.ledger_view(f.id).unwrap()
}

fn sheet<'a>(v: &'a LedgerFileView, name: &str) -> &'a LedgerSheet {
    v.sheets.iter().find(|s| s.name == name).unwrap()
}

/// Every sheet opens with calamine and every XML part is well formed.
fn sound(path: &Path) {
    let mut wb: Xlsx<_> = open_workbook(path).unwrap();
    for name in wb.sheet_names() {
        wb.worksheet_range(&name).unwrap();
        wb.worksheet_formula(&name).unwrap();
    }
    for (name, bytes) in parts_of(&std::fs::read(path).unwrap()) {
        if name.ends_with(".xml") || name.ends_with(".rels") {
            check_well_formed(std::str::from_utf8(&bytes).unwrap()).unwrap_or_else(|e| panic!("{name}: {e}"));
        }
    }
}

/// Raw XML of every formula cell of a worksheet part.
fn formulas(xml: &str) -> Vec<String> {
    let doc = SheetDoc::parse(xml.to_string()).unwrap();
    doc.rows
        .iter()
        .flat_map(|r| r.cells.iter().filter(|c| c.f.is_some()).map(|c| doc.xml[c.start..c.end].to_string()))
        .collect()
}

fn excel_serial(y: i32, m: u32, d: u32) -> f64 {
    (chrono::NaiveDate::from_ymd_opt(y, m, d).unwrap() - chrono::NaiveDate::from_ymd_opt(1899, 12, 30).unwrap())
        .num_days() as f64
}

// ===== a new file =====

#[test]
fn a_new_file_is_created_and_read() {
    let h = harness();
    let (path, file) = created(&h, "January.xlsx", None, 250);
    assert_eq!(file.label, "January");
    assert!(file.is_default);
    assert_eq!((file.layout.map(|l| l.as_str()), file.commission_bps, file.row_count), (Some("v2"), Some(250), 0));
    sound(&path);
    assert!(part(&path, "docProps/custom.xml").contains("PpFeezLedger"));
    let v = view(&h, &file);
    assert_eq!(v.sheets.iter().map(|s| s.name.as_str()).collect::<Vec<_>>(), vec![USD, ILS, EUR]);
    for (name, cur, val) in [(USD, "USD", "USD"), (ILS, "ILS", "USD"), (EUR, "EUR", "USD")] {
        let s = sheet(&v, name);
        assert_eq!((s.currency.as_str(), s.value_currency.as_str(), s.used, s.capacity), (cur, val, 0, 2000));
    }
    // Headers, the rate and the template rows (the defaults of the owner's file).
    assert_eq!(s(&cell(&path, USD, 3, C_KIND)), "نوع الحركة\nType");
    assert_eq!(s(&cell(&path, USD, 3, C_STATUS)), "حالة الحوالة\nStatus");
    assert_eq!(s(&cell(&path, USD, 3, C_RATE)), "نسبة العمولة\nRate");
    assert_eq!(s(&cell(&path, ILS, 3, C_FULL)), "المبلغ بالشيكل ₪\nAmount in ILS");
    assert_eq!(f(&cell(&path, USD, 1, 13)), Some(0.025));
    assert_eq!(s(&cell(&path, USD, 2003, C_KIND)), "حوالة");
    assert_eq!(s(&cell(&path, USD, 2003, C_STATUS)), "مكتملة");
    let sheet1 = part(&path, "xl/worksheets/sheet1.xml");
    let doc = SheetDoc::parse(sheet1.clone()).unwrap();
    assert!(doc.rows.iter().all(|r| r.r <= 2003), "no totals block below the table");
    for r in [4u32, 2003] {
        let row = doc.row(r).unwrap();
        assert_eq!(row.cells.iter().filter(|c| c.f.is_some()).count(), 3, "commission, net and balance in row {r}");
    }
    assert!(sheet1.contains(r#"rightToLeft="1""#));
    assert!(sheet1.contains(r#"state="frozen""#));
    assert!(sheet1.contains("<dataValidation") && sheet1.contains("حوالة,دفعة,معاملة إرسال,رصيد مُرحّل"));
    assert!(sheet1.contains("مكتملة,قيد الانتظار,فشل,مرجعة"));
    assert!(sheet1.contains("<conditionalFormatting"));
    assert!(sheet1.contains(r#"orientation="landscape""#));
    // The shekel sheet has the exchange-rate formula too; the dollar sheet sums all sheets.
    let ils = SheetDoc::parse(part(&path, "xl/worksheets/sheet2.xml")).unwrap();
    assert_eq!(ils.row(4).unwrap().cells.iter().filter(|c| c.f.is_some()).count(), 4);
    assert!(sheet1.contains("'حوالات شيكل ₪'!J1"));

    // An existing path is never overwritten; the rate is checked.
    let p = path.display().to_string();
    assert_eq!(code(h.core.ledger_file_create(&p, None, None, 300, None)), ErrorCode::Duplicate);
    let other = h.dir.path().join("x.xlsx").display().to_string();
    assert_eq!(code(h.core.ledger_file_create(&other, None, None, 20_000, None)), ErrorCode::Validation);
    // A v2 file is linked like any other and recognised as v2.
    h.core.ledger_file_remove(file.id).unwrap();
    let again = h.core.ledger_file_link(&p, Some("again"), None).unwrap();
    assert_eq!(again.layout.map(|l| l.as_str()), Some("v2"));
}

// ===== sending, editing, deleting on v2 =====

#[test]
fn send_edit_and_delete_on_v2() {
    let h = harness();
    let (path, file) = created(&h, "Mine.xlsx", None, 300);
    let t: Vec<Transaction> =
        (1..=5).map(|d| txn(&h, &format!("V2SEND{d:011}"), d, "USD", &format!("{}0", d * 2), Some("1"))).collect();
    let order: Vec<i64> = t.iter().rev().map(|x| x.id).collect();
    let p = h.core.ledger_send_preview(file.id, &order).unwrap();
    assert_eq!(p.to_add.iter().map(|a| a.seq).collect::<Vec<_>>(), vec![1, 2, 3, 4, 5]);
    assert_eq!(p.free_after.iter().find(|f| f.sheet == USD).unwrap().free, 1995);
    let r = h.core.ledger_send(file.id, &order).unwrap();
    assert_eq!(r.added, 5);
    sound(&path);
    let want: Vec<String> = t.iter().rev().map(|x| x.paypal_txn_id.clone()).collect();
    let got: Vec<String> = (4..=8).map(|row| s(&cell(&path, USD, row, C_TXN))).collect();
    assert_eq!(got, want, "selection order");
    assert_eq!(f(&cell(&path, USD, 4, C_SEQ)), Some(1.0));
    assert_eq!(f(&cell(&path, USD, 4, C_DATE)), Some(excel_serial(2026, 12, 5)));
    assert_eq!((f(&cell(&path, USD, 4, C_FULL)), f(&cell(&path, USD, 4, C_VALUE))), (Some(100.0), Some(99.0)));
    assert_eq!(s(&cell(&path, USD, 4, C_KIND)), "حوالة");
    assert_eq!(s(&cell(&path, USD, 4, C_STATUS)), "مكتملة");
    assert_eq!(s(&cell(&path, USD, 4, C_MATCH)), "غير مراجع");
    assert!(s(&cell(&path, USD, 4, C_RATE)).is_empty(), "no own rate in my file");
    let formulas_before = formulas(&part(&path, "xl/worksheets/sheet1.xml"));

    let v = view(&h, &file);
    let usd = sheet(&v, USD);
    assert_eq!(usd.used, 5);
    let first = &usd.rows[0];
    assert_eq!(
        (first.kind, first.status, first.commission_minor, first.net_minor),
        (LedgerKind::Transfer, Some(LedgerStatus::Completed), Some(297), Some(9603))
    );
    // 99 + 79 + 59 + 39 + 19 = 295, 3% commission.
    assert_eq!((usd.stats.gross_minor, usd.stats.commission_minor, usd.stats.remaining_minor), (29500, 885, 28615));

    // Edit: status and a payout row by hand (type and status in their own columns).
    let row = usd.rows[1].to_ref();
    h.core
        .ledger_row_update(file.id, &row, &LedgerRowInput { status: Some(LedgerStatus::Pending), ..Default::default() })
        .unwrap();
    assert_eq!(s(&cell(&path, USD, 5, C_STATUS)), "قيد الانتظار");
    assert_eq!(s(&cell(&path, USD, 5, C_KIND)), "حوالة");
    let payout =
        LedgerRowInput { kind: Some(LedgerKind::Payout), value_text: Some("100".into()), ..Default::default() };
    let pr = h.core.ledger_row_add(file.id, USD, &payout).unwrap();
    assert_eq!(pr.row, 9);
    assert_eq!(s(&cell(&path, USD, 9, C_KIND)), "دفعة");
    assert!(s(&cell(&path, USD, 9, C_STATUS)).is_empty(), "no status for a payout");
    assert_eq!(f(&cell(&path, USD, 9, C_SEQ)), Some(6.0));
    let v = view(&h, &file);
    let st = &sheet(&v, USD).stats;
    assert_eq!((st.pending, st.payouts, st.paid_minor), (1, 1, 10000));
    // A row's own rate typed by hand.
    let r4 = sheet(&v, USD).rows[0].to_ref();
    h.core
        .ledger_row_update(file.id, &r4, &LedgerRowInput { commission_text: Some("5%".into()), ..Default::default() })
        .unwrap();
    assert_eq!(f(&cell(&path, USD, 4, C_RATE)), Some(0.05));
    let v = view(&h, &file);
    let r = &sheet(&v, USD).rows[0];
    assert_eq!((r.commission_bps, r.commission_minor), (Some(500), Some(495)));

    // Delete the second row: the others move up, "#" is 1..N again, the freed row is a template.
    let rows = sheet(&v, USD).rows.clone();
    h.core.ledger_rows_delete(file.id, &[rows[1].to_ref()]).unwrap();
    let v = view(&h, &file);
    let usd = sheet(&v, USD);
    assert_eq!(usd.used, 5);
    assert_eq!(usd.rows.iter().map(|r| r.seq).collect::<Vec<_>>(), (1..=5).map(Some).collect::<Vec<_>>());
    assert_eq!(usd.rows.iter().map(|r| r.row).collect::<Vec<_>>(), vec![4, 5, 6, 7, 8]);
    assert_eq!(usd.rows[4].kind, LedgerKind::Payout);
    assert!(s(&cell(&path, USD, 9, C_NAME)).is_empty() && s(&cell(&path, USD, 9, C_VALUE)).is_empty());
    assert_eq!(s(&cell(&path, USD, 9, C_KIND)), "حوالة", "template defaults back");
    assert_eq!(s(&cell(&path, USD, 9, C_STATUS)), "مكتملة");
    assert_eq!(formulas(&part(&path, "xl/worksheets/sheet1.xml")), formulas_before, "formula cells never touched");
    sound(&path);
}

#[test]
fn a_note_below_the_table_is_not_a_row() {
    let h = harness();
    let (path, file) = created(&h, "Below.xlsx", None, 300);
    // The owner writes a note under the last template row.
    let bytes = std::fs::read(&path).unwrap();
    let mut w = zip::ZipWriter::new(std::io::Cursor::new(Vec::new()));
    let opts = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
    for (name, b) in parts_of(&bytes) {
        let mut text = String::from_utf8(b).unwrap();
        if name == "xl/worksheets/sheet1.xml" {
            text = text.replace(
                "</sheetData>",
                r#"<row r="2010"><c r="C2010" t="inlineStr"><is><t>ملاحظة</t></is></c><c r="E2010"><v>5</v></c></row></sheetData>"#,
            );
        }
        w.start_file(name, opts).unwrap();
        w.write_all(text.as_bytes()).unwrap();
    }
    std::fs::write(&path, w.finish().unwrap().into_inner()).unwrap();
    let v = view(&h, &file);
    assert_eq!((sheet(&v, USD).used, sheet(&v, USD).capacity), (0, 2000));
    let t = txn(&h, "BELOWNOTE00000001", 2, "USD", "10", Some("1"));
    assert_eq!(h.core.ledger_send(file.id, &[t.id]).unwrap().added, 1);
    assert_eq!(s(&cell(&path, USD, 4, C_TXN)), "BELOWNOTE00000001");
}

// ===== per-row commission =====

#[test]
fn a_customers_own_rate_and_fixed_commission() {
    let h = harness();
    let c = h.customer("Ali", 300);
    let other = h.customer("Omar", 300);
    let (path, file) = created(&h, "Ali.xlsx", Some(c.id), 300);
    assert_eq!(file.customer.as_ref().map(|x| x.id), Some(c.id));
    let pct = txn(&h, "RATEPCT0000000001", 1, "USD", "101", Some("1"));
    h.core.txn_assign(pct.id, c.id, Some(CommissionInput::Percent { bps: 250 }), false).unwrap();
    let same = txn(&h, "RATESAME000000001", 2, "USD", "51", Some("1"));
    h.core.txn_assign(same.id, c.id, None, false).unwrap();
    let fixed = txn(&h, "RATEFIX0000000001", 3, "USD", "81", Some("1"));
    h.core.txn_assign(fixed.id, c.id, Some(CommissionInput::Fixed { amount_text: "5".into() }), true).unwrap();
    let theirs = txn(&h, "RATEOMAR000000001", 4, "USD", "41", Some("1"));
    h.core.txn_assign(theirs.id, other.id, Some(CommissionInput::Percent { bps: 100 }), false).unwrap();
    h.core.ledger_send(file.id, &[pct.id, same.id, fixed.id, theirs.id]).unwrap();

    assert_eq!(f(&cell(&path, USD, 4, C_RATE)), Some(0.025), "the customer's 2.5% differs from the file's 3%");
    assert!(s(&cell(&path, USD, 5, C_RATE)).is_empty(), "same rate as the file: left empty");
    assert_eq!(f(&cell(&path, USD, 6, C_RATE)), Some(5.0 / 80.0), "fixed commission as its share of the value");
    assert!(s(&cell(&path, USD, 7, C_RATE)).is_empty(), "another customer's commission is not this file's");
    // Commission cells stay formulas.
    let doc = SheetDoc::parse(part(&path, "xl/worksheets/sheet1.xml")).unwrap();
    assert!(doc.row(6).unwrap().cell(7).unwrap().f.is_some());

    let v = view(&h, &file);
    let rows = &sheet(&v, USD).rows;
    assert_eq!((rows[0].commission_bps, rows[0].commission_minor), (Some(250), Some(250)));
    assert_eq!((rows[1].commission_bps, rows[1].commission_minor), (None, Some(150)));
    assert_eq!(rows[2].commission_minor, Some(500), "exactly the fixed amount");
    assert_eq!(rows[2].net_minor, Some(7500));
    assert_eq!((rows[3].commission_bps, rows[3].commission_minor), (None, Some(120)));
    assert_eq!(sheet(&v, USD).stats.commission_minor, 250 + 150 + 500 + 120);
}

// ===== carried balance =====

#[test]
fn a_new_file_carries_the_remaining_balance() {
    let h = harness();
    let (_old_path, old) = linked_legacy(&h, fixture_bytes());
    let before = view(&h, &old).total;
    let path = h.dir.path().join("January.xlsx");
    let file = h.core.ledger_file_create(&path.display().to_string(), Some("يناير"), None, 300, Some(old.id)).unwrap();
    assert_eq!(file.label, "يناير");
    assert!(!file.is_default, "the old file stays the default");
    sound(&path);
    let v = view(&h, &file);
    let usd = sheet(&v, USD);
    assert_eq!(usd.used, 1);
    let r = &usd.rows[0];
    assert_eq!((r.row, r.seq, r.kind, r.status), (4, Some(1), LedgerKind::Carried, None));
    assert_eq!(r.value_minor, Some(before.remaining_minor));
    assert_eq!(r.balance_minor, Some(before.remaining_minor));
    assert!(r.name.as_deref().unwrap().contains("December-Paypal12"));
    assert_eq!(s(&cell(&path, USD, 4, C_KIND)), "رصيد مُرحّل");
    assert_eq!((v.total.carried_minor, v.total.remaining_minor), (before.remaining_minor, before.remaining_minor));
    // The next row continues after it.
    let t = txn(&h, "AFTERCARRY0000001", 2, "USD", "10", Some("1"));
    h.core.ledger_send(file.id, &[t.id]).unwrap();
    assert_eq!((f(&cell(&path, USD, 5, C_SEQ)), s(&cell(&path, USD, 5, C_TXN))), (Some(2.0), t.paypal_txn_id.clone()));
    assert_eq!(
        code(h.core.ledger_file_create(
            &h.dir.path().join("y.xlsx").display().to_string(),
            None,
            None,
            300,
            Some(9999)
        )),
        ErrorCode::NotFound
    );
}

// ===== upgrading the owner's file =====

#[test]
fn upgrading_keeps_every_row_and_every_number() {
    let h = harness();
    let (old_path, old) = linked_legacy(&h, fixture_bytes());
    let c = h.customer("Ali", 300);
    let patch = serde_json::from_value(serde_json::json!({ "customerId": c.id, "label": "ملفي" })).unwrap();
    h.core.ledger_file_update(old.id, &patch).unwrap();
    let before = view(&h, &old);
    let old_bytes = std::fs::read(&old_path).unwrap();
    let new_path = h.dir.path().join("December-v2.xlsx");
    let file = h.core.ledger_file_convert(old.id, &new_path.display().to_string()).unwrap();
    assert_eq!(file.id, old.id, "takes the old file's place");
    assert_eq!((file.path.as_str(), file.label.as_str()), (new_path.to_str().unwrap(), "ملفي"));
    assert_eq!(file.customer.as_ref().map(|x| x.id), Some(c.id));
    assert!(file.is_default);
    assert_eq!((file.layout.map(|l| l.as_str()), file.commission_bps, file.row_count), (Some("v2"), Some(300), 185));
    assert_eq!(h.core.ledger_files().unwrap().len(), 1);
    assert_eq!(std::fs::read(&old_path).unwrap(), old_bytes, "the old file stays as it was");
    sound(&new_path);

    let after = view(&h, &file);
    assert_eq!(after.total, before.total, "LedgerStats before = after");
    for (b, a) in before.sheets.iter().zip(&after.sheets) {
        assert_eq!((b.name.as_str(), b.used), (a.name.as_str(), a.used));
        assert_eq!(b.stats, a.stats, "{}", b.name);
        assert_eq!(a.capacity, 2000);
        let key = |r: &ppfeez_core::excel::ledger::LedgerRow| {
            (
                (r.seq, r.date.clone(), r.date_text.clone(), r.name.clone(), r.kind, r.status, r.matched),
                (r.full_minor, r.value_minor, r.commission_minor, r.net_minor, r.balance_minor),
                (
                    r.paypal_txn_id.clone(),
                    r.notes.clone(),
                    r.description.clone(),
                    r.payer_email.clone(),
                    r.method.clone(),
                    r.network.clone(),
                ),
            )
        };
        assert_eq!(b.rows.iter().map(key).collect::<Vec<_>>(), a.rows.iter().map(key).collect::<Vec<_>>());
    }
    let usd = sheet(&after, USD);
    // Same order and numbers, without the gap of row 54 (the duplicated 52 stays as it was).
    assert_eq!(usd.rows.iter().map(|r| r.row).collect::<Vec<_>>(), (4..=188).collect::<Vec<_>>());
    assert_eq!(usd.rows.iter().filter(|r| r.seq == Some(52)).count(), 2);
    // Dates understood become real dates; the hidden columns come along.
    assert_eq!(f(&cell(&new_path, USD, 4, C_DATE)), Some(excel_serial(2026, 11, 28)));
    assert_eq!(s(&cell(&new_path, USD, 4, 16)), "owner@example.com|15A9B96BA1B767B4A");
    assert_eq!(s(&cell(&new_path, USD, 4, 19)), "USD");
    // The payouts sheet is not carried over; the rate is.
    let wb: Xlsx<_> = open_workbook(&new_path).unwrap();
    assert_eq!(wb.sheet_names(), vec![USD.to_string(), ILS.to_string(), EUR.to_string()]);
    assert_eq!(f(&cell(&new_path, EUR, 1, 13)), Some(0.03));
    // The mirror points at the new file; sending continues after the last row.
    let t = txn(&h, "AFTERUPGRADE00001", 2, "USD", "10", Some("1"));
    h.core.ledger_send(file.id, &[t.id]).unwrap();
    assert_eq!(
        (f(&cell(&new_path, USD, 189, C_SEQ)), s(&cell(&new_path, USD, 189, C_TXN))),
        (Some(185.0), t.paypal_txn_id.clone())
    );
    assert_eq!(h.core.txn_get(t.id).unwrap().ledger_file_ids, vec![file.id]);
    // A v2 file is not upgraded again; an existing path is refused.
    let other = h.dir.path().join("again.xlsx").display().to_string();
    assert_eq!(code(h.core.ledger_file_convert(file.id, &other)), ErrorCode::Validation);
    let (_, second) = {
        let p = h.dir.path().join("second.xlsx");
        std::fs::write(&p, fixture_bytes()).unwrap();
        (p.clone(), h.core.ledger_file_link(&p.display().to_string(), None, None).unwrap())
    };
    assert_eq!(code(h.core.ledger_file_convert(second.id, new_path.to_str().unwrap())), ErrorCode::Duplicate);
}

#[test]
fn the_seven_legacy_statuses_become_type_and_status() {
    let h = harness();
    // Rows 4..10 of the dollar sheet get the seven values of the merged column (row 11 an
    // unknown one, row 12 none).
    let values = ["مكتملة", "قيد الانتظار", "فشل", "مرجعة", "دفعة", "معاملة إرسال", "رصيد مُرحّل", "غريبة"];
    let bytes = patched(|name, xml| {
        if name != "xl/worksheets/sheet1.xml" {
            return xml;
        }
        let mut x = xml;
        for (i, v) in values.iter().enumerate() {
            let r = 4 + i;
            x = x.replace(
                &format!(r#"<c r="J{r}" s="5" t="s"><v>36</v></c>"#),
                &format!(r#"<c r="J{r}" s="5" t="inlineStr"><is><t>{v}</t></is></c>"#),
            );
        }
        x.replace(r#"<c r="J12" s="5" t="s"><v>36</v></c>"#, r#"<c r="J12" s="5"/>"#)
    });
    let (_, old) = linked_legacy(&h, bytes);
    let before = view(&h, &old);
    let legacy_rows = &sheet(&before, USD).rows;
    assert_eq!(legacy_rows[4].kind, LedgerKind::Payout, "the patch took");
    let new_path = h.dir.path().join("v2.xlsx");
    let file = h.core.ledger_file_convert(old.id, &new_path.display().to_string()).unwrap();
    let want = [
        ("حوالة", "مكتملة"),
        ("حوالة", "قيد الانتظار"),
        ("حوالة", "فشل"),
        ("حوالة", "مرجعة"),
        ("دفعة", ""),
        ("معاملة إرسال", ""),
        ("رصيد مُرحّل", ""),
        ("حوالة", "غريبة"),
        ("حوالة", ""),
    ];
    for (i, (k, st)) in want.iter().enumerate() {
        let r = 4 + i as u32;
        assert_eq!(
            (s(&cell(&new_path, USD, r, C_KIND)).as_str(), s(&cell(&new_path, USD, r, C_STATUS)).as_str()),
            (*k, *st),
            "row {r}"
        );
    }
    let after = view(&h, &file);
    let rows = &sheet(&after, USD).rows;
    let kinds =
        |rows: &[ppfeez_core::excel::ledger::LedgerRow]| rows.iter().map(|r| (r.kind, r.status)).collect::<Vec<_>>();
    assert_eq!(kinds(rows), kinds(legacy_rows));
    assert_eq!(rows[3].status, Some(LedgerStatus::Refunded));
    assert_eq!(rows[6].kind, LedgerKind::Carried);
    assert_eq!(after.total, before.total);
    let st = &after.total;
    assert_eq!((st.pending, st.failed, st.refunded), (1, 1, 1));
}

#[test]
fn a_locked_target_writes_nothing() {
    let h = harness();
    let (_old_path, old) = linked_legacy(&h, fixture_bytes());
    let new_path = h.dir.path().join("locked.xlsx");
    h.core.debug_set_excel_fault(Some(ppfeez_core::error::AppError::new(ErrorCode::FileLocked, "locked")));
    assert_eq!(code(h.core.ledger_file_convert(old.id, &new_path.display().to_string())), ErrorCode::FileLocked);
    h.core.debug_set_excel_fault(None);
    assert!(!new_path.exists());
    assert_eq!(h.core.ledger_files().unwrap()[0].layout.map(|l| l.as_str()), Some("legacy"));
}

// ===== speed =====

#[test]
fn sending_fifty_rows_is_fast() {
    let h = harness();
    let (path, file) = created(&h, "Fast.xlsx", None, 300);
    let ids: Vec<i64> =
        (0..50).map(|i| txn(&h, &format!("FAST{i:013}"), 1 + (i % 28) as u32, "USD", "10", Some("1")).id).collect();
    let t0 = Instant::now();
    let r = h.core.ledger_send(file.id, &ids).unwrap();
    let took = t0.elapsed();
    assert_eq!(r.added, 50);
    assert_eq!(s(&cell(&path, USD, 53, C_TXN)), format!("FAST{:013}", 49));
    eprintln!("sending 50 rows to a v2 file: {took:?}");
    assert!(took.as_millis() < 1000, "sending 50 rows took {took:?}");
}
