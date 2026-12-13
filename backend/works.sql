CREATE TABLE production_jobs (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 owner uuid NOT NULL REFERENCES players,
 started_at timestamptz NOT NULL DEFAULT now(),
 ready_at timestamptz NOT NULL DEFAULT now()+interval '3 seconds',
 output uuid UNIQUE REFERENCES assets,
 CHECK(ready_at>=started_at)
);
CREATE UNIQUE INDEX one_press ON production_jobs(owner) WHERE output IS NULL;
CREATE INDEX press_history ON production_jobs(owner,started_at DESC);

CREATE TABLE alloy_orders (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 owner uuid NOT NULL REFERENCES players,
 contractor uuid REFERENCES players,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','accepted','cancelled','delivered')),
 created_at timestamptz NOT NULL DEFAULT now(),
 deadline timestamptz NOT NULL DEFAULT now()+interval '24 hours',
 settled_at timestamptz,
 price int NOT NULL DEFAULT 3500 CHECK(price=3500),
 quantity int NOT NULL DEFAULT 2 CHECK(quantity=2),
 CHECK(owner<>contractor),
 CHECK((status IN ('accepted','delivered'))=(contractor IS NOT NULL)),
 CHECK((status IN ('cancelled','delivered'))=(settled_at IS NOT NULL))
);
CREATE INDEX order_board ON alloy_orders(status,created_at DESC);
CREATE UNIQUE INDEX one_request ON alloy_orders(owner) WHERE settled_at IS NULL;
ALTER TABLE players ADD COLUMN revision bigint NOT NULL DEFAULT 0;
ALTER TABLE receipts ADD COLUMN revision bigint, ADD COLUMN settled timestamptz;
CREATE TABLE crews(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name text NOT NULL, founder uuid UNIQUE REFERENCES players NOT NULL);
CREATE UNIQUE INDEX crew_names ON crews(lower(name));
CREATE TABLE membership(player uuid PRIMARY KEY REFERENCES players,crew uuid NOT NULL REFERENCES crews);
CREATE TABLE showcases(player uuid PRIMARY KEY REFERENCES players,vehicle uuid REFERENCES assets);
CREATE INDEX ledger_out ON transfers(payer,time DESC);
CREATE INDEX ledger_in ON transfers(payee,time DESC);
