-- Central invoice footer contacts editable by the owner in staging.
CREATE TABLE IF NOT EXISTS app_settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL DEFAULT '',
  updated_at TEXT NOT NULL,
  updated_by TEXT NOT NULL DEFAULT ''
);
INSERT OR IGNORE INTO app_settings(key, value, updated_at, updated_by)
VALUES ('invoice_website', 'https://theainak.in', strftime('%Y-%m-%dT%H:%M:%fZ','now'), 'migration');
