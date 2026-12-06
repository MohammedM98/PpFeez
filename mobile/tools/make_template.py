"""Make the bundled empty ledger template from the owner's real workbook.

    python3 -I mobile/tools/make_template.py REAL.xlsx mobile/app/assets/templates/ledger_template.xlsx

Edits the XML in place (no spreadsheet library), so styles, conditional formats, lists,
hidden columns and formulas stay exactly as the owner made them. Removes every value in
the data rows, every cached formula result, and every shared string no cell still uses.
The real workbook is never committed (SPEC-MOBILE §6.9, §11).
"""
import re
import sys
import zipfile

CURRENCY_SHEETS = {"xl/worksheets/sheet1.xml", "xl/worksheets/sheet2.xml", "xl/worksheets/sheet3.xml"}
PAYOUTS_SHEET = "xl/worksheets/sheet4.xml"
DATA_ROWS = {**{s: range(4, 403) for s in CURRENCY_SHEETS}, PAYOUTS_SHEET: range(2, 202)}
DEFAULTS = {"J": "مكتملة", "K": "مطابق"}  # what the owner's empty rows carry

CELL = re.compile(r'<c r="([A-Z]+)(\d+)"([^>]*?)(?:/>|>(.*?)</c>)', re.S)
SI = re.compile(r"<si>.*?</si>", re.S)


def strip_attr(attrs, name):
    return re.sub(r'\s%s="[^"]*"' % name, "", attrs)


def clean_sheet(xml, part, sst, used):
    rows = DATA_ROWS.get(part, range(0))

    def cell(m):
        col, row, attrs, body = m.group(1), int(m.group(2)), m.group(3), m.group(4) or ""
        ref = f'<c r="{col}{row}"'
        f = re.search(r"<f[^>]*/>|<f[^>]*>.*?</f>", body, re.S)
        if f:  # keep the formula, drop its cached result (it came from the data)
            return f'{ref}{strip_attr(attrs, "t")}>{f.group(0)}</c>'
        if row in rows:
            if part in CURRENCY_SHEETS and col == "I":
                return f'{ref}{strip_attr(attrs, "t")} t="b"><v>0</v></c>'
            if part in CURRENCY_SHEETS and col in DEFAULTS:
                used.add(sst.index(f"<si><t>{DEFAULTS[col]}</t></si>"))
                return f'{ref}{strip_attr(attrs, "t")} t="s"><v>{sst.index(f"<si><t>{DEFAULTS[col]}</t></si>")}</v></c>'
            return f"{ref}{strip_attr(attrs, 't')}/>"
        if 't="s"' in attrs:
            used.add(int(re.search(r"<v>(\d+)</v>", body).group(1)))
        return m.group(0)

    return CELL.sub(cell, xml)


def main(src, dst):
    zin = zipfile.ZipFile(src)
    parts = {i.filename: zin.read(i.filename) for i in zin.infolist()}
    sst_xml = parts["xl/sharedStrings.xml"].decode()
    sst = SI.findall(sst_xml)
    used = set()
    sheets = {}
    for part in [p for p in parts if p.startswith("xl/worksheets/sheet")]:
        sheets[part] = clean_sheet(parts[part].decode(), part, sst, used)

    # Rebuild shared strings with only the strings still used, and renumber the cells.
    keep = sorted(used)
    new_index = {old: new for new, old in enumerate(keep)}
    for part, xml in sheets.items():
        xml = re.sub(
            r'(<c r="[A-Z]+\d+"[^>]*t="s"[^>]*><v>)(\d+)(</v>)',
            lambda m: f"{m.group(1)}{new_index[int(m.group(2))]}{m.group(3)}",
            xml,
        )
        parts[part] = xml.encode()
    head = sst_xml[: sst_xml.index("<si>")]
    head = re.sub(r'count="\d+" uniqueCount="\d+"', f'count="{len(keep)}" uniqueCount="{len(keep)}"', head)
    parts["xl/sharedStrings.xml"] = (head + "".join(sst[i] for i in keep) + "</sst>").encode()

    # The owner's folder path and computer name.
    wb = parts["xl/workbook.xml"].decode()
    parts["xl/workbook.xml"] = re.sub(r"<mc:AlternateContent.*?</mc:AlternateContent>", "", wb, flags=re.S).encode()
    core = parts["docProps/core.xml"].decode()
    parts["docProps/core.xml"] = re.sub(r"<cp:lastModifiedBy>.*?</cp:lastModifiedBy>", "<cp:lastModifiedBy>PpFeez</cp:lastModifiedBy>", core).encode()

    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as zout:
        for info in zin.infolist():
            zout.writestr(info, parts[info.filename])


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
