-- Migration 9: contracts for any material or a component model, with creator-chosen quantity and price within limits.
ALTER TABLE alloy_orders DROP CONSTRAINT alloy_orders_price_check, DROP CONSTRAINT alloy_orders_quantity_check;
ALTER TABLE alloy_orders ADD COLUMN item text NOT NULL DEFAULT 'alloy'
 CHECK(item IN ('alloy','steel','rubber','electronics','close6','tour6','rs','sport','slide','road','factory','stock6'));
ALTER TABLE alloy_orders ADD CONSTRAINT contract_terms CHECK(price BETWEEN 100 AND 1000000 AND quantity BETWEEN 1 AND 20
 AND (item IN ('alloy','steel','rubber','electronics') OR quantity=1));
DROP INDEX one_request;
