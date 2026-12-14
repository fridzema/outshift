# Mission III active plan

|Priority|Delivery|Dependency|Acceptance and evidence|State|
|---|---|---|---|---|
|0|Reproduce e97cd61|Godot 4.7.2|18 passes, pack startup, route 62.4 s, wet stop 21.315 m|Passed|
|0|Protect sessions and schema 3|Legacy save fixtures|Title isolation, transactional writes, background and recovery tests|Passed locally|
|1|Parked chassis and steering|100 Hz controls|Wake fixtures, comparative timing and handling|Passed locally|
|1|Metal and touch hardware|Mac, Xcode and signed device|DEVICE_CHECKLIST.md|Blocked here|
|2|Workshop, fleet art and character|Blender, X11|Matched gameplay captures and walk-in test|Passed locally|
|3|Career and restoration|Schema 3, physical bays|One starter, earn, buy, restore, drive, trade and reload|Passed locally|
|4|Delivery|All workstreams|Full tools/check.sh, pack, limitations and roadmap|Passed locally|
|0|Measure Metal stalls|Mac, provisioned iPhone and iPad|Capture present waits, checkpoint writes, thermal trend and safe areas|Blocked here|
|1|Fault injection and slot recovery|Schema 3 writer|Force storage failure before and after each rename, verify no double settlement|Next Linux task|
|1|Assess first hour|Human drivers|Measure steering corrections, recovery and restoration pacing|Open|
|2|Cross-car compatible parts|VIN and serial registry|One owner per unit through swap, save and sale|Open|
|2|Interior and pedestrian refinement|Device profile|Author cabins, transitions and rigged NPC variants within measured budget|Open|

## Mission IV
1. P0 baseline and private PostgreSQL deployment. Verify offline suite and pack before integration.
2. P0 authority and escrow. Require duplicate, concurrency and reconciliation checks against PostgreSQL.
3. P1 browser and native sessions. Verify shared purchase, install and practice by UUID.
4. P1 recovery and delivery. Require interrupted save tests, clean CI commands and visual evidence.

## Mission IV

Local P0 and P1 checks completed. Hosted CI and device tests pending. Next P0 add a bounded ledger cursor and revision field. Require two active sessions to reconcile a lost purchase response across pages and invalidate a listed practice vehicle. Depends on contract versioning and the isolated PostgreSQL harness.

## V
P0 retain offline and connected suites, baseline ten writers. Replace gate only with verified conflicting and disjoint transactions. P1 jobs, restoration, escrow and crew showcase require three-account restart/retry test and matching Godot VIN. P2 client recovery and bounded queries.

## Mission V

Verified the disjoint-write, restart, delivery, reservation and client recovery paths locally. Next add versioned configuration snapshots and stable pagination for the initial market and fleet. Require refresh while listings are inserted and removed, with no missing unchanged rows.

Collection windows are now used by both shipped clients. Legacy requests still allow full snapshots. Next test live changes between pages and bound history arrays.

## Mission VI (branch mission-vi)
|Priority|Delivery|State|Evidence|
|---|---|---|---|
|P0|macOS backend and browser checks|Done|backend/check.sh exit 0 on Apple silicon|
|P0|Starter grant provenance, registration limit|Done|provenance.mjs|
|P0|Populated v2 upgrade and failed-migration rollback|Done|migrate.mjs (v2→v5)|
|P1|Finite dealer stock, timed restock, scarcity price|Done|provenance.mjs|
|P1|Crew roles, invites, succession, permanent contributions|Done|crew.mjs, living.mjs|
|P0|Server-side market search and filters, keyset history cursors (time+id), bounded legacy snapshot|Done|search.mjs, browser.mjs|
|P0|Multi-tab browser single-command lock|Done|browser.mjs (two real tabs)|
|P0|Native durable recovery for every action, phone workshop operations|Done|online_test.gd, browser verify|
|P0|Escrow legs tagged per order, escrow_held reconciliation|Done|living.mjs, migrate.mjs|
|P1|Production chains and verified skills|Done|chain.mjs, bench UI|
|P1|Material and component contracts with chosen terms|Done|chain.mjs|
|P1|Three-driver vertical slice on PostgreSQL|Done|scenario.mjs (native part in online_test.gd)|
|P1|Trigger-written provenance events, condition-based estimates|Done|scenario.mjs|
|P1|Profiles, privacy, friends, blocking, reports; Vue Drivers page|Done|friends.mjs, smoke.mjs|
|P1|Player workshop business: license, staff, bookings, escrowed fees, labour split|Done|workshop.mjs|
|P1|More skill unlocks, valuation in market listings|Open|-|
|P1|Native workshop operations through Godot; Vue migration of remaining routes|Open|-|
|P2|Harbor room: tickets, room process, Godot client, in-world view, two native clients|Done|roomtest.mjs, harbor-room.png|
|P2|Room moderation (moderator removal), wss/TLS, measured capacity|Open|-|
|P2|Authoritative time-trial experiment|Done|tools/trial.sh (no rewards)|
|P1|Walk-up Inventory/Service stations in the Harbor room|Done|roomtest.mjs station check|
|P1|Apple device runs; room moderation and wss; in-place station actions without leaving the room|Next|-|
