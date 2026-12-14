-- Migration 7: escrow legs reference their order, so liability is a query rather than memo parsing.
ALTER TABLE transfers ADD COLUMN escrow uuid REFERENCES alloy_orders;
UPDATE transfers t SET escrow=o.id FROM alloy_orders o
 WHERE t.memo IN ('Escrow '||o.id,'Fulfilled '||o.id,'Refund '||o.id);
ALTER TABLE transfers ADD CONSTRAINT escrow_leg CHECK(escrow IS NULL OR (payer IS NULL)<>(payee IS NULL));
CREATE INDEX escrow_legs ON transfers(escrow) WHERE escrow IS NOT NULL;
-- Held = paid in by the creator minus paid out to a contractor or refunded. Must equal price while open, 0 once settled.
CREATE VIEW escrow_held AS
 SELECT o.id,o.status,o.price,o.settled_at,coalesce(sum(CASE WHEN t.payee IS NULL THEN t.amount ELSE -t.amount END),0)::int AS held
 FROM alloy_orders o LEFT JOIN transfers t ON t.escrow=o.id GROUP BY o.id;
