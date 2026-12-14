-- Migration 4: finite NPC supply replenished on server time. One row per model; purchases lock only that row.
CREATE TABLE supply(
 model text PRIMARY KEY, base int NOT NULL CHECK(base>0), stock int NOT NULL CHECK(stock>=0),
 cap int NOT NULL CHECK(cap>0 AND stock<=cap), per_hour int NOT NULL CHECK(per_hour>0),
 updated_at timestamptz NOT NULL DEFAULT now(), sold bigint NOT NULL DEFAULT 0);
INSERT INTO supply(model,base,stock,cap,per_hour) VALUES
 ('alloy',1000,2000,2000,600),('vela',50000,8,8,2),('atlas',70000,5,5,1),('kestrel',80000,3,3,1),
 ('factory',12000,24,24,6),('rs',22000,6,6,1),('stock6',8000,24,24,6),('close6',15000,10,10,2),('tour6',11000,12,12,3),
 ('road',4000,60,60,20),('sport',8000,30,30,8),('slide',7000,30,30,8),('project',35000,4,4,1);
