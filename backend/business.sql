-- Migration 12: player-owned workshops that service customers' cars for escrowed fees.
CREATE TABLE businesses(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL, owner uuid NOT NULL UNIQUE REFERENCES players,
 bays int NOT NULL DEFAULT 2 CHECK(bays BETWEEN 2 AND 4), reputation int NOT NULL DEFAULT 0 CHECK(reputation>=0), created_at timestamptz NOT NULL DEFAULT now());
CREATE UNIQUE INDEX business_names ON businesses(lower(name));
CREATE TABLE business_staff(business uuid REFERENCES businesses ON DELETE CASCADE, player uuid UNIQUE REFERENCES players, PRIMARY KEY(business,player));
CREATE TABLE service_orders(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), business uuid NOT NULL REFERENCES businesses, customer uuid NOT NULL REFERENCES players,
 vehicle uuid NOT NULL REFERENCES assets, fee int NOT NULL CHECK(fee BETWEEN 1000 AND 1000000), bound int NOT NULL DEFAULT 0 CHECK(bound BETWEEN 0 AND fee),
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','done','cancelled')), mechanic uuid REFERENCES players,
 created_at timestamptz NOT NULL DEFAULT now(), settled_at timestamptz, detail jsonb NOT NULL DEFAULT '{}',
 CHECK((status='open')=(settled_at IS NULL)));
CREATE UNIQUE INDEX one_service_per_car ON service_orders(vehicle) WHERE status='open';
CREATE INDEX service_queue ON service_orders(business,status,created_at);
ALTER TABLE transfers ADD COLUMN service uuid REFERENCES service_orders;
CREATE VIEW service_held AS
 SELECT o.id,o.status,o.fee,coalesce(sum(CASE WHEN t.payee IS NULL THEN t.amount ELSE -t.amount END),0)::int AS held
 FROM service_orders o LEFT JOIN transfers t ON t.service=o.id GROUP BY o.id;
