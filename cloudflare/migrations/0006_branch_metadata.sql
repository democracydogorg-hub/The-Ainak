-- Additive metadata only: preserves all existing branches and transaction rows.
-- Existing branches are retained. Unknown historical creation dates/creators stay blank;
-- never substitute updated_at or a migration timestamp for an actual creation date.
ALTER TABLE shops ADD COLUMN created_at TEXT NOT NULL DEFAULT '';
ALTER TABLE shops ADD COLUMN created_by TEXT NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS idx_shops_created_by ON shops(created_by, active);

-- Reuse the existing key/value settings table; do not add a duplicate settings table.
INSERT OR IGNORE INTO app_settings(key,value,updated_at,updated_by)
VALUES (
 'whatsapp_message_template',
 'Namaste {{CUSTOMER_NAME}},

Thank you for visiting {{BUSINESS_NAME}}.

Please find attached your bill (Invoice No: {{INVOICE_NUMBER}}).

Bill Amount: ₹{{TOTAL_AMOUNT}}

Date: {{BILL_DATE}}

For any assistance, please contact us.

Thank you for your trust!

{{BUSINESS_NAME}}',
 strftime('%Y-%m-%dT%H:%M:%fZ','now'),
 'migration'
);
