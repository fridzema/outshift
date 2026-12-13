# Runtime boundaries

The only authored scene is main.tscn. main.gd assembles and coordinates the session, camera, environment, interactions and world snapshots. The scene tree pauses gameplay nodes while the UI and inspection camera remain active. Simulation uses SI units with north along negative Z.

* career.gd coordinates the live snapshot and race and drift scoring. src/gameplay/stock.gd validates commerce and crafting before committing bag changes. service.gd owns pricing and repairs. tire_shop.gd owns set transitions. Fitted health exists only in the chassis condition vector. A rack maps removed compounds to health by vehicle ID.
* src/persistence/save_store.gd maps runtime arrays to disk schema 3 with stable vehicle, item, system, seat and mod IDs and grouped settings. It migrates version 1 and 2 input and checks staged files before rotating a valid backup. src/persistence/checkpoints.gd owns session activation and separate mode slots, settings and dirty checkpoints. Tests inject private paths. Poses are saved without momentum.
* world.gd coordinates seed 707, visibility and nearby light selection. district/ contains shared geometry, destinations, Motor Works, props and population. Props track spawn transforms. Crate destruction signals defer loot creation until physics queries finish.
* car.gd owns chassis, drivetrain and contact simulation. vehicle_view.gd owns model assembly, materials, lights, effects and marks. The solver still drives pivots and mark placement through this view. wheel_sample.gd holds fixed-size telemetry. pilot.gd owns character movement.
* src/chase_camera.gd smooths velocity lead and frames inspection. cockpit.gd draws UI and manages touch targets. controls.gd merges analog and digital input, tracks the active controller and rescales the deadzone. sound.gd selects a firing profile by model and mixes road and engine levels per buffer. Spatial loops remain on traffic and harbor machinery.

`dispatch.gd` holds the order catalog and delivery state. The career snapshot stores stable order ID, clean-driving flag and completion count. Dwell time resets on exit or reload. Earlier version 1 slots default to no job. Save operations validate the temporary JSON before replacing either slot and only back up a decodable primary. The shared yard footprint in surface.gd drives wheel friction and the pavement shader.

## Navigation and pace

`navigation.gd` owns the AStar2D street graph, client driveways and temporary destination. It projects the actor to the closest segment, compares routes through both ends and removes collinear intermediate nodes. The garage block has no through street. The current cue advances eight metres before a junction. The map uses the same road pairs and AABBs from world generation. `district_map.gd` draws the north-up chart, while cockpit.gd draws the rotating HUD and handles touch and controller selection. The graph recomputes when a destination changes or the actor moves roughly 0.7 m from the previous planning point.

The optional version 1 field `pace` maps stable car IDs to eight strictly increasing elapsed times from each car's quickest finished lap. Older slots default to an empty dictionary and retain their overall best. Current splits and manual routes belong to the runtime session.

## Fleet and sessions

The stock book in src/gameplay/fleet.gd gives each vehicle a permanent chassis ID, a definition and a status. In Career the fleet has four entries including two R320s. car.kind is the calibration index. The car's fleet_index selects runtime state. SaveStore serializes seat, physical snapshots and tire racks by chassis ID. The original runtime tire aliases include club for the second coupe. Lap records intentionally group by model. Listed and sold vehicles are invisible and disabled. market.gd owns the transfer and verifies parking availability before charging.

The identity of a powertrain unit is its chassis ID plus local serial. tags maps a part definition to the current serial. One instance of each compatible definition can belong to a given chassis. Engine and gearbox slots hold keys. Only spares carry detached condition. Fitted health follows the chassis vector. Sales retire the serial. Parts are scoped to one vehicle and cannot be shared. Tire sets remain a separate rack keyed by compound. Values are estimates based on model, mean health and dirt.

Gameplay routes mutations through main.gd and the session coordinator. Buying or selling cars, installing parts, servicing and activity settlement request immediate snapshots. Inventory, travel, entry, towing and salvage set a dirty flag with a 1.5 s quiet interval and a 20 s checkpoint ceiling. The timer runs on game process delta. Mobile pause and orderly close flush dirty sessions. File writes are synchronous and retried after failure. Session activation assigns a mode before accepting writes. Real save paths are disabled in scripted trees and benchmarks.

The phone in src/phone.gd presents real collection state and links to navigation, dispatch and market. src/gameplay/roadside.gd validates ownership, player location, seating, race state and free space before recall. district/workshop.gd creates the open car bay and stations. The animated player uses a skinned mesh and procedural bone poses in src/character/mechanic.gd.

## Mission IV

See ONLINE_ARCHITECTURE.md for the same-origin Network service. src/network.gd owns volatile online state and observes server snapshots. Offline chassis indices are presentation targets only. PostgreSQL owns all online UUIDs.

## Mission V

See decision 005 in ONLINE_ARCHITECTURE.md. The service uses ordered player locks. backend/works.mjs implements the press and procurement. community.mjs handles public selection and crews. Vue mounts only on the Workshop route.
