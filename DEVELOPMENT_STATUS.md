# Greyhaven implementation plan
1. Establish native project and test runner. Linux host lacks Unity, licensing and Xcode. Unity release API denied (403). Use installed Godot for an executable prototype. Unity conversion remains open.
2. Independently validate tire model and district generation while building progression and player systems.
3. Integrate activities, workshop, input, presentation and saves.
4. Exercise headless flows and rendered runs, inspect evidence and fix regressions.

Foundation and domain scripts created. Native project at 100 physics ticks/s. Career script passed Godot parse check. Player, abstract input and procedural audio awaiting integration.

Integration checkpoint. Fixed car and pilot spawn overlaps and JSON seat type validation. Headless flow passes collection, crafting, commerce, service, scripted scoring, backup recovery and acceleration through the intersection. Initial renders showed excessive night exposure. Second pass and full route drive pending.

Final integration. Native Godot prototype, career, workshop, activities, automated driving, touch injection and capture harness delivered. Real route completed, physical drift reward verified, prop fracture exercised and pack launched. Artifacts and methods are recorded in TEST_REPORT.md. Software rendering misses real-time goals. Unity delivery and Apple validation are blocked. Begin with ROADMAP.md and review KNOWN_ISSUES.md before continuing.

Engineering review. Measured slip, acceleration and damage are distinct. The automatic driver negotiates the district, but subjective enjoyment, camera comfort and economy balance remain unproven. The early ECU gives a fast introduction to crafting. More sustained progression will need larger part choices and gameplay sessions. The session coordinator still owns several concerns and should be split before adding new districts.

## Mac playback check, 2026-12-12

The launcher now finds a local Godot 4.7.2 app without shell setup. The initial macOS check used Metal Forward Mobile with both presets targeting 60 FPS. Physics interpolation smooths motion between fixed 100 Hz steps. The camera follows the interpolated actor on the render clock and snaps on recovery. Silent runs now detect the actual Dummy audio driver and skip generator creation.

On an Apple M5 Pro at 1280 × 720 with Godot 4.7.2, Metal 4.0 Forward Mobile and audio enabled, both presets averaged about 60 FPS. The 95th percentile frame interval was 17.7 ms in Quality and 17.5 ms in Performance. Each sample covered five seconds of full throttle from the tow point in rainy Greyhaven after 45 warmup frames. Intervals were measured between process frames. Longer sessions and thermal behavior remain untested.

All seven ./verify.sh checks passed. ./pack.sh passed and the rebuilt resource pack opened graphically on Metal. Inspected the title and driving captures. The older Linux render log retains its V-Sync warning. No script errors appeared in the artifact logs.

## Recovery and Harbor Run

Traffic activation now uses the actor's fixed-step position, independent of the render camera. The automated route matched across headless and rendered checks. The map shows the remaining course and car heading, and the race display includes countdown, distance and turn direction. Towing checks six spaces for obstructions before moving the car, clears residual wheel spin and steering, and preserves existing damage. A blocked tow leaves the current race intact. Window close gives the audio mixer time to release the generator.

Eight headless checks passed, including occupied garage bays, moving the camera away from traffic and race guidance. See TEST_REPORT.md for the rendered route command.

The full Harbor Run comparison on the Apple M5 Pro favored OpenGL 4.1 Compatibility. At 1280 × 720 it averaged 59.93 FPS with an 83.22 ms maximum frame interval. Metal 4.0 Forward Mobile had repeated pauses of about a second in longer drives. The final default is Compatibility with a 60 FPS target on macOS. See PERFORMANCE.md for measurements and reproduction commands.

## Apple delivery plan

1. Recheck Unity licensing, Xcode and Apple export tools. Keep the existing playable Godot 4.7.2 project intact.
2. Improve the district's rainy streets, vehicle presentation and mobile controls, then verify progression in one uninterrupted gameplay test.
3. Build a local Mac app and export an unsigned iOS project where supported. Run the regression suite, inspect rendered captures and record limitations.

## Apple development builds and engineering review

The workspace now contains build/OUTSHIFT.app and build/ios/OUTSHIFT.xcodeproj. Xcode 27.2 compiled the generic arm64 iOS device build without signing. The Mac app passed a smoke run and is open. The official Unity Hub endpoint responded but no licensed Unity editor was installed. The repository continues to use Godot 4.7.2. README.md describes reproducible builds. The earlier Linux tooling limitations no longer describe this Mac.

The acceptance test now verifies one connected playthrough from board pickup through a physical slide and impact to service and continued driving after reload. The other eight checks passed, including individual repair, legacy crate state, new-game settings, touch input and the brake-to-reverse guard. The app and pack logs contain no script errors. See TEST_REPORT.md and PERFORMANCE.md.

The distinct steering and slip responses and completed automated lap support the handling model. Human testing is still needed for feel and camera comfort at speed. The rainy lighting, original emblem and shop inspection view give the district a consistent identity. Angular art, abrupt occlusion and limited NPC reactions remain visible. The early ECU is useful but three recipes cannot establish long-term economic balance. The coordinator still combines camera, interaction and session management. Splitting those responsibilities and profiling on provisioned hardware should precede a larger map.

## Port Dispatch — Linux follow-up to ddb2674

Pulled the Apple development revision. Added three repeatable delivery orders, a shared HUD destination, save compatibility and protection against copying a corrupt primary over its backup. Added tire contact on gravel and crossing paint, dry dust, new yard landmarks and occlusion hysteresis. The shell launcher imports the missing SVG on a fresh checkout. All eleven regressions, pack export and headless pack smoke launch passed. Inspected three new graphical captures. Apple builds from the prior development machine are not in this Linux workspace. Rebuild them for the new code before device tests. Next priorities include human steering evaluation and driving the other two delivery routes on hardware.

## District navigation, handling and lap comparisons

Continued from 240609a. Added a seven-stop district map, street routing, previews, automatic recalculation and HUD cues. Greyhaven Fuel and Drift Crew now have distinct signs and approach markings. Added per-model Harbor Run best splits. Revised brake assist, direction selection and steering. Fixed a stale suspension contact on return to the garage and pedestrians blocking driveways. All 14 regressions passed, including driving all three customer routes in sequence. Rebuilt and smoke launched the Godot pack. Inspected new captures on Linux llvmpipe. See TEST_REPORT.md for scope and KNOWN_ISSUES.md for remaining limitations.

Next, assess the route cues, steering and braking on a physical controller and a provisioned Apple device. Rebuild Apple exports before testing. The HUD still needs real driver feedback at speed. Further work should improve traffic yielding and profile the new map on hardware.

## Mission II baseline

Isolated archive of 22567519775b88ed3777e098add8671744fd1c86 passed all 14 regressions and pack smoke launch. Wet Kestrel stopped in 21.315 m with zero assisted lock ticks. Harbor Run completed in 62.4 simulated seconds. Godot 4.7.2 stable official, Linux x86_64, Blender 4.3.2 and CPU-rendered OpenGL. No Xcode or matching export templates here. See BACKLOG.md for the active plan.

Baseline captures and measurements in artifacts/before. The initial workflow uses a pinned binary hash, fresh log directory per run, and the same check entry point locally. A fake 4.6 build was rejected. The revised Harbor Run test canceled via keyboard input, restarted and completed all gates for $250 in 62.4 s.

## Mission II integration

Starting revision 22567519775b88ed3777e098add8671744fd1c86. Baseline and CI milestone a3d01a8. Godot 4.7.2 remains the engine. The reviewed revision is preserved in history. See BACKLOG.md for the active plan, replacing the early prototype plan above.

Separated vehicle visuals, camera, district construction and population, service, inventory and schema conversion. Added editable Blender coupe, Motor Works stations, compound rack, impact bias, airborne wheel integration, per-wheel diagnostics, controller selection and model-specific synthesis. Version 2 saves retain legacy reads. Automatic checkpoints are independent of manual saves. Fixed the hood intersection found in the inspection render. Adjusted the facade shot so the look-ahead ray no longer hides the workshop.

The first local pass succeeded. Repeated ./tools/check.sh after rebuilding the GLB and refining controls, audio and wheel dynamics. The second run passed 47 script checks, 17 regressions, export and headless pack smoke. Rendered comparisons are under artifacts/before and artifacts/after. Tests and profiles are described in TEST_REPORT.md and PERFORMANCE.md. The first Apple task is DEVICE_CHECKLIST.md.

## Final chassis and release check

The new chassis fixture revealed 54.17° yaw on a split-grip stop. Prior-axle brake limiting reduced it to 2.93° at the cost of increased stopping distance. A clean checkout passed ./tools/check.sh with 48 script checks, 18 tests, export and smoke. Checked the external pack inspection script separately and observed the mounted slide tires, $250 balance and acceleration in the packaged game. See artifacts/after/rack.png and telemetry.png. The two stationary software rendering samples covered 245.99 seconds total. No Apple tools or physical GPU were available. Next Linux task is mirrored split-grip, side-impact and slalom coverage, followed by human evaluation of this braking trade-off.

## Mission III baseline
Clean e97cd61 archived under .godot/m3-base. Ran ./tools/check.sh there with Godot 4.7.2, all 18 passed and pack launched. Retain 100 Hz. Linux Xeon 8573C, Blender 4.3.2 and llvmpipe available. No /dev/dri or Xcode. See the active plan at the top of BACKLOG.md.

## Mission III gameplay integration

Built and tested session isolation, new career, VIN-based schema 3, market, two Kestrels, workshop, Blender fleet, skinned player and parked chassis sleep. Initial test failures exposed a numeric version check on JSON floats, stale title button bindings and a 2.91e-11 km serialization discrepancy. Updated the schema branch, drove actual Sandbox and Continue buttons and compared the odometer within 1e-8 km. Fixed an unlimited ECU resale profit. Scripted two-race career earned the second car, replaced the engine, fitted Rally 6 and reloaded with $151. ./tools/check.sh passed 61 checks and 24 regressions. Headless and graphical pack smoke passed. See artifacts/mission3 for captures and sustained route. No Apple hardware execution.

## Mission III recovery and clean build
Added Phone, safe recalls and the starter restart, plus a cross-VIN compatibility check. A clean checkout under .godot/m3-final passed ./tools/check.sh with 64 validated GDScript files, all 25 regression scripts, pack generation and headless startup. The two-race career reloaded both best times, Rally 6 and $151. Fresh run data replaces the corresponding root artifact logs. Benchmark and release images live in artifacts/mission3. Remaining hardware work is tracked in DEVICE_CHECKLIST.md.

## Mission III delivery
Gameplay commits 4429e89 and 2012543 remain local. The clean exported pack also passed graphical inspection. The complete rendered route took 243.65 wall seconds on llvmpipe with 849 measured intervals. The matched screenshot suite and vehicle inspection evidence are under artifacts/mission3. See TEST_REPORT.md, PERFORMANCE.md, ROADMAP.md and DEVICE_CHECKLIST.md. No Apple export or on-device readiness claim. Next autonomous Linux task is file-failure injection for schema 3 at each backup and primary rename, retaining known-good slots and testing crash replay of a sale.

## Mission IV • connected local slice

Started at e60e28c. Added fault injection, a Node 24 and PostgreSQL Network service with transactional UUID assets, responsive browser HQ, Godot online practice and two-way purchase verification. The local milestone covers the core two-driver flow. See ONLINE_ARCHITECTURE.md for startup, TEST_REPORT.md for evidence and SECURITY.md for trust limits. Run ./tools/check.sh and ./backend/check.sh separately. The API and database require explicit startup. No remote deployment or push. Next implement a revisioned ledger cursor, then test sale invalidation and dropped responses with concurrent live browser and native sessions. Hosted CI, macOS export, iOS and device measurements still pending.

## Mission V
Started at 976e45a. Local manufacturing, restoration, escrow, crew scores and online practice tested. See TEST_REPORT.md and artifacts/mission5. Setup in ONLINE_ARCHITECTURE.md. Use ./tools/check.sh and ./backend/check.sh. Next replace unbounded startup projections with bounded revisions, test populated migrations and address starter-account farming. Laravel, device validation and real-time social rooms pending. No push.

Windowing follow-up: browser and Godot now request 24 roots and offers per page. The isolated 62-car fixture reduced initial serialized JSON length from 42101 to 16478 characters (one run, not wire bytes). Next automate both clients paging under concurrent inventory changes and verify migration from a populated database.

## Mission VI • first increment, 2026-12-14
Started at 46e9669 on an Apple M5 Pro Mac (macOS, Godot 4.7.2 Metal available, Xcode 27.2, Node 26, darwin-arm64 embedded PostgreSQL 18). Baseline: ./tools/check.sh exit 0 (68 scripts, 26 tests, pack). backend/check.sh needed only Chrome path defaults and in-package hydration to pass on macOS.

Delivered on branch mission-vi, each with a passing full ./backend/check.sh: starter provenance and registration limits (migration 3), populated Mission V upgrade with rollback of a failing migration, finite dealer stock with restock and scarcity pricing (migration 4), crew roles, invitations, succession and event-based contributions with Vue roster controls (migration 5). Changed semantics: crew score now counts only contributions made while a member (living.mjs updated to assert this). No GDScript changed, so the offline suite was not rerun after the baseline.

Limitations: farming is narrowed, not prevented. Native client does not yet show dealer stock or crew roles. The 390 px workshop capture shows the hero repeated down the page in the full-page screenshot; not yet checked against the previous reference. No device, room or authoritative driving work yet.

Exact next task: server-side marketplace search (GET page?kind=market with model/kind/seller/price filters, keyset on (price,id)) and time+id cursors for ledger, then remove the client-side filter on loaded listings in public/network.js.

## Mission VI • second increment, 2026-12-14
Added on mission-vi, each with a passing full ./backend/check.sh on the M5 Pro Mac: server-side market search with keyset cursors and chronological ledger history (migration 6), a cross-tab Web Lock for browser commands with storage-failure and 429 handling, escrow legs tagged per order with an escrow_held view (migration 7), bounded deprecated legacy snapshots, and three production chains with steel, rubber, electronics and five verified skills (migration 8) plus a Vue fabrication bench. The populated-upgrade test now runs v2 to v8. Inspected the 1366 px bench capture. Offline Godot suite not rerun (no GDScript changed).

Exact next task: generalize native durable receipts in src/network.gd from purchases to every action (store key and exact body per account, retry with the same key, resolve via GET receipt), then expose dealer stock, resources and fabrication through the phone and Motor Works stations.

## Mission VI • third increment, 2026-12-14
The native client now records every online action atomically under user:// (operation, key and ids only), converts Mission V purchase records, retries with the same key and resolves by receipt after re-login. online_test.gd commits an action with the reply discarded, terminates the session, logs in again and confirms a single settlement, then fabricates Slide tires from the phone Works tab. The browser verifier checks the exact native-made wallet, steel, rubber and part. Contracts generalized (migration 9). Spending is now earned-first so new drivers can produce sellable goods without first exhausting the grant. scenario.mjs runs the three-driver slice (onboarding, press across a backend restart, competing purchase, install, restoration under the VIN, rubber contract with a dropped reply, crew events, showcase privacy, ledger, escrow, bundles, skills) and passed 4 of 4 repeats. Offline ./tools/check.sh passed after the GDScript changes (68 scripts, 26 tests, pack).

Not yet: walking up to a physical Motor Works station for an online operation (phone only), blocking and friends, profiles, businesses, rooms, authoritative driving, device runs.

Exact next task: structured vehicle provenance (an asset_events table written by issue, transfer, install, remove, restore, dismantle and contract delivery; keep the text history array for compatibility) and a condition- and configuration-based valuation replacing catalog estimates in state.

## Mission VI • fourth increment, 2026-12-14
Migration 10 adds asset_events written by an AFTER trigger on assets (created, transferred, installed, removed, repaired, refurbished, restored, consumed) with the command and actor from transaction-local settings, a provenance route and a condition- and mileage-scaled estimate used for every asset value. Migration 11 adds profiles, privacy, friendships, blocks and reports; blocking is enforced in purchases, contract acceptance, crew invites, discovery and profiles. The Drivers route is the second Vue module. Full ./backend/check.sh passed (19 checks). Captures inspected and kept under artifacts/mission6 (drivers-1366, drivers-390, workshop-1366). The first smoke version of driver search passed on stale results; it now waits for the actual search response and opens a profile.

Exact next task: one player-owned workshop business (migration 12): name, owner, two bays, officer role reuse from crews, customers submit a vehicle restoration order with escrowed fee, the business restores using its own stock or contracted parts, payment settles to the owner and contracted members, all under player row locks; then a browser page and a phone view.

## Mission VI • fifth increment, 2026-12-14
Migration 12 adds player workshops (businesses, staff, service_orders, transfers.service, service_held). workshop.mjs covers the license gate, friend-only hiring, listing lock, bay cap, staff-only service, input stock, a perform race, the 30% labour split, the 92% ceiling, provenance, a cancel race, escrow and ledger. The Vue Workshop gained a Workshops section (inspected at 1366 px); booking into another player's shop is covered by the API test but not yet by the browser smoke. Full ./backend/check.sh: 20 checks passed.

Exact next task: social garage room. Node issues single-use, 60-second admission tickets (player, room, showcase VIN) from POST /api/v1/ticket. A separate room.mjs process (built-in http upgrade, hand-written RFC 6455 framing, no new packages) redeems tickets against PostgreSQL, enforces capacity 4, blocks, movement bounds and rates, and broadcasts presence. Godot connects with WebSocketPeer from a new garage scene; verify with two headless native clients.

## Mission VI • sixth increment, 2026-12-14
Harbor room delivered: migration 13 tickets, backend/room.mjs (node:http upgrade, RFC 6455 framing, no new packages), src/room.gd client, src/room_view.gd in-world view and phone entry. roomtest.mjs exercises admission, presence, verified showcase, bounds, speed, emotes, replayed, forged and expired tickets, disconnect, reconnect, blocking, capacity 4, flood cut-off and unchanged persistent state, then two headless Godot processes, then the real game client against a second native process. Captured artifacts/mission6/harbor-room.png on the M5 Pro (Metal). A timing race in the game-client test was fixed by confirming the accepted position; 5 of 5 consecutive passes afterwards. Full ./backend/check.sh (24 checks) and ./tools/check.sh (72 scripts, 26 tests, pack) passed.

Not yet: room moderation, wss, capacity measurements, authoritative driving, Apple device runs, Motor Works station interactions for online commands (phone only).

Exact next task: authoritative time-trial experiment. Run the existing car.gd in a headless Godot server process (WebSocket via room-style framing on the Godot side or a Godot WebSocketMultiplayerPeer is not needed: use WebSocketPeer server via TCPServer), feed it sequenced client inputs at 100 Hz, own checkpoint order and completion, reject forged completion messages, and record latency and simulation cost. No rewards.

## Mission VI • seventh increment, 2026-12-14
Authoritative time-trial experiment delivered (tools/trial.sh, trial_server.gd, trial_client.gd); measurements and limits in MULTIPLAYER_ROADMAP.md. Server-owned completion verified 8/8 gates at 62.5 s in two runs; forged completion and out-of-sequence input refused. Offline ./tools/check.sh passed with 74 scripts. tools/trial.sh is not yet part of CI (about 70 s wall time).

Mission VI status: every achievable primary milestone in the goal is implemented and verified locally except physical Apple device testing (no provisioned device), and workshop stations in the 3D world still route through the phone. Exact next task: walk-up Motor Works stations that issue online commands (fabricate, collect, dismantle) through the same durable network.command path while in Online Career practice, then run DEVICE_CHECKLIST.md on a provisioned iPhone and iPad.

## Mission VI • eighth increment, 2026-12-14
In the Harbor room, E at the Inventory station opens the Fleet panel (storage, dismantling) and at the Service station opens Works (press, fabrication); the room is left first, so every command still uses the durable network.command path. Verified by room_view_test.gd inside roomtest.mjs; ./backend/check.sh and ./tools/check.sh passed.
Limit: the station exits the room instead of acting in place. Exact next task: run DEVICE_CHECKLIST.md on a provisioned iPhone and iPad (needs a connected device).
