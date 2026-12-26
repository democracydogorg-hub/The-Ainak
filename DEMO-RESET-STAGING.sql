-- STAGING ONLY. Destructive reset for the isolated the-ainak-staging D1 database.
-- Use only after client testing and before any real data is imported.
-- Keeps the six branch records and the owner login; clears operational/test data and demo catalogue.
DELETE FROM stock_quarantine;
DELETE FROM stock_return_items;
DELETE FROM stock_return_requests;
DELETE FROM sale_events;
DELETE FROM sessions;
DELETE FROM sale_items;
DELETE FROM payments;
DELETE FROM prescriptions;
DELETE FROM sales;
DELETE FROM purchase_items;
DELETE FROM purchases;
DELETE FROM transfer_items;
DELETE FROM transfers;
DELETE FROM expenses;
DELETE FROM customers;
DELETE FROM suppliers;
DELETE FROM devices;
DELETE FROM sync_batches;
DELETE FROM audit_log;
DELETE FROM stock WHERE product_id IN (SELECT id FROM products WHERE sku LIKE 'DEMO-%');
DELETE FROM products WHERE sku LIKE 'DEMO-%';
