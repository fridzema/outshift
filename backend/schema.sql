CREATE TABLE IF NOT EXISTS players(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text UNIQUE NOT NULL, hash text NOT NULL,
 balance bigint NOT NULL DEFAULT 0 CHECK(balance BETWEEN 0 AND 9000000000000),
 xp int NOT NULL DEFAULT 0 CHECK(xp>=0), materials int NOT NULL DEFAULT 0 CHECK(materials>=0));
CREATE UNIQUE INDEX IF NOT EXISTS player_names ON players(lower(name));
CREATE TABLE IF NOT EXISTS sessions(
 digest text PRIMARY KEY, player uuid NOT NULL REFERENCES players, native boolean NOT NULL, expires timestamptz NOT NULL);
CREATE TABLE IF NOT EXISTS receipts(
 player uuid REFERENCES players, key uuid, request jsonb NOT NULL, PRIMARY KEY(player,key));
CREATE TABLE IF NOT EXISTS transfers(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), payer uuid REFERENCES players, payee uuid REFERENCES players,
 amount int NOT NULL CHECK(amount>0), memo text NOT NULL, time timestamptz NOT NULL DEFAULT now(),
 CHECK(payer IS DISTINCT FROM payee));
CREATE OR REPLACE VIEW entries AS
 SELECT id,payer AS player,-amount AS amount,memo,time FROM transfers UNION ALL
 SELECT id,payee,amount,memo,time FROM transfers;
CREATE TABLE IF NOT EXISTS assets(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner uuid NOT NULL REFERENCES players,
 kind text NOT NULL CHECK(kind IN ('vehicle','component')), model text NOT NULL,
 hp int DEFAULT 100 CHECK(hp BETWEEN 0 AND 100),km int DEFAULT 0 CHECK(km>=0),
 slot text, vehicle uuid, history text[] NOT NULL, UNIQUE(id,owner),
 FOREIGN KEY(vehicle,owner) REFERENCES assets(id,owner) DEFERRABLE INITIALLY DEFERRED,
 UNIQUE(vehicle,slot), CHECK((kind='vehicle' AND slot IS NULL AND vehicle IS NULL) OR
 (kind='component' AND slot IS NOT NULL AND slot IN ('engine','gearbox','tires'))));
CREATE TABLE IF NOT EXISTS listings(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), seller uuid NOT NULL REFERENCES players,
 asset uuid REFERENCES assets,price int NOT NULL CHECK(price BETWEEN 1 AND 10000000),
 status text DEFAULT 'open' NOT NULL CHECK(status IN ('open','sold','cancelled')),buyer uuid REFERENCES players,
 CHECK((status='sold')=(buyer IS NOT NULL)), CHECK(seller<>buyer));
CREATE UNIQUE INDEX IF NOT EXISTS reserved ON listings(asset) WHERE status='open';
CREATE INDEX IF NOT EXISTS garages ON assets(owner);
ALTER TABLE assets ADD COLUMN IF NOT EXISTS consumed boolean NOT NULL DEFAULT false;
