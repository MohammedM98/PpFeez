//! The ledger layout PpFeez creates (`v2`, docs/PLAN-excel-ledger.md §5): the owner's workbook
//! (same sheet names, header texts, widths, colours and lists) with the type and the status in
//! two columns, a per-row commission rate, the totals only in rows 1–2 and 2000 template rows
//! per sheet, so nothing below the table limits how many rows a sheet holds.
//!
//! Only the empty template is written here, with `rust_xlsxwriter`. Rows are then filled by the
//! same surgical writer as the owner's legacy file (`ledger.rs`): a template row is a row whose
//! "الصافي" cell holds a formula, and the writer never touches a formula cell.

use rust_xlsxwriter::{
    Color, ConditionalFormatFormula, DataValidation, DocProperties, Format, FormatAlign, FormatBorder, Formula,
    Workbook, Worksheet, XlsxError,
};

/// Custom document property that marks a v2 ledger (value "2").
pub const PROP_LAYOUT: &str = "PpFeezLedger";
/// Template rows per sheet.
pub const TEMPLATE_ROWS: u32 = 2000;
/// First data row (1-based): rows 1–2 are the totals, row 3 the headers.
pub const FIRST_ROW: u32 = 4;
pub const LAST_ROW: u32 = FIRST_ROW + TEMPLATE_ROWS - 1;

pub const SHEET_USD: &str = "PayPal Transfers";
pub const SHEET_ILS: &str = "حوالات شيكل ₪";
pub const SHEET_EUR: &str = "حوالات يورو €";

/// One currency sheet of a new workbook.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SheetSpec {
    pub name: String,
    pub currency: String,
    /// The value column is in USD (an exchange-rate column follows), like the shekel and euro
    /// sheets of the owner's file.
    pub exchange: bool,
}

impl SheetSpec {
    pub fn new(name: &str, currency: &str, exchange: bool) -> SheetSpec {
        SheetSpec { name: name.into(), currency: currency.into(), exchange }
    }
}

/// The three sheets of the owner's workbook.
pub fn default_sheets() -> Vec<SheetSpec> {
    vec![
        SheetSpec::new(SHEET_USD, "USD", false),
        SheetSpec::new(SHEET_ILS, "ILS", true),
        SheetSpec::new(SHEET_EUR, "EUR", true),
    ]
}

/// Number format of an amount in `currency` (the symbol tells the reader the sheet's currency).
pub fn money_format(currency: &str) -> Option<&'static str> {
    Some(match currency {
        "USD" => r"\$#,##0.00",
        "ILS" => "\"₪\"#,##0.00",
        "EUR" => "\"€\"#,##0.00",
        "GBP" => "\"£\"#,##0.00",
        "TRY" => "\"₺\"#,##0.00",
        _ => return None,
    })
}

fn amount_header(currency: &str) -> String {
    match currency {
        "ILS" => "المبلغ بالشيكل ₪\nAmount in ILS".into(),
        "EUR" => "المبلغ باليورو €\nAmount in EUR".into(),
        c => format!("المبلغ بـ {c}\nAmount in {c}"),
    }
}

// ===== Columns =====

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum C {
    Seq,
    Date,
    Name,
    Full,
    Value,
    Rate,
    Commission,
    Net,
    Balance,
    Kind,
    Status,
    Match,
    Notes,
    Description,
    TxnId,
    Key,
    PayerEmail,
    RecipientEmail,
    Currency,
    MessageId,
    MessageStatus,
    Exchange,
    Method,
    Network,
    PayoutRef,
    Wallet,
}

struct Col {
    c: C,
    header: String,
    width: f64,
    hidden: bool,
}

fn columns(spec: &SheetSpec) -> Vec<Col> {
    let col = |c: C, header: &str, width: f64| Col { c, header: header.into(), width, hidden: false };
    let hid = |c: C, header: &str| Col { c, header: header.into(), width: 13.0, hidden: true };
    let mut v = vec![
        col(C::Seq, "الرقم\n#", 8.0),
        col(C::Date, "التاريخ\nDate", 14.0),
        col(C::Name, "اسم المرسل\nSender Name", 26.0),
    ];
    if spec.exchange {
        v.push(Col { c: C::Full, header: amount_header(&spec.currency), width: 18.0, hidden: false });
        v.push(col(C::Value, "القيمة بالدولار $ (بعد التحويل)\nUSD Amount", 18.0));
    } else {
        v.push(col(C::Full, "المبلغ الكامل من PayPal\nFull PayPal Amount", 18.0));
        v.push(col(C::Value, "قيمة التحويل\nAmount", 18.0));
    }
    v.extend([
        col(C::Rate, "نسبة العمولة\nRate", 12.0),
        col(C::Commission, "العمولة\nCommission", 18.0),
        col(C::Net, "الصافي\nNet Amount", 16.0),
        col(C::Balance, "الرصيد\nBalance", 16.0),
        col(C::Kind, "نوع الحركة\nType", 14.0),
        col(C::Status, "حالة الحوالة\nStatus", 16.0),
        col(C::Match, "المطابقة\nMatched", 11.0),
        col(C::Notes, "ملاحظات\nNotes", 13.0),
        col(C::Description, "البيان\nDescription", 24.0),
        col(C::TxnId, "رقم المعاملة / Transaction ID", 22.0),
        hid(C::Key, "معرف الحوالة في البرنامج / Transfer key"),
        hid(C::PayerEmail, "بريد المرسل / Sender PayPal email"),
        hid(C::RecipientEmail, "بريد المستلم / Recipient email"),
        hid(C::Currency, "عملة PayPal"),
        hid(C::MessageId, "معرف الرسالة / Source message ID"),
        hid(C::MessageStatus, "الحالة في الرسالة"),
    ]);
    if spec.exchange {
        v.push(Col {
            c: C::Exchange,
            header: format!("سعر الصرف\n{} → USD", spec.currency),
            width: 13.0,
            hidden: false,
        });
    }
    v.extend([
        col(C::Method, "طريقة الدفع\nPayment Method", 16.0),
        col(C::Network, "الشبكة / المنصة\nNetwork", 17.0),
        col(C::PayoutRef, "رقم حوالة الدفعة\nPayment TxID", 26.0),
        col(C::Wallet, "عنوان المحفظة\nWallet Address", 40.0),
    ]);
    v
}

/// Column letters of one sheet, for the formulas.
struct Letters(Vec<(C, String)>);

impl Letters {
    fn new(cols: &[Col]) -> Letters {
        Letters(cols.iter().enumerate().map(|(i, c)| (c.c, super::xlsx::col_name(i as u32 + 1))).collect())
    }
    fn of(&self, c: C) -> &str {
        self.0.iter().find(|(x, _)| *x == c).map(|(_, l)| l.as_str()).expect("column")
    }
}

// ===== Texts (the owner's lists, PLAN §5) =====

pub const KINDS: [&str; 4] = ["حوالة", "دفعة", "معاملة إرسال", "رصيد مُرحّل"];
pub const STATUSES: [&str; 4] = ["مكتملة", "قيد الانتظار", "فشل", "مرجعة"];
const MATCHES: [&str; 3] = ["مطابق", "غير مطابق", "غير مراجع"];
const METHODS: [&str; 5] = ["USDT", "تحويل بنكي", "نقدي", "PayPal", "أخرى"];
const NETWORKS: [&str; 6] = ["TRC20 (TRX)", "BEP20 (BSC)", "Binance Pay", "ERC20", "بنك فلسطين", "بنك آخر"];

// ===== Formulas =====

/// Completed or refunded transfers: any type but a payout, a sent transaction or a carried
/// balance (even an empty one), like `counted` in the engine and the legacy file's totals.
fn transfers_sum(l: &Letters, sum: &str, a: &str, b: &str) -> String {
    let (j, k) = (l.of(C::Kind), l.of(C::Status));
    let r = |c: &str| format!("{c}{a}:{c}{b}");
    let (s, jr, kr) = (r(sum), r(j), r(k));
    let not_other = format!(r#"{jr},"<>دفعة",{jr},"<>معاملة إرسال",{jr},"<>رصيد مُرحّل""#);
    format!(r#"SUMIFS({s},{kr},"مكتملة",{not_other})+SUMIFS({s},{kr},"مرجعة",{not_other})"#)
}

fn row_formulas(l: &Letters, r: u32) -> (String, String, String) {
    let e = format!("{}{r}", l.of(C::Value));
    let f = format!("{}{r}", l.of(C::Rate));
    let g = format!("{}{r}", l.of(C::Commission));
    let j = format!("${}{r}", l.of(C::Kind));
    let k = format!("${}{r}", l.of(C::Status));
    let not_transfer = format!(r#"OR({j}="دفعة",{j}="معاملة إرسال",{j}="رصيد مُرحّل")"#);
    let signed = format!(r#"IF({k}="مرجعة",-ABS({e}),{e})"#);
    let commission = format!(r#"IF({e}="","",IF({not_transfer},0,{signed}*IF({f}="",$M$1,{f})))"#);
    let net = format!(
        r#"IF({e}="","",IF(OR({j}="دفعة",{j}="معاملة إرسال"),-ABS({e}),IF({j}="رصيد مُرحّل",{e},{signed}-{g})))"#
    );
    // Running balance: the last balance above (LOOKUP of a huge number = the last number in
    // the range; the header above the first row is text) plus this row when it counts.
    let h = format!("{}{r}", l.of(C::Net));
    let i = l.of(C::Balance);
    let counts = format!(r#"OR({j}="دفعة",{j}="معاملة إرسال",{j}="رصيد مُرحّل",{k}="مكتملة",{k}="مرجعة")"#);
    let balance =
        format!(r#"IF({e}="","",IFERROR(LOOKUP(9.99E+307,{i}${}:{i}{}),0)+IF({counts},{h},0))"#, FIRST_ROW - 1, r - 1);
    (commission, net, balance)
}

// ===== Formats =====

struct Fmts {
    header: Format,
    label: Format,
    total: Format,
    total_count: Format,
    remaining: Format,
    rate_file: Format,
    center: Format,
    date: Format,
    name: Format,
    usd: Format,
    full: Format,
    rate_row: Format,
    matched: Format,
    notes: Format,
    description: Format,
    txn_id: Format,
    exchange: Format,
    payout: Format,
}

fn base() -> Format {
    Format::new()
        .set_font_name("Arial")
        .set_font_size(11)
        .set_border(FormatBorder::Thin)
        .set_border_color(Color::RGB(0xB7B7B7))
        .set_align(FormatAlign::Center)
}

impl Fmts {
    fn new(currency: &str) -> Fmts {
        let usd = money_format("USD").expect("USD");
        let summary = || base().set_font_size(10).set_bold().set_align(FormatAlign::VerticalCenter).set_shrink();
        Fmts {
            header: base()
                .set_bold()
                .set_font_color(Color::White)
                .set_background_color(Color::RGB(0x1F4E78))
                .set_align(FormatAlign::VerticalCenter)
                .set_text_wrap(),
            label: Format::new()
                .set_font_name("Arial")
                .set_font_size(9)
                .set_bold()
                .set_align(FormatAlign::Left)
                .set_align(FormatAlign::VerticalCenter)
                .set_shrink(),
            total: summary().set_num_format(usd).set_background_color(Color::RGB(0xDDEBF7)),
            total_count: summary().set_num_format("0").set_background_color(Color::RGB(0xDDEBF7)),
            remaining: summary().set_num_format(usd).set_background_color(Color::RGB(0xFCE4D6)),
            rate_file: summary()
                .set_num_format("0.0%")
                .set_font_color(Color::RGB(0x0000FF))
                .set_background_color(Color::RGB(0xFFEB9C)),
            center: base(),
            date: base().set_num_format("d/m/yyyy"),
            name: base().set_text_wrap(),
            usd: base().set_num_format(usd),
            full: base().set_num_format(money_format(currency).unwrap_or(usd)),
            rate_row: base().set_num_format("0.00%"),
            matched: base().set_font_size(10).set_bold().set_align(FormatAlign::VerticalCenter),
            notes: base().set_align(FormatAlign::VerticalCenter).set_text_wrap(),
            description: base()
                .set_font_color(Color::RGB(0x222222))
                .set_background_color(Color::White)
                .set_align(FormatAlign::VerticalCenter)
                .set_text_wrap(),
            txn_id: Format::new()
                .set_font_name("Arial")
                .set_font_size(10)
                .set_bold()
                .set_font_color(Color::RGB(0x1F4E79))
                .set_align(FormatAlign::Center)
                .set_align(FormatAlign::VerticalCenter),
            exchange: base().set_num_format("0.0000"),
            payout: base()
                .set_num_format("@")
                .set_font_color(Color::RGB(0x222222))
                .set_background_color(Color::White)
                .set_align(FormatAlign::VerticalCenter),
        }
    }
}

/// Conditional colours of the owner's file: (font colour, fill, bold).
type Colours = (u32, u32, bool);

/// Conditional fills of the owner's file: (font colour, fill, bold).
fn cf_format(font: u32, fill: u32, bold: bool) -> Format {
    let f = Format::new().set_font_color(Color::RGB(font)).set_background_color(Color::RGB(fill));
    if bold {
        f.set_bold()
    } else {
        f
    }
}

// ===== The workbook =====

/// A new, empty v2 ledger: one sheet per spec, `M1` = `rate_bps`, the property `PpFeezLedger=2`.
pub fn workbook(sheets: &[SheetSpec], rate_bps: i64, title: &str) -> Result<Vec<u8>, XlsxError> {
    let mut wb = Workbook::new();
    let usd_sheets: Vec<&str> =
        sheets.iter().filter(|s| s.exchange || s.currency == "USD").map(|s| s.name.as_str()).collect();
    for (i, spec) in sheets.iter().enumerate() {
        let ws = wb.add_worksheet();
        let total_of_all = (i == 0 && usd_sheets.len() > 1 && usd_sheets.contains(&spec.name.as_str()))
            .then_some(usd_sheets.as_slice());
        sheet(ws, spec, rate_bps, total_of_all)?;
        if i == 0 {
            ws.set_active(true);
        }
    }
    let props = DocProperties::new().set_title(title).set_custom_property(PROP_LAYOUT, "2");
    wb.set_properties(&props);
    wb.save_to_buffer()
}

fn quoted(name: &str) -> String {
    format!("'{}'", name.replace('\'', "''"))
}

fn sheet(ws: &mut Worksheet, spec: &SheetSpec, rate_bps: i64, total_of_all: Option<&[&str]>) -> Result<(), XlsxError> {
    let cols = columns(spec);
    let l = Letters::new(&cols);
    let fm = Fmts::new(&spec.currency);
    let idx = |c: C| cols.iter().position(|x| x.c == c).expect("column") as u16;
    let last_col = cols.len() as u16 - 1;
    let (r0, r1) = (FIRST_ROW - 1, LAST_ROW - 1);

    ws.set_name(&spec.name)?;
    ws.set_right_to_left(true);
    ws.set_default_row_height(16.5);
    ws.set_freeze_panes(3, 0)?;
    ws.set_landscape();
    ws.set_print_fit_to_pages(1, 0);
    ws.set_repeat_rows(2, 2)?;
    for (i, c) in cols.iter().enumerate() {
        ws.set_column_width(i as u16, c.width)?;
        if c.hidden {
            ws.set_column_hidden(i as u16)?;
        }
    }

    // Rows 1–2: the totals over the whole data area.
    let (a, b) = (FIRST_ROW.to_string(), LAST_ROW.to_string());
    let rng = |c: C| format!("{0}{a}:{0}{b}", l.of(c));
    let (gross, commission, net, remaining) = ("C1", "E1", "G1", "J1");
    let (paid, sent) = ("C2", "G2");
    let carried = format!(r#"SUMIFS({},{},"رصيد مُرحّل")"#, rng(C::Net), rng(C::Kind));
    let not_other = format!(r#"{0},"<>دفعة",{0},"<>معاملة إرسال",{0},"<>رصيد مُرحّل""#, rng(C::Kind));
    ws.set_row_height(0, 19.5)?;
    ws.set_row_height(1, 19.5)?;
    let label =
        |ws: &mut Worksheet, r: u32, c: u16, t: &str| ws.write_string_with_format(r, c, t, &fm.label).map(|_| ());
    let total = |ws: &mut Worksheet, cell: &str, f: String, fmt: &Format| -> Result<(), XlsxError> {
        let (c, r) = super::xlsx::parse_ref(cell).expect("cell");
        ws.write_formula_with_format(r - 1, c as u16 - 1, Formula::new(f), fmt)?;
        Ok(())
    };
    label(ws, 0, 1, "الإجمالي قبل العمولة:")?;
    total(ws, gross, format!("{commission}+{net}"), &fm.total)?;
    label(ws, 0, 3, "العمولة:")?;
    total(ws, commission, transfers_sum(&l, l.of(C::Commission), &a, &b), &fm.total)?;
    label(ws, 0, 5, "الصافي بعد العمولة:")?;
    total(ws, net, transfers_sum(&l, l.of(C::Net), &a, &b), &fm.total)?;
    label(ws, 0, 7, "المتبقي:")?;
    total(ws, remaining, format!("{net}-{paid}-{sent}+{carried}"), &fm.remaining)?;
    label(ws, 0, 11, "نسبة العمولة:")?;
    ws.write_number_with_format(0, 12, rate_bps as f64 / 10_000.0, &fm.rate_file)?;
    label(ws, 1, 1, "الدفعات المدفوعة:")?;
    total(ws, paid, format!(r#"-SUMIFS({},{},"دفعة")"#, rng(C::Net), rng(C::Kind)), &fm.total)?;
    label(ws, 1, 3, "عدد الدفعات:")?;
    total(ws, "E2", format!(r#"COUNTIFS({},"دفعة",{},"<>")"#, rng(C::Kind), rng(C::Value)), &fm.total_count)?;
    label(ws, 1, 5, "معاملات الإرسال:")?;
    total(ws, sent, format!(r#"-SUMIFS({},{},"معاملة إرسال")"#, rng(C::Net), rng(C::Kind)), &fm.total)?;
    label(ws, 1, 7, "عدد الحوالات:")?;
    total(
        ws,
        "J2",
        format!(r#"COUNTIFS({},"مكتملة",{},"<>",{not_other})"#, rng(C::Status), rng(C::Name)),
        &fm.total_count,
    )?;
    if let Some(all) = total_of_all {
        label(ws, 1, 11, "الرصيد الكلي (كل العملات):")?;
        let parts: Vec<String> = all
            .iter()
            .map(|n| if *n == spec.name { remaining.to_string() } else { format!("{}!{remaining}", quoted(n)) })
            .collect();
        total(ws, "M2", parts.join("+"), &fm.remaining)?;
    }

    // Row 3: the headers.
    ws.set_row_height(2, 36.0)?;
    for (i, c) in cols.iter().enumerate() {
        ws.write_string_with_format(2, i as u16, &c.header, &fm.header)?;
    }

    // The template rows. Each column carries its cell format (the writer gives a new cell the
    // column's format), so a row holds only the formulas and the defaults of the owner's file:
    // a lighter file, read and written faster.
    for (i, c) in cols.iter().enumerate() {
        let fmt = match c.c {
            C::Seq | C::Kind | C::Status => &fm.center,
            C::Date => &fm.date,
            C::Name => &fm.name,
            C::Full => &fm.full,
            C::Value | C::Commission | C::Net | C::Balance => &fm.usd,
            C::Rate => &fm.rate_row,
            C::Match => &fm.matched,
            C::Notes => &fm.notes,
            C::Description => &fm.description,
            C::TxnId => &fm.txn_id,
            C::Method | C::Network | C::PayoutRef | C::Wallet => &fm.payout,
            C::Exchange => &fm.exchange,
            C::Key | C::PayerEmail | C::RecipientEmail | C::Currency | C::MessageId | C::MessageStatus => continue,
        };
        ws.set_column_format(i as u16, fmt)?;
    }
    // The rows above the table keep plain empty cells.
    for r in 0..3 {
        ws.set_row_format(r, &Format::new())?;
    }
    for r in r0..=r1 {
        let x = r + 1;
        let (commission, net, balance) = row_formulas(&l, x);
        ws.write_formula_with_format(r, idx(C::Commission), Formula::new(commission).set_result(""), &fm.usd)?;
        ws.write_formula_with_format(r, idx(C::Net), Formula::new(net).set_result(""), &fm.usd)?;
        ws.write_formula_with_format(r, idx(C::Balance), Formula::new(balance).set_result(""), &fm.usd)?;
        if spec.exchange {
            let (d, e) = (format!("{}{x}", l.of(C::Full)), format!("{}{x}", l.of(C::Value)));
            let f = format!(r#"IF(OR({d}="",{e}="",{d}=0),"",{e}/{d})"#);
            ws.write_formula_with_format(r, idx(C::Exchange), Formula::new(f).set_result(""), &fm.exchange)?;
        }
        ws.write_string_with_format(r, idx(C::Kind), KINDS[0], &fm.center)?;
        ws.write_string_with_format(r, idx(C::Status), STATUSES[0], &fm.center)?;
        ws.write_string_with_format(r, idx(C::Match), MATCHES[0], &fm.matched)?;
    }

    // Lists.
    let list = |items: &[&str]| DataValidation::new().allow_list_strings(items);
    ws.add_data_validation(r0, idx(C::Kind), r1, idx(C::Kind), &list(&KINDS)?)?;
    ws.add_data_validation(r0, idx(C::Status), r1, idx(C::Status), &list(&STATUSES)?)?;
    ws.add_data_validation(r0, idx(C::Match), r1, idx(C::Match), &list(&MATCHES)?)?;
    ws.add_data_validation(r0, idx(C::Method), r1, idx(C::Method), &list(&METHODS)?)?;
    ws.add_data_validation(r0, idx(C::Network), r1, idx(C::Network), &list(&NETWORKS)?)?;

    // Colours of the owner's file: the match cell, the type and status cells, the whole row.
    let (cn, e, j, k, m) = (l.of(C::Name), l.of(C::Value), l.of(C::Kind), l.of(C::Status), l.of(C::Match));
    let used = format!(r#"OR(${cn}{a}<>"",${e}{a}<>"")"#);
    let kind_is = |t: &str| format!(r#"AND({used},${j}{a}="{t}")"#);
    let transfer = format!(r#"${j}{a}<>"دفعة",${j}{a}<>"معاملة إرسال",${j}{a}<>"رصيد مُرحّل""#);
    let status_is = |t: &str| format!(r#"AND({used},{transfer},${k}{a}="{t}")"#);
    let matched = format!(r#"OR(${m}{a}=TRUE,${m}{a}="مطابق",${m}{a}="مراجع")"#);
    let cf = |rule: String, fmt: Format| {
        ConditionalFormatFormula::new().set_rule(rule.as_str()).set_format(fmt).set_stop_if_true(true)
    };
    ws.add_conditional_format(
        r0,
        idx(C::Match),
        r1,
        idx(C::Match),
        &cf(format!("AND({used},{transfer},NOT({matched}))"), cf_format(0xB42828, 0xF8D7DA, true)),
    )?;
    ws.add_conditional_format(
        r0,
        idx(C::Match),
        r1,
        idx(C::Match),
        &cf(format!("AND({used},{matched})"), cf_format(0x2E6B30, 0xD4EBD4, true)),
    )?;
    // (rule, cell colours, row colours)
    let rules: [(String, Colours, Colours); 7] = [
        (kind_is("دفعة"), (0x1F5F99, 0xD3E8F8, true), (0x1F5F99, 0xE8F3FB, true)),
        (kind_is("معاملة إرسال"), (0x5B3F8C, 0xE2D8F2, true), (0x5B3F8C, 0xF0EBF8, true)),
        (kind_is("رصيد مُرحّل"), (0x404040, 0xE3E3E3, true), (0x404040, 0xF2F2F2, true)),
        (status_is("مرجعة"), (0xB4531A, 0xF7DCC8, true), (0xB4531A, 0xFBEDE3, false)),
        (status_is("فشل"), (0xB42828, 0xF5D0D0, true), (0xB42828, 0xFBE9E9, false)),
        (status_is("قيد الانتظار"), (0x8A6D00, 0xFCECB0, true), (0x8A6D00, 0xFFF7DB, false)),
        (status_is("مكتملة"), (0x2E6B30, 0xD4EBD4, true), (0x2E6B30, 0xEAF5EA, false)),
    ];
    for (i, (rule, cell, _)) in rules.iter().enumerate() {
        // The type colours go on the type cell, the status colours on the status cell.
        let c = if i < 3 { idx(C::Kind) } else { idx(C::Status) };
        ws.add_conditional_format(r0, c, r1, c, &cf(rule.clone(), cf_format(cell.0, cell.1, cell.2)))?;
    }
    for (rule, _, row) in &rules {
        ws.add_conditional_format(r0, 0, r1, last_col, &cf(rule.clone(), cf_format(row.0, row.1, row.2)))?;
    }
    Ok(())
}
