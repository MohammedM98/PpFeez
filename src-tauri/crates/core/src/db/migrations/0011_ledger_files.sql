-- SPEC 6.8.7 / PLAN-excel-ledger: Excel ledger files registered in PpFeez (the file itself is the
-- source of truth) and a mirror of which PayPal ids are in which file, refreshed after every read
-- and every successful write (badges and the "not sent to this ledger" filter).
CREATE TABLE ledger_files (
  id              INTEGER PRIMARY KEY,
  path            TEXT NOT NULL UNIQUE,
  label           TEXT NOT NULL,
  customer_id     INTEGER REFERENCES customers(id),
  is_default      INTEGER NOT NULL DEFAULT 0,
  layout          TEXT,
  commission_bps  INTEGER,
  row_count       INTEGER NOT NULL DEFAULT 0,
  created_at      TEXT NOT NULL,
  updated_at      TEXT
);

CREATE TABLE ledger_file_rows (
  file_id        INTEGER NOT NULL REFERENCES ledger_files(id) ON DELETE CASCADE,
  paypal_txn_id  TEXT NOT NULL,
  sheet          TEXT NOT NULL,
  seq            INTEGER,
  PRIMARY KEY (file_id, paypal_txn_id)
);

CREATE INDEX ledger_file_rows_txn ON ledger_file_rows (paypal_txn_id);
