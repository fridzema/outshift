-- Migration 13: single-use, short-lived room admission tickets. Only the digest is stored.
CREATE TABLE room_tickets(digest text PRIMARY KEY, player uuid NOT NULL REFERENCES players, room text NOT NULL CHECK(room IN ('harbor')),
 vehicle uuid REFERENCES assets, expires timestamptz NOT NULL, used_at timestamptz);
CREATE INDEX ticket_expiry ON room_tickets(expires);
