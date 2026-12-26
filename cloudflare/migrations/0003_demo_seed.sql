-- Clearly synthetic staging-only catalogue and opening stock for client acceptance testing.
-- Never include this migration in a production deployment.
INSERT OR IGNORE INTO products
  (sku,name,category,brand,cost_paise,mrp_paise,gst_pct,low_stock,active,updated_at,sync_uuid)
VALUES
  ('DEMO-FRAME-001','DEMO ONLY - Classic Optical Frame','Frames','DEMO',45000,119900,12,5,1,'2026-12-17T00:00:00Z','demo-frame-001'),
  ('DEMO-SUN-001','DEMO ONLY - Everyday Sunglasses','Sunglasses','DEMO',60000,159900,12,4,1,'2026-12-17T00:00:00Z','demo-sun-001'),
  ('DEMO-LENS-001','DEMO ONLY - Single Vision Lens Pair','Lenses','DEMO',30000,89900,12,3,1,'2026-12-17T00:00:00Z','demo-lens-001');
INSERT INTO stock(shop_id,product_id,qty,updated_at)
SELECT s.id,p.id,20,'2026-12-17T00:00:00Z'
FROM shops s CROSS JOIN products p
WHERE s.active=1 AND p.sku IN ('DEMO-FRAME-001','DEMO-SUN-001','DEMO-LENS-001')
ON CONFLICT(shop_id,product_id) DO UPDATE SET qty=excluded.qty,updated_at=excluded.updated_at;
