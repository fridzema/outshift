-- Migration 5: crew roles, invitations, succession and permanent contribution events.
ALTER TABLE membership ADD COLUMN role text NOT NULL DEFAULT 'member' CHECK(role IN ('owner','officer','member'));
UPDATE membership m SET role='owner' FROM crews c WHERE c.id=m.crew AND c.founder=m.player;
CREATE UNIQUE INDEX one_owner ON membership(crew) WHERE role='owner';
ALTER TABLE crews ADD COLUMN open boolean NOT NULL DEFAULT true;
ALTER TABLE crews ALTER COLUMN founder DROP NOT NULL;
ALTER TABLE crews DROP CONSTRAINT crews_founder_key;
CREATE TABLE invites(crew uuid REFERENCES crews ON DELETE CASCADE, player uuid REFERENCES players, by uuid REFERENCES players NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(crew,player));
-- Audit and contributions are append-only; points belong to the crew at the time of the event.
CREATE TABLE crew_events(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), crew uuid NOT NULL REFERENCES crews ON DELETE CASCADE,
 actor uuid REFERENCES players, subject uuid REFERENCES players, kind text NOT NULL, points int NOT NULL DEFAULT 0 CHECK(points>=0),
 time timestamptz NOT NULL DEFAULT now());
CREATE INDEX crew_log ON crew_events(crew,time DESC,id);
INSERT INTO crew_events(crew,actor,kind,points)
 SELECT m.crew,m.player,'carried over',(SELECT count(*) FROM production_jobs WHERE owner=m.player AND output IS NOT NULL)+
 (SELECT count(*) FROM alloy_orders WHERE contractor=m.player AND status='delivered') FROM membership m;
