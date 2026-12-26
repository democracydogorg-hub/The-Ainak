-- Branch -> HO return workflow. Requests reserve/dispatch stock by reducing the branch's available quantity.
-- HO owner reviews each line and chooses saleable, quarantine, or write-off disposition.
CREATE TABLE IF NOT EXISTS stock_return_requests (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uuid TEXT NOT NULL UNIQUE,
  from_shop INTEGER NOT NULL REFERENCES shops(id),
  status TEXT NOT NULL DEFAULT 'in_transit' CHECK(status IN ('in_transit','processing','received')),
  requested_by TEXT NOT NULL,
  created_at TEXT NOT NULL,
  received_by TEXT DEFAULT '',
  received_at TEXT DEFAULT '',
  note TEXT DEFAULT ''
);
CREATE TABLE IF NOT EXISTS stock_return_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  request_id INTEGER NOT NULL REFERENCES stock_return_requests(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  requested_qty INTEGER NOT NULL CHECK(requested_qty > 0),
  condition TEXT NOT NULL CHECK(condition IN ('saleable','defective','old')),
  accepted_qty INTEGER NOT NULL DEFAULT 0 CHECK(accepted_qty >= 0),
  disposition TEXT NOT NULL DEFAULT 'quarantine' CHECK(disposition IN ('saleable','quarantine','writeoff')),
  note TEXT DEFAULT ''
);
CREATE TABLE IF NOT EXISTS stock_quarantine (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  request_id INTEGER NOT NULL REFERENCES stock_return_requests(id),
  return_item_id INTEGER NOT NULL REFERENCES stock_return_items(id),
  product_id INTEGER NOT NULL REFERENCES products(id),
  source_shop INTEGER NOT NULL REFERENCES shops(id),
  qty INTEGER NOT NULL CHECK(qty > 0),
  condition TEXT NOT NULL CHECK(condition IN ('saleable','defective','old')),
  note TEXT DEFAULT '',
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_stock_return_status ON stock_return_requests(status,created_at);
CREATE INDEX IF NOT EXISTS idx_stock_return_items_request ON stock_return_items(request_id);
CREATE INDEX IF NOT EXISTS idx_stock_quarantine_product ON stock_quarantine(product_id,created_at);
-- Defense in depth: neither checkout, transfer nor return may drive a physical branch count below zero.
CREATE TRIGGER IF NOT EXISTS stock_qty_no_negative
BEFORE UPDATE OF qty ON stock
WHEN NEW.qty < 0
BEGIN
  SELECT RAISE(ABORT,'stock quantity cannot be negative');
END;
