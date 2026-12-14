-- Migration 8: steel, rubber and electronics stocks, dealer rows and recipe skills.
CREATE TABLE stocks(player uuid REFERENCES players, resource text CHECK(resource IN ('steel','rubber','electronics')),
 qty int NOT NULL DEFAULT 0 CHECK(qty>=0), bound int NOT NULL DEFAULT 0 CHECK(bound>=0 AND bound<=qty), PRIMARY KEY(player,resource));
INSERT INTO supply(model,base,stock,cap,per_hour) VALUES ('steel',1500,800,800,240),('rubber',800,800,800,240),('electronics',4000,40,40,6);
-- Skill points are earned only by server-verified operations.
CREATE TABLE skills(player uuid REFERENCES players, skill text CHECK(skill IN ('mechanics','manufacturing','trading','restoration','logistics')),
 points int NOT NULL DEFAULT 0 CHECK(points>=0), PRIMARY KEY(player,skill));
