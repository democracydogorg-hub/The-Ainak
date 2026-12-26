-- Additive D1 schema for Ainak workflows not present in the initial staging baseline.
-- Safe to apply to the current staged schema (0001_init.sql) and local baseline.
-- The original staged shops table omitted contact/invoice fields required by settings and receipts.
ALTER TABLE shops ADD COLUMN phone TEXT DEFAULT '';
ALTER TABLE shops ADD COLUMN gstin TEXT DEFAULT '';
ALTER TABLE shops ADD COLUMN upi_id TEXT DEFAULT '';
ALTER TABLE shops ADD COLUMN footer_note TEXT DEFAULT 'Goods returnable with bill within 7 days.';
-- All new tables use IF NOT EXISTS; the migration itself is recorded once by Wrangler.
CREATE TABLE IF NOT EXISTS devices (
  id TEXT PRIMARY KEY,
  shop_id INTEGER REFERENCES shops(id),
  label TEXT DEFAULT '',
  platform TEXT DEFAULT '',
  app_version TEXT DEFAULT '',
  last_seen TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  contact_person TEXT DEFAULT '',
  phone TEXT DEFAULT '',
  email TEXT DEFAULT '',
  gstin TEXT DEFAULT '',
  address TEXT DEFAULT '',
  notes TEXT DEFAULT '',
  active INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS customers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  shop_id INTEGER REFERENCES shops(id),
  name TEXT NOT NULL,
  phone TEXT DEFAULT '',
  gstin TEXT DEFAULT '',
  address TEXT DEFAULT '',
  updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sale_events (
  uuid TEXT PRIMARY KEY,
  sale_id INTEGER NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS purchases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  shop_id INTEGER NOT NULL REFERENCES shops(id),
  supplier_id INTEGER REFERENCES suppliers(id),
  supplier TEXT NOT NULL,
  bill_no TEXT DEFAULT '',
  bill_date TEXT NOT NULL,
  total_paise INTEGER NOT NULL DEFAULT 0,
  paid_paise INTEGER NOT NULL DEFAULT 0,
  photo TEXT DEFAULT '',
  created_by TEXT DEFAULT '',
  device_id TEXT,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS purchase_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  purchase_id INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  qty INTEGER NOT NULL,
  rate_paise INTEGER NOT NULL,
  gst_pct REAL NOT NULL DEFAULT 0,
  line_paise INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS transfers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  from_shop INTEGER NOT NULL REFERENCES shops(id),
  to_shop INTEGER NOT NULL REFERENCES shops(id),
  transfer_date TEXT NOT NULL,
  note TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'received',
  created_by TEXT DEFAULT '',
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS transfer_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transfer_id INTEGER NOT NULL REFERENCES transfers(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  qty INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS expenses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  shop_id INTEGER NOT NULL REFERENCES shops(id),
  head TEXT NOT NULL,
  amount_paise INTEGER NOT NULL,
  pay_date TEXT NOT NULL,
  mode TEXT DEFAULT 'Cash',
  note TEXT DEFAULT '',
  created_by TEXT DEFAULT '',
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS prescriptions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  shop_id INTEGER NOT NULL REFERENCES shops(id),
  customer_id INTEGER REFERENCES customers(id),
  sale_id INTEGER REFERENCES sales(id),
  rx_no TEXT NOT NULL,
  rx_date TEXT NOT NULL,
  doctor TEXT DEFAULT '',
  values_json TEXT NOT NULL DEFAULT '{}',
  created_by TEXT DEFAULT '',
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_purchase_date ON purchases(bill_date);
CREATE INDEX IF NOT EXISTS idx_transfer_date ON transfers(transfer_date);
CREATE INDEX IF NOT EXISTS idx_expense_shop_date ON expenses(shop_id,pay_date);
CREATE INDEX IF NOT EXISTS idx_device_seen ON devices(last_seen);
CREATE INDEX IF NOT EXISTS idx_prescription_shop_date ON prescriptions(shop_id,rx_date);
