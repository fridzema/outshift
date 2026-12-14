# Network v1
http://127.0.0.1:4177/api/v1
All POSTs JSON with X-Outshift: 1 required (CSRF custom header, same origin only). POST /register and /login {name,password} 3-24 alphanumeric underscore, password 10-128. Auto-login cookie. Include native:true for token response and use Authorization: Bearer TOKEN thereafter. POST /logout {}. GET /state. POST /action {key:unique UUID,op,...} retries with identical body. All success except logout {ok:true} return full state directly, native login/register also token. Errors {error:string} HTTP 400/401/409/429. All money integer cents. IDs UUID strings.
State example
```json
{"version":1,"id":"uuid","name":"Kai","balance":100000,"xp":0,"materials":0,"assets":[{"id":"uuid","kind":"vehicle","model":"vela","hp":100,"km":0,"vehicle":null,"listed":false,"history":["Factory"],"value":50000}],"listings":[{"id":"uuid","asset":"uuid","kind":"component","model":"close6","seller":"Kai","price":15000,"hp":100,"km":0,"history":[]}],"ledger":[{"amount":100000,"memo":"Starter","time":"ISO","id":"uuid"}],"notifications":["Sale"],"players":[{"name":"Kai","xp":0,"cars":["vela"]}]}
```
Asset kind vehicle or component. installed components have vehicle=parent UUID. Models vela kestrel atlas, factory rs (engine, rs Kestrel only), stock6 close6 tour6, road sport slide. Starter Vela + factory stock6 road. Listing kind material model alloy single unit. Operations with extra fields:
- supply {model} NPC prices alloy 1000, vela 50000 kestrel 80000 atlas 70000, factory 12000 rs 22000 stock6 8000 close6 15000 tour6 11000 road 4000 sport 8000 slide 7000
- craft {model} close6 costs 3 alloy + 1000 cents, sport 2 alloy + 500. instant.
- contract {} consumes one stored sport for 5000 and 10 XP
- list {asset,price} asset UUID or "alloy", price 1..10000000
- cancel or buy {listing} UUID
- install {asset,vehicle} replace current same slot automatically. remove {asset}

The starter order accepts at most three sets per player. Consumed assets are absent from snapshots. The name hp denotes condition percent. See backend/contract.json for required keys. A rejected write has no committed receipt. Preserve the exact command and key on network timeout. After a conflict refresh state. A 401 requires authentication. Local practice refreshes every 20 seconds and exits on changed configuration or failed refresh. No disconnected economic queue.

## V additions
See backend/contract.json for exact action keys. GET /api/v1/receipt?key=UUID returns committed with revision and settled time, or unknown. Unknown may still be in flight. Replay only the original command. Older receipts have null metadata. GET /api/v1/page?kind=ledger accepts market, garage, players or ledger and optional after UUID. Each live page contains up to 25 rows and next. Inserts behind the cursor need a fresh scan. GET /api/v1/state?vehicle=UUID returns only the authenticated player's selected chassis and attached parts. Missing ownership returns no rows. The client replaces those entries and exits practice when the fingerprint changes. Player revision tracks economic commands, not every public board update. The original login payload still includes full inventory and market data. Discovery shows up to 50 profiles with opted-in models. Recent ledger is capped at 100.

## Collection windows
Browser and Godot send X-Window: 1 for the initial snapshot and commands. The response includes at most 24 garage roots with their installed components and 24 open listings. fleetSize and assetValue cover the entire garage. To continue, send the same header on GET /api/v1/state?more=assets&after=UUID or more=listings using the matching next field. Reject an unexpected actor, revision or cursor. Refresh after changes. Legacy clients omit the header. Search applies to loaded offers. This limits rows, not history lengths, and the live marketplace can change between pages.

## Mission VI • search and history
* `GET /api/v1/market?q=&kind=all|vehicle|component|material&min=&max=&sort=new|price&after=` searches every open listing on the server. q matches model, seller name or asset UUID prefix (40 characters, wildcards escaped). min/max are cents. Pages hold 24 rows ordered by (listed_at DESC, id DESC) or (price, id). History arrays carry only the latest five entries.
* `GET /api/v1/history?after=` returns the caller's ledger entries by (time DESC, id DESC), 24 per page.
* Cursors are opaque. Both routes are live views, not frozen snapshots: a row removed ahead of the cursor is skipped, a row inserted behind it is not returned, and no row is returned twice. A malformed cursor is a 400.
* The legacy `page?kind=ledger` orders by UUID and is not chronological; prefer `history`.
* Legacy `state` requests without `X-Window: 1` are deprecated: they return at most 500 root assets and 500 listings, set `truncated: true` when cut, and send `Deprecation: true`. Both shipped clients already send X-Window.
* `GET /api/v1/provenance?asset=<uuid>&after=` returns structured events for a part or a vehicle and the parts fitted to it, newest first, 24 per page: created, transferred, installed, removed, repaired, refurbished, restored, consumed, with the command name and driver names. A database trigger writes them for every asset change, so no command can skip them. The text history arrays remain for compatibility.
* Asset `value` is now an estimate (`estimate: true`): catalog base scaled by condition (25% floor) and mileage (40% floor below 240,000 km); vehicles add their fitted parts. Labels only; nothing settles at these values.
