-- Migration 10: structured provenance written by trigger for every asset change, and a condition-based estimate.
CREATE TABLE asset_events(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), asset uuid NOT NULL REFERENCES assets,
 kind text NOT NULL CHECK(kind IN ('created','transferred','installed','removed','repaired','restored','refurbished','consumed')),
 op text, actor uuid REFERENCES players, owner uuid REFERENCES players, detail jsonb NOT NULL DEFAULT '{}', time timestamptz NOT NULL DEFAULT now());
CREATE INDEX provenance ON asset_events(asset,time DESC,id DESC);
-- Commands set outshift.op and outshift.actor with set_config(...,true), scoped to their transaction.
CREATE FUNCTION record_asset() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE o text:=nullif(current_setting('outshift.op',true),''); a uuid:=nullif(current_setting('outshift.actor',true),'')::uuid;
BEGIN
 IF TG_OP='INSERT' THEN
  INSERT INTO asset_events(asset,kind,op,actor,owner,detail) VALUES(NEW.id,'created',o,a,NEW.owner,jsonb_build_object('hp',NEW.hp,'km',NEW.km,'vehicle',NEW.vehicle));
  RETURN NEW;
 END IF;
 IF NEW.owner<>OLD.owner THEN INSERT INTO asset_events(asset,kind,op,actor,owner,detail) VALUES(NEW.id,'transferred',o,a,NEW.owner,jsonb_build_object('from',OLD.owner)); END IF;
 IF NEW.vehicle IS DISTINCT FROM OLD.vehicle THEN
  IF OLD.vehicle IS NOT NULL THEN INSERT INTO asset_events(asset,kind,op,actor,owner,detail) VALUES(NEW.id,'removed',o,a,NEW.owner,jsonb_build_object('vehicle',OLD.vehicle)); END IF;
  IF NEW.vehicle IS NOT NULL THEN INSERT INTO asset_events(asset,kind,op,actor,owner,detail) VALUES(NEW.id,'installed',o,a,NEW.owner,jsonb_build_object('vehicle',NEW.vehicle)); END IF;
 END IF;
 IF NEW.hp>OLD.hp THEN INSERT INTO asset_events(asset,kind,op,actor,owner,detail)
  VALUES(NEW.id,CASE WHEN o='restore' THEN 'restored' WHEN NEW.hp-OLD.hp<20 THEN 'repaired' ELSE 'refurbished' END,o,a,NEW.owner,jsonb_build_object('from',OLD.hp,'to',NEW.hp)); END IF;
 IF NEW.consumed AND NOT OLD.consumed THEN INSERT INTO asset_events(asset,kind,op,actor,owner) VALUES(NEW.id,'consumed',o,a,NEW.owner); END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER provenance AFTER INSERT OR UPDATE ON assets FOR EACH ROW EXECUTE FUNCTION record_asset();
-- Estimate: catalog base scaled by condition (25% floor) and mileage (40% floor). Vehicles add their installed parts.
CREATE FUNCTION estimate(model text,hp int,km int) RETURNS int LANGUAGE sql STABLE AS $$
 SELECT coalesce((SELECT round(base*(0.25+0.75*hp/100.0)*greatest(0.4,1-km/400000.0))::int FROM supply WHERE supply.model=$1),0) $$;
