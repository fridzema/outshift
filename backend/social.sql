-- Migration 11: profiles, privacy, friendships, blocks and reports.
ALTER TABLE players ADD COLUMN bio text NOT NULL DEFAULT '' CHECK(length(bio)<=160),
 ADD COLUMN avatar text NOT NULL DEFAULT 'gauge' CHECK(avatar IN ('gauge','piston','wrench','tire','flag','bolt')),
 ADD COLUMN discoverable boolean NOT NULL DEFAULT true;
CREATE TABLE friendships(a uuid REFERENCES players, b uuid REFERENCES players, requester uuid NOT NULL REFERENCES players,
 accepted boolean NOT NULL DEFAULT false, since timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(a,b), CHECK(a<b), CHECK(requester IN (a,b)));
CREATE INDEX friends_b ON friendships(b);
CREATE TABLE blocks(blocker uuid REFERENCES players, blocked uuid REFERENCES players, since timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(blocker,blocked), CHECK(blocker<>blocked));
CREATE INDEX blocked_by ON blocks(blocked);
CREATE TABLE reports(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reporter uuid NOT NULL REFERENCES players, subject uuid NOT NULL REFERENCES players,
 reason text NOT NULL CHECK(reason IN ('name','spam','harassment','cheating','other')), note text NOT NULL DEFAULT '' CHECK(length(note)<=200),
 created_at timestamptz NOT NULL DEFAULT now(), CHECK(reporter<>subject));
CREATE UNIQUE INDEX one_open_report ON reports(reporter,subject,reason);
