# Runtime boundaries

The only authored scene is main.tscn. main.gd assembles and coordinates the session, camera, environment, interactions and world snapshots. The scene tree pauses gameplay nodes while the UI and inspection camera remain active. Simulation uses SI units with north along negative Z.

* career.gd owns versioned data, stock, recipes, service pricing, progression and event scoring. Vehicle order and array indices are save contracts. Names are inventory keys. Save uses a temporary JSON file, previous-slot copy and rename. Restore tries the primary and then backup. Slots contain parked poses without momentum. Opened and shattered crates use separate coordinate-ID lists. Older version 1 saves default to intact crate geometry.
* world.gd builds deterministic blocks with seed 707, pavement.gdshader and generated noise, MultiMeshes, static collision, sleeping props, NPC paths and a pool of nearby lights. Its shattered signal defers loot creation until physics queries finish.
* car.gd owns each chassis, contact forces, drivetrain, wheel visuals, skid pool, lights and finish. pilot.gd owns on-foot kinematics. controls.gd combines events and continuous axes. cockpit.gd draws the HUD, map and paged controls. sound.gd fills the stereo generator and attaches shared mono loops to moving traffic and harbor machinery.
* The camera tracks the active body. A ground ray identifies obstructing building volumes. Garage inspection shifts focus right of the menu. F3 exposes runtime monitors.

Porting to Unity would require recreating the scene builder, shaders, controls, UI, serialization and physics adapters. Carry over the measured handling targets, tuning values, map coordinates, progression rules and regression scenarios. Godot physics and rendering behavior cannot be assumed identical in PhysX and URP.

`dispatch.gd` holds the order catalog and delivery state. The career snapshot stores stable order ID, clean-driving flag and completion count. Dwell time resets on exit or reload. Earlier version 1 slots default to no job. Save operations validate the temporary JSON before replacing either slot and only back up a decodable primary. The shared yard footprint in surface.gd drives wheel friction and the pavement shader.

## Navigation and pace

`navigation.gd` owns the AStar2D street graph, client driveways and temporary destination. It projects the actor to the closest segment, compares routes through both ends and removes collinear intermediate nodes. The garage block has no through street. The current cue advances eight metres before a junction. The map uses the same road pairs and AABBs from world generation. `district_map.gd` draws the north-up chart, while cockpit.gd draws the rotating HUD and handles touch and controller selection. The graph recomputes when a destination changes or the actor moves roughly 0.7 m from the previous planning point.

The optional version 1 field `pace` maps stable car IDs to eight strictly increasing elapsed times from each car's quickest finished lap. Older slots default to an empty dictionary and retain their overall best. Current splits and manual routes belong to the runtime session.
