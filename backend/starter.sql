-- Migration 3: starter grant provenance. Bound value can be used by its owner but cannot reach another account.
ALTER TABLE players ADD COLUMN bound bigint NOT NULL DEFAULT 0 CHECK(bound>=0),
 ADD COLUMN bound_materials int NOT NULL DEFAULT 0 CHECK(bound_materials>=0),
 ADD COLUMN created_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE players ADD CONSTRAINT bound_within CHECK(bound<=balance AND bound_materials<=materials);
ALTER TABLE assets ADD COLUMN bound boolean NOT NULL DEFAULT false;
ALTER TABLE production_jobs ADD COLUMN bound boolean NOT NULL DEFAULT false;
ALTER TABLE alloy_orders ADD COLUMN bound int NOT NULL DEFAULT 0 CHECK(bound BETWEEN 0 AND price);
