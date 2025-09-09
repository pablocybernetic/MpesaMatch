PRAGMA journal_mode=WAL;

CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT
);

CREATE TABLE IF NOT EXISTS payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  mpesa_ref TEXT UNIQUE,
  amount REAL,
  payer_phone TEXT,
  payer_name TEXT,
  tx_time TEXT,
  raw_json TEXT
);
CREATE INDEX IF NOT EXISTS idx_payments_ref ON payments(mpesa_ref);
CREATE INDEX IF NOT EXISTS idx_payments_phone ON payments(payer_phone);

CREATE TABLE IF NOT EXISTS orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source TEXT,
  order_no TEXT,
  customer_phone TEXT,
  amount_due REAL,
  order_time TEXT,
  raw_json TEXT
);
CREATE INDEX IF NOT EXISTS idx_orders_no ON orders(order_no);
CREATE INDEX IF NOT EXISTS idx_orders_phone ON orders(customer_phone);

CREATE TABLE IF NOT EXISTS matches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  payment_id INTEGER REFERENCES payments(id),
  order_id INTEGER REFERENCES orders(id),
  confidence INTEGER,
  rule_used TEXT,
  created_at TEXT DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_matches_pay ON matches(payment_id);
CREATE INDEX IF NOT EXISTS idx_matches_ord ON matches(order_id);