//! SPEC §6.8.7 / docs/PLAN-excel-ledger.md (session 1): the Excel ledger on the owner's existing
//! workbook (`legacy` layout), against an anonymised copy with the same structure:
//! `tests/fixtures/excel/ledger_legacy.xlsx`. Results are read back with `calamine`.

mod common;

use calamine::{open_workbook, Data, Reader, Xlsx};
use common::{code, harness, Harness};
use ppfeez_core::error::{AppError, ErrorCode};
use ppfeez_core::excel::ledger::{
    LedgerFile, LedgerFilePatch, LedgerFileView, LedgerKind, LedgerRowInput, LedgerRowRef, LedgerStatus,
};
use ppfeez_core::excel::xlsx::SheetDoc;
use ppfeez_core::transactions::{ManualTxnInput, Transaction, TxnFilter, TxnSort};
use std::collections::BTreeMap;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};

const USD: &str = "PayPal Transfers";
const ILS: &str = "حوالات شيكل ₪";
const EUR: &str = "حوالات يورو €";
const PAYOUTS_SHEET_PART: &str = "xl/worksheets/sheet4.xml";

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

/// The fixture with some parts changed (as the owner would in Excel).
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

/// A copy of the fixture in the test folder, linked.
fn linked(h: &Harness, bytes: Vec<u8>) -> (PathBuf, LedgerFile) {
    let path = h.dir.path().join("December-Paypal12.xlsx");
    std::fs::write(&path, bytes).unwrap();
    let f = h.core.ledger_file_link(&path.display().to_string(), None, None).unwrap();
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

/// Cell at an absolute (1-based) row and column.
fn cell(path: &Path, sheet: &str, row: u32, col: u32) -> Data {
    let mut wb: Xlsx<_> = open_workbook(path).unwrap();
    let r = wb.worksheet_range(sheet).unwrap();
    r.get_value((row - 1, col - 1)).cloned().unwrap_or(Data::Empty)
}

fn column(path: &Path, sheet: &str, col: u32, rows: std::ops::RangeInclusive<u32>) -> Vec<Data> {
    let mut wb: Xlsx<_> = open_workbook(path).unwrap();
    let r = wb.worksheet_range(sheet).unwrap();
    rows.map(|row| r.get_value((row - 1, col - 1)).cloned().unwrap_or(Data::Empty)).collect()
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

fn sheet<'a>(v: &'a LedgerFileView, name: &str) -> &'a ppfeez_core::excel::ledger::LedgerSheet {
    v.sheets.iter().find(|s| s.name == name).unwrap()
}

/// Raw XML of the formula cells of rows `rows` and of whole rows `whole` of a worksheet part.
fn frozen_parts(xml: &str, formula_rows: std::ops::RangeInclusive<u32>, whole: std::ops::RangeInclusive<u32>) -> Vec<String> {
    let doc = SheetDoc::parse(xml.to_string()).unwrap();
    let mut out = vec![];
    for row in &doc.rows {
        if formula_rows.contains(&row.r) {
            for c in row.cells.iter().filter(|c| c.f.is_some()) {
                out.push(doc.xml[c.start..c.end].to_string());
            }
        }
        if whole.contains(&row.r) {
            out.push(doc.xml[row.start..row.end].to_string());
        }
    }
    out.push(xml[xml.find("</sheetData>").unwrap()..].to_string());
    out
}

fn excel_serial(y: i32, m: u32, d: u32) -> f64 {
    (chrono::NaiveDate::from_ymd_opt(y, m, d).unwrap() - chrono::NaiveDate::from_ymd_opt(1899, 12, 30).unwrap())
        .num_days() as f64
}

// ===== reading =====

#[test]
fn reads_the_owners_workbook() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    assert!(file.is_default, "the first file becomes the default");
    assert_eq!(file.label, "December-Paypal12");
    assert_eq!(file.commission_bps, Some(300));
    assert_eq!(file.row_count, 185);
    let v = view(&h, &file);
    assert_eq!(v.sheets.iter().map(|s| s.name.as_str()).collect::<Vec<_>>(), vec![USD, ILS, EUR]);
    assert_eq!(v.file.layout.map(|l| l.as_str()), Some("legacy"));

    let usd = sheet(&v, USD);
    assert_eq!((usd.currency.as_str(), usd.value_currency.as_str()), ("USD", "USD"));
    assert_eq!((usd.used, usd.capacity), (185, 399));
    assert_eq!(usd.rows.last().unwrap().row, 189, "last used row");
    assert_eq!(usd.rows.iter().filter_map(|r| r.seq).max(), Some(184), "last number");
    assert_eq!(usd.rows.iter().filter(|r| r.kind == LedgerKind::Payout).count(), 7);
    assert_eq!(usd.rows.iter().filter(|r| r.kind == LedgerKind::Sent).count(), 2);
    assert_eq!((usd.stats.payouts, usd.stats.sent), (7, 2));
    assert!(usd.rows.iter().all(|r| r.row != 54), "the empty row 54 is not a row");
    assert_eq!(usd.rows.iter().filter(|r| r.seq == Some(52)).count(), 2, "the duplicated number is read as is");
    let first = &usd.rows[0];
    assert_eq!((first.row, first.seq, first.date.as_deref()), (4, Some(1), Some("2026-11-28")));
    assert_eq!(first.status, Some(LedgerStatus::Completed));
    assert_eq!(first.paypal_txn_id.as_deref(), Some("15A9B96BA1B767B4A"));
    assert_eq!((first.full_minor, first.value_minor), (Some(10391), Some(9768)));
    for (name, cur) in [(ILS, "ILS"), (EUR, "EUR")] {
        let s = sheet(&v, name);
        assert_eq!((s.currency.as_str(), s.value_currency.as_str(), s.used, s.capacity), (cur, "USD", 0, 399));
    }

    // The numbers, computed here by hand from the cells with the file's own formulas.
    let names = column(&path, USD, 3, 4..=402);
    let values = column(&path, USD, 5, 4..=402);
    let status = column(&path, USD, 10, 4..=402);
    let (mut gross, mut commission, mut net, mut paid, mut sent, mut carried) = (0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
    for i in 0..names.len() {
        let Some(e) = f(&values[i]) else { continue };
        match s(&status[i]).as_str() {
            "مكتملة" => {
                commission += e * 0.03;
                net += e - e * 0.03;
                gross += e;
            }
            "مرجعة" => {
                commission += -e.abs() * 0.03;
                net += -e.abs() * 0.97;
                gross += -e.abs();
            }
            "دفعة" => paid += e.abs(),
            "معاملة إرسال" => sent += e.abs(),
            "رصيد مُرحّل" => carried += e,
            _ => {}
        }
    }
    let m = |x: f64| (x * 100.0).round() as i64;
    let st = &usd.stats;
    assert_eq!(
        (st.gross_minor, st.commission_minor, st.net_minor, st.paid_minor, st.sent_minor, st.carried_minor),
        (m(gross), m(commission), m(net), m(paid), m(sent), m(carried))
    );
    assert_eq!(st.remaining_minor, m(net - paid - sent + carried));
    assert_eq!(st.remaining_minor, st.net_minor - st.paid_minor - st.sent_minor + st.carried_minor);
    assert_eq!(st.transfers, 176);
    assert_eq!(v.total, usd.stats, "the other sheets are empty");
    // Running balance of the last row = remaining.
    assert_eq!(usd.rows.last().unwrap().balance_minor, Some(st.remaining_minor));
}

// ===== sending =====

#[test]
fn sends_in_selection_order_after_the_last_row() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    // Dates 1..5 December, selected newest first.
    let t: Vec<Transaction> =
        (1..=5).map(|d| txn(&h, &format!("SEL{d:014}"), d, "USD", &format!("{}0", d * 2), Some("1"))).collect();
    let order: Vec<i64> = t.iter().rev().map(|x| x.id).collect();
    let p = h.core.ledger_send_preview(file.id, &order).unwrap();
    assert_eq!(p.to_add.iter().map(|a| a.txn_id).collect::<Vec<_>>(), order);
    assert_eq!(p.to_add.iter().map(|a| a.seq).collect::<Vec<_>>(), vec![185, 186, 187, 188, 189]);
    assert_eq!(p.free_after.iter().find(|f| f.sheet == USD).unwrap().free, 213 - 5);
    let r = h.core.ledger_send(file.id, &order).unwrap();
    assert_eq!((r.added, r.skipped_duplicates, r.sheets.clone()), (5, 0, vec![USD.to_string()]));

    let seqs: Vec<Option<f64>> = column(&path, USD, 1, 190..=194).iter().map(f).collect();
    assert_eq!(seqs, vec![Some(185.0), Some(186.0), Some(187.0), Some(188.0), Some(189.0)]);
    let ids: Vec<String> = column(&path, USD, 14, 190..=194).iter().map(s).collect();
    let want: Vec<String> = t.iter().rev().map(|x| x.paypal_txn_id.clone()).collect();
    assert_eq!(ids, want, "exactly the order sent");
    let dates: Vec<Option<f64>> = column(&path, USD, 2, 190..=194).iter().map(f).collect();
    assert_eq!(dates[0], Some(excel_serial(2026, 12, 5)), "a real Excel date");
    assert_eq!(dates[4], Some(excel_serial(2026, 12, 1)));
    // Row 190 = the 5 December transfer: gross 100, fee 1.
    assert_eq!(s(&cell(&path, USD, 190, 3)), "Payer SEL00000000000005");
    assert_eq!((f(&cell(&path, USD, 190, 4)), f(&cell(&path, USD, 190, 5))), (Some(100.0), Some(99.0)));
    assert_eq!(s(&cell(&path, USD, 190, 10)), "مكتملة");
    assert_eq!(s(&cell(&path, USD, 190, 11)), "غير مراجع");
    assert_eq!(s(&cell(&path, USD, 190, 18)), "USD");
    assert!(s(&cell(&path, USD, 195, 3)).is_empty(), "nothing after");
    // The next send continues the numbering.
    let more = txn(&h, "SEL00000000000006", 6, "USD", "10", Some("1"));
    h.core.ledger_send(file.id, &[more.id]).unwrap();
    assert_eq!(f(&cell(&path, USD, 195, 1)), Some(190.0));

    // The mirror: badge and filter.
    assert_eq!(h.core.txn_get(t[0].id).unwrap().ledger_file_ids, vec![file.id]);
    let other = txn(&h, "NOTSENT0000000001", 7, "USD", "10", Some("1"));
    let filter = TxnFilter { not_in_ledger_file_id: Some(file.id), ..Default::default() };
    let list = h.core.txn_list(&filter, TxnSort::default(), 1, 500).unwrap();
    assert_eq!(list.items.iter().map(|x| x.id).collect::<Vec<_>>(), vec![other.id]);
    let v = view(&h, &file);
    assert_eq!(sheet(&v, USD).used, 191);
    assert_eq!(sheet(&v, USD).rows.iter().find(|r| r.row == 190).unwrap().txn_id, Some(t[4].id));
    assert!(v.file.updated_at.is_some());
}

#[test]
fn send_rules_warnings_duplicates_and_currencies() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let no_fee = txn(&h, "NOFEE000000000001", 2, "USD", "50", None);
    let c = h.customer("Ali", 300);
    let approved = txn(&h, "APPROVED000000001", 3, "USD", "80", Some("2"));
    h.core.txn_assign(approved.id, c.id, None, true).unwrap();
    let dup = txn(&h, "15A9B96BA1B767B4A", 4, "USD", "103.91", Some("6.23"));
    let eur = txn(&h, "EUR00000000000001", 5, "EUR", "105", Some("5"));
    let gbp = txn(&h, "GBP00000000000001", 6, "GBP", "10", Some("1"));
    let ids = [no_fee.id, approved.id, dup.id, eur.id, gbp.id];
    let p = h.core.ledger_send_preview(file.id, &ids).unwrap();
    assert_eq!(p.to_add.iter().map(|a| a.txn_id).collect::<Vec<_>>(), vec![no_fee.id, approved.id, eur.id]);
    let nf = &p.to_add[0];
    assert!(nf.warnings.iter().any(|w| w.contains("بلا صافٍ")), "{:?}", nf.warnings);
    assert_eq!((nf.full_minor, nf.value_minor), (5000, Some(5000)), "goes in at the gross amount");
    assert_eq!(p.duplicates.len(), 1);
    assert_eq!((p.duplicates[0].txn_id, p.duplicates[0].sheet.as_str(), p.duplicates[0].seq), (dup.id, USD, Some(1)));
    let e = &p.to_add[2];
    assert_eq!((e.sheet.as_str(), e.seq, e.full_minor, e.value_minor), (EUR, 1, 10000, None));
    assert!(e.warnings.iter().any(|w| w.contains("بالدولار")));
    assert_eq!(p.not_allowed.len(), 1);
    assert_eq!(p.not_allowed[0].txn_id, gbp.id);
    assert!(p.not_allowed[0].reason_ar.contains("GBP"));

    let r = h.core.ledger_send(file.id, &ids).unwrap();
    assert_eq!((r.added, r.skipped_duplicates), (3, 1));
    assert_eq!(r.sheets, vec![USD.to_string(), EUR.to_string()]);
    // No fee: still a transfer, at the gross amount.
    assert_eq!(s(&cell(&path, USD, 190, 10)), "مكتملة");
    assert_eq!((f(&cell(&path, USD, 190, 4)), f(&cell(&path, USD, 190, 5))), (Some(50.0), Some(50.0)));
    assert_eq!(s(&cell(&path, USD, 191, 14)), "APPROVED000000001");
    // EUR: in the euro sheet, D = net, E (USD value) empty, the original in the notes.
    assert_eq!(s(&cell(&path, EUR, 4, 14)), "EUR00000000000001");
    assert_eq!(f(&cell(&path, EUR, 4, 1)), Some(1.0));
    assert_eq!(f(&cell(&path, EUR, 4, 4)), Some(100.0));
    assert!(s(&cell(&path, EUR, 4, 5)).is_empty());
    assert!(s(&cell(&path, EUR, 4, 12)).contains("105.00 EUR"), "{}", s(&cell(&path, EUR, 4, 12)));
    let v = view(&h, &file);
    assert_eq!(sheet(&v, EUR).stats.missing_value, 1);

    // Everything already there: nothing left to add is a validation error, and nothing is written.
    let before = std::fs::read(&path).unwrap();
    let e = h.core.ledger_send(file.id, &[dup.id, no_fee.id]).unwrap_err();
    assert_eq!(e.code, ErrorCode::Validation);
    assert!(e.message_ar.contains("موجودة أصلاً"), "{}", e.message_ar);
    assert_eq!(std::fs::read(&path).unwrap(), before);
    // Only a currency without a sheet: refused with the reason.
    assert_eq!(code(h.core.ledger_send(file.id, &[gbp.id])), ErrorCode::Validation);
}

#[test]
fn the_rest_of_the_workbook_is_untouched() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let before = std::fs::read(&path).unwrap();
    let sheet1 = part(&path, "xl/worksheets/sheet1.xml");
    let sheet3 = part(&path, "xl/worksheets/sheet3.xml");
    let payouts = part(&path, PAYOUTS_SHEET_PART);
    let a = txn(&h, "KEEP0000000000001", 2, "USD", "20", Some("1"));
    let b = txn(&h, "KEEP0000000000002", 3, "EUR", "30", Some("1"));
    h.core.ledger_send(file.id, &[a.id, b.id]).unwrap();

    let after1 = part(&path, "xl/worksheets/sheet1.xml");
    assert_eq!(frozen_parts(&sheet1, 4..=402, 403..=413), frozen_parts(&after1, 4..=402, 403..=413));
    let after3 = part(&path, "xl/worksheets/sheet3.xml");
    assert_eq!(frozen_parts(&sheet3, 4..=402, 403..=413), frozen_parts(&after3, 4..=402, 403..=413));
    assert!(after1.contains(r#"<mergeCell ref="A408:I408"/>"#));
    assert!(after1.contains(r#"<f t="shared" ref="F4:F67" si="0">"#), "shared formula masters kept");
    assert_eq!(part(&path, PAYOUTS_SHEET_PART), payouts, "the payouts sheet is not touched");
    assert_eq!(part(&path, "xl/worksheets/sheet2.xml"), part_of_bytes(&before, "xl/worksheets/sheet2.xml"));
    let wb = part(&path, "xl/workbook.xml");
    assert!(wb.contains(r#"fullCalcOnLoad="1""#));
    assert!(!parts_of(&std::fs::read(&path).unwrap()).contains_key("xl/calcChain.xml"));
    // The previous file is kept next to it.
    let prev = path.with_file_name("December-Paypal12.previous.xlsx");
    assert_eq!(std::fs::read(prev).unwrap(), before);
}

fn part_of_bytes(bytes: &[u8], name: &str) -> String {
    String::from_utf8(parts_of(bytes).remove(name).unwrap()).unwrap()
}

#[test]
fn hand_written_rows_are_kept_and_new_rows_go_after_them() {
    let h = harness();
    // The owner typed a sent transaction in row 190 (no PayPal number, no "#").
    let bytes = patched(|name, xml| {
        if name != "xl/worksheets/sheet1.xml" {
            return xml;
        }
        xml.replace(
            r#"<c r="C190" s="3"/>"#,
            r#"<c r="C190" s="3" t="inlineStr"><is><t>تحويل يدوي</t></is></c>"#,
        )
        .replace(r#"<c r="E190" s="1"/>"#, r#"<c r="E190" s="1"><v>40</v></c>"#)
    });
    let (path, file) = linked(&h, bytes);
    let row190 = |p: &Path| {
        let doc = SheetDoc::parse(part(p, "xl/worksheets/sheet1.xml")).unwrap();
        let r = doc.row(190).unwrap();
        doc.xml[r.start..r.end].to_string()
    };
    let hand = row190(&path);
    let t = txn(&h, "AFTERHAND00000001", 2, "USD", "20", Some("1"));
    h.core.ledger_send(file.id, &[t.id]).unwrap();
    assert_eq!(row190(&path), hand, "the hand-written row is not modified");
    assert_eq!(s(&cell(&path, USD, 191, 14)), "AFTERHAND00000001");
    assert_eq!(f(&cell(&path, USD, 191, 1)), Some(185.0), "largest number + 1");
}

// ===== deleting and editing =====

#[test]
fn deleting_shifts_rows_up_and_renumbers() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let v = view(&h, &file);
    let usd = sheet(&v, USD);
    let victim = usd.rows.iter().find(|r| r.row == 100).unwrap().clone();
    let names_before: Vec<String> = column(&path, USD, 3, 4..=189).iter().map(s).collect();
    let r = h.core.ledger_rows_delete(file.id, &[victim.to_ref()]).unwrap();
    assert_eq!(r.deleted, 1);

    let names_after: Vec<String> = column(&path, USD, 3, 4..=189).iter().map(s).collect();
    assert_eq!(names_after[..96], names_before[..96], "rows before it are unchanged");
    assert_eq!(names_after[96..185], names_before[97..186], "rows after it moved up one row");
    assert_eq!(names_after[185], "", "the last used row is a template row again");
    assert!(s(&cell(&path, USD, 189, 5)).is_empty());
    assert_eq!(s(&cell(&path, USD, 189, 10)), "مكتملة", "template defaults");
    assert_eq!(s(&cell(&path, USD, 189, 11)), "مطابق");
    // "#" is 1..N over the used rows (the duplicated 52 is gone).
    let v2 = view(&h, &file);
    let usd2 = sheet(&v2, USD);
    assert_eq!(usd2.used, 184);
    assert_eq!(usd2.rows.iter().map(|r| r.seq).collect::<Vec<_>>(), (1..=184).map(Some).collect::<Vec<_>>());
    assert_eq!(usd2.rows.last().unwrap().row, 188);
    assert!(s(&cell(&path, USD, 54, 1)).is_empty(), "the empty row 54 keeps no number");
    // The totals lost exactly that row.
    let diff = usd.stats.net_minor - usd2.stats.net_minor;
    assert!((diff - victim.net_minor.unwrap()).abs() <= 1, "{diff} vs {:?}", victim.net_minor);
    // Formulas are untouched.
    let sheet1 = part(&path, "xl/worksheets/sheet1.xml");
    let orig = part_of_bytes(&fixture_bytes(), "xl/worksheets/sheet1.xml");
    assert_eq!(frozen_parts(&orig, 4..=402, 403..=413), frozen_parts(&sheet1, 4..=402, 403..=413));
}

#[test]
fn deleting_three_scattered_rows_at_once() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let v = view(&h, &file);
    let usd = sheet(&v, USD);
    let picks: Vec<LedgerRowRef> =
        [10u32, 60, 150].iter().map(|r| usd.rows.iter().find(|x| x.row == *r).unwrap().to_ref()).collect();
    let mut want: Vec<Option<String>> = usd.rows.iter().map(|r| r.paypal_txn_id.clone()).collect();
    for r in [150u32, 60, 10] {
        let i = usd.rows.iter().position(|x| x.row == r).unwrap();
        want.remove(i);
    }
    assert_eq!(h.core.ledger_rows_delete(file.id, &picks).unwrap().deleted, 3);
    let v2 = view(&h, &file);
    let usd2 = sheet(&v2, USD);
    assert_eq!(usd2.used, 182);
    assert_eq!(usd2.rows.iter().map(|r| r.paypal_txn_id.clone()).collect::<Vec<_>>(), want);
    assert_eq!(usd2.rows.iter().map(|r| r.seq).collect::<Vec<_>>(), (1..=182).map(Some).collect::<Vec<_>>());
    for r in 187..=189 {
        assert!(s(&cell(&path, USD, r, 3)).is_empty(), "row {r} is free again");
    }
    // The references are stale now: nothing is written.
    let before = std::fs::read(&path).unwrap();
    assert_eq!(code(h.core.ledger_rows_delete(file.id, &picks[..1])), ErrorCode::LedgerChanged);
    assert_eq!(std::fs::read(&path).unwrap(), before);
}

#[test]
fn a_deleted_transaction_can_be_sent_again() {
    let h = harness();
    let (_path, file) = linked(&h, fixture_bytes());
    let t = txn(&h, "AGAIN000000000001", 2, "USD", "20", Some("1"));
    h.core.ledger_send(file.id, &[t.id]).unwrap();
    let row = sheet(&view(&h, &file), USD).rows.iter().find(|r| r.txn_id == Some(t.id)).unwrap().to_ref();
    h.core.ledger_rows_delete(file.id, &[row]).unwrap();
    assert!(h.core.txn_get(t.id).unwrap().ledger_file_ids.is_empty(), "mirror updated");
    let r = h.core.ledger_send(file.id, &[t.id]).unwrap();
    assert_eq!((r.added, r.skipped_duplicates), (1, 0));
    let v = view(&h, &file);
    let back = sheet(&v, USD).rows.iter().find(|r| r.txn_id == Some(t.id)).unwrap();
    // Deleting renumbered 1..185 (the duplicated 52 is gone), so it comes back as #186.
    assert_eq!((back.row, back.seq), (190, Some(186)));
}

#[test]
fn editing_cells_and_stale_fingerprints() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let v = view(&h, &file);
    let row = sheet(&v, USD).rows.iter().find(|r| r.row == 20).unwrap().clone();
    let patch = LedgerRowInput {
        status: Some(LedgerStatus::Pending),
        notes: Some("راجع المرسل".into()),
        value_text: Some("12.50".into()),
        ..Default::default()
    };
    let new_ref = h.core.ledger_row_update(file.id, &row.to_ref(), &patch).unwrap();
    assert_ne!(new_ref.fingerprint, row.fingerprint, "the value is part of the fingerprint");
    assert_eq!(s(&cell(&path, USD, 20, 10)), "قيد الانتظار");
    assert_eq!(s(&cell(&path, USD, 20, 12)), "راجع المرسل");
    assert_eq!(f(&cell(&path, USD, 20, 5)), Some(12.5));
    let v2 = view(&h, &file);
    let r2 = sheet(&v2, USD).rows.iter().find(|r| r.row == 20).unwrap();
    assert_eq!((r2.status, r2.value_minor, r2.balance_minor), (Some(LedgerStatus::Pending), Some(1250), None));
    assert_eq!(sheet(&v2, USD).stats.pending, 1);
    // Clearing a cell.
    let cleared = LedgerRowInput { notes: Some(String::new()), ..Default::default() };
    let r3 = h.core.ledger_row_update(file.id, &new_ref, &cleared).unwrap();
    assert!(s(&cell(&path, USD, 20, 12)).is_empty());
    // The old reference no longer matches: nothing is written.
    let before = std::fs::read(&path).unwrap();
    let e = h.core.ledger_row_update(file.id, &row.to_ref(), &patch).unwrap_err();
    assert_eq!(e.code, ErrorCode::LedgerChanged);
    assert_eq!(std::fs::read(&path).unwrap(), before);
    // The commission is a formula in this layout.
    let bad = LedgerRowInput { commission_text: Some("5".into()), ..Default::default() };
    assert_eq!(code(h.core.ledger_row_update(file.id, &r3, &bad)), ErrorCode::Validation);
    let bad = LedgerRowInput { value_text: Some("abc".into()), ..Default::default() };
    assert_eq!(code(h.core.ledger_row_update(file.id, &r3, &bad)), ErrorCode::InvalidAmount);
}

#[test]
fn adding_a_payout_by_hand() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let before = sheet(&view(&h, &file), USD).stats.clone();
    let input = LedgerRowInput {
        kind: Some(LedgerKind::Payout),
        date: Some("2026-12-12".into()),
        value_text: Some("100".into()),
        method: Some("USDT".into()),
        network: Some("TRC20 (TRX)".into()),
        ..Default::default()
    };
    let r = h.core.ledger_row_add(file.id, USD, &input).unwrap();
    assert_eq!((r.sheet.as_str(), r.row), (USD, 190));
    assert_eq!(f(&cell(&path, USD, 190, 1)), Some(185.0));
    assert_eq!(s(&cell(&path, USD, 190, 3)), "payment");
    assert_eq!(s(&cell(&path, USD, 190, 10)), "دفعة");
    assert_eq!(s(&cell(&path, USD, 190, 21)), "USDT");
    assert_eq!(f(&cell(&path, USD, 190, 2)), Some(excel_serial(2026, 12, 12)));
    let after = sheet(&view(&h, &file), USD).stats.clone();
    assert_eq!((after.paid_minor - before.paid_minor, after.payouts), (10000, 8));
    assert_eq!(after.remaining_minor, before.remaining_minor - 10000);
    let nothing = LedgerRowInput { kind: Some(LedgerKind::Sent), ..Default::default() };
    assert_eq!(code(h.core.ledger_row_add(file.id, USD, &nothing)), ErrorCode::Validation);
}

// ===== limits and errors =====

#[test]
fn a_full_sheet_refuses_without_partial_writes() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let ids: Vec<i64> =
        (0..214).map(|i| txn(&h, &format!("FILL{i:013}"), 1 + (i % 28) as u32, "USD", "10", Some("1")).id).collect();
    let before = std::fs::read(&path).unwrap();
    let e = h.core.ledger_send(file.id, &ids).unwrap_err();
    assert_eq!(e.code, ErrorCode::LedgerFull);
    assert!(e.message_ar.contains("ترقية الملف"), "{}", e.message_ar);
    assert_eq!(std::fs::read(&path).unwrap(), before, "nothing written");
    let p = h.core.ledger_send_preview(file.id, &ids).unwrap();
    assert_eq!((p.to_add.len(), p.not_allowed.len()), (213, 1));

    assert_eq!(h.core.ledger_send(file.id, &ids[..213]).unwrap().added, 213);
    assert_eq!(s(&cell(&path, USD, 402, 14)), format!("FILL{:013}", 212));
    assert_eq!(f(&cell(&path, USD, 402, 1)), Some(397.0));
    let before = std::fs::read(&path).unwrap();
    assert_eq!(code(h.core.ledger_send(file.id, &ids[213..])), ErrorCode::LedgerFull);
    assert_eq!(code(h.core.ledger_row_add(file.id, USD, &LedgerRowInput { value_text: Some("1".into()), ..Default::default() })), ErrorCode::LedgerFull);
    assert_eq!(std::fs::read(&path).unwrap(), before);
    assert_eq!(sheet(&view(&h, &file), USD).used, 398, "399 template rows, row 54 stays empty");
}

#[test]
fn a_renamed_required_header_is_a_layout_error() {
    let h = harness();
    let bytes = patched(|name, xml| {
        if name == "xl/sharedStrings.xml" {
            xml.replace("قيمة التحويل\r\nAmount", "المبلغ المحوّل\r\nAmount")
        } else {
            xml
        }
    });
    let path = h.dir.path().join("renamed.xlsx");
    std::fs::write(&path, bytes).unwrap();
    let e: AppError = h.core.ledger_file_link(&path.display().to_string(), None, None).unwrap_err();
    assert_eq!(e.code, ErrorCode::ExcelLayout);
    assert!(e.message_ar.contains("قيمة التحويل") && e.message_ar.contains(USD), "{}", e.message_ar);
    assert!(h.core.ledger_files().unwrap().is_empty());
    // Not a ledger at all.
    let other = h.dir.path().join("other.xlsx");
    let mut wb = rust_xlsxwriter::Workbook::new();
    wb.add_worksheet().write_string(0, 0, "hello").unwrap();
    wb.save(&other).unwrap();
    assert_eq!(code(h.core.ledger_file_link(&other.display().to_string(), None, None)), ErrorCode::ExcelLayout);
}

#[test]
fn a_locked_file_is_reported_and_left_alone() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    let t = txn(&h, "LOCKED00000000001", 2, "USD", "20", Some("1"));
    let before = std::fs::read(&path).unwrap();
    h.core.debug_set_excel_fault(Some(AppError::new(ErrorCode::FileLocked, "أغلق الملف في Excel ثم أعد المحاولة")));
    assert_eq!(code(h.core.ledger_send(file.id, &[t.id])), ErrorCode::FileLocked);
    h.core.debug_set_excel_fault(None);
    assert_eq!(std::fs::read(&path).unwrap(), before);
    assert!(h.core.txn_get(t.id).unwrap().ledger_file_ids.is_empty());
    assert_eq!(h.core.ledger_send(file.id, &[t.id]).unwrap().added, 1);
}

// ===== the list of files =====

#[test]
fn registering_files() {
    let h = harness();
    let (path, file) = linked(&h, fixture_bytes());
    assert_eq!(
        code(h.core.ledger_file_link(&path.display().to_string(), Some("again"), None)),
        ErrorCode::Duplicate
    );
    let c = h.customer("Ali", 250);
    let second_path = h.dir.path().join("ali-ledger.xlsx");
    std::fs::write(&second_path, fixture_bytes()).unwrap();
    let second = h.core.ledger_file_link(&second_path.display().to_string(), Some("دفتر علي"), Some(c.id)).unwrap();
    assert!(!second.is_default);
    assert_eq!(second.customer.as_ref().map(|x| x.name.as_str()), Some("Ali"));

    let patch: LedgerFilePatch = serde_json::from_value(serde_json::json!({ "isDefault": true, "label": " علي " })).unwrap();
    let second = h.core.ledger_file_update(second.id, &patch).unwrap();
    assert!(second.is_default && second.label == "علي" && second.customer.is_some(), "customer kept when absent");
    let files = h.core.ledger_files().unwrap();
    assert_eq!(files.iter().map(|f| (f.id, f.is_default)).collect::<Vec<_>>(), vec![(second.id, true), (file.id, false)]);
    let unlink: LedgerFilePatch = serde_json::from_value(serde_json::json!({ "customerId": null })).unwrap();
    assert!(h.core.ledger_file_update(second.id, &unlink).unwrap().customer.is_none());

    // The rate goes into M1 of every sheet.
    let f2 = h.core.ledger_file_set_rate(file.id, 250).unwrap();
    assert_eq!(f2.commission_bps, Some(250));
    for name in [USD, ILS, EUR] {
        assert_eq!(f(&cell(&path, name, 1, 13)), Some(0.025), "{name}");
    }
    assert_eq!(code(h.core.ledger_file_set_rate(file.id, 20_000)), ErrorCode::Validation);

    // Removing a customer unlinks their ledger; removing a file keeps it on disk.
    h.core.ledger_file_update(second.id, &serde_json::from_value(serde_json::json!({ "customerId": c.id })).unwrap()).unwrap();
    h.core.customer_delete(c.id, "Ali").unwrap();
    assert!(h.core.ledger_files().unwrap().iter().all(|f| f.customer.is_none()));
    h.core.ledger_file_remove(second.id).unwrap();
    assert_eq!(h.core.ledger_files().unwrap().len(), 1);
    assert!(second_path.exists());
    assert_eq!(code(h.core.ledger_view(second.id)), ErrorCode::NotFound);
    // A missing file.
    std::fs::remove_file(&path).unwrap();
    assert!(!h.core.ledger_files().unwrap()[0].exists);
    assert_eq!(code(h.core.ledger_view(file.id)), ErrorCode::NotFound);
}
