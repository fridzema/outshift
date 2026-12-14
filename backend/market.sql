-- Migration 6: listing time for chronological market search; existing listings keep the migration time.
ALTER TABLE listings ADD COLUMN listed_at timestamptz NOT NULL DEFAULT now();
CREATE INDEX market_price ON listings(price,id) WHERE status='open';
CREATE INDEX market_new ON listings(listed_at DESC,id DESC) WHERE status='open';
CREATE INDEX ledger_time ON transfers(time DESC,id DESC);
