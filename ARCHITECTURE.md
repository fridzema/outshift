# Runtime boundaries

The only authored scene is main.tscn. main.gd assembles and coordinates the session, camera, environment, interactions and world snapshots. The scene tree pauses gameplay nodes while the UI and inspection camera remain active. Simulation uses SI units with north along negative Z.

* career.gd coordinates the live snapshot and race and drift scoring. src/gameplay/stock.gd validates commerce and crafting before committing bag changes. service.gd owns pricing and repairs. tire_shop.gd owns set transitions. Fitted health exists only in the chassis condition vector. A rack maps removed compounds to health by vehicle ID.
* src/persistence/save_store.gd maps runtime arrays to disk schema 2 with stable vehicle, item, system, seat and mod IDs and grouped settings. It validates version 1 input and checks staged files before rotating a valid backup. src/persistence/checkpoints.gd owns session activation and the separate automatic slot. Tests inject private paths. Poses are saved without momentum.
* world.gd coordinates seed 707, visibility and nearby light selection. district/ contains shared geometry, destinations, Motor Works, props and population. Props track spawn transforms. Crate destruction signals defer loot creation until physics queries finish.
* car.gd owns chassis, drivetrain and contact simulation. vehicle_view.gd owns model assembly, materials, lights, effects and marks. The solver still drives pivots and mark placement through this view. wheel_sample.gd holds fixed-size telemetry. pilot.gd owns character movement.
* src/chase_camera.gd smooths velocity lead and frames inspection. cockpit.gd draws UI and manages touch targets. controls.gd merges analog and digital input, tracks the active controller and rescales the deadzone. sound.gd selects a firing profile by model and mixes road and engine levels per buffer. Spatial loops remain on traffic and harbor machinery.

`dispatch.gd` holds the order catalog and delivery state. The career snapshot stores stable order ID, clean-driving flag and completion count. Dwell time resets on exit or reload. Earlier version 1 slots default to no job. Save operations validate the temporary JSON before replacing either slot and only back up a decodable primary. The shared yard footprint in surface.gd drives wheel friction and the pavement shader.

## Navigation and pace

`navigation.gd` owns the AStar2D street graph, client driveways and temporary destination. It projects the actor to the closest segment, compares routes through both ends and removes collinear intermediate nodes. The garage block has no through street. The current cue advances eight metres before a junction. The map uses the same road pairs and AABBs from world generation. `district_map.gd` draws the north-up chart, while cockpit.gd draws the rotating HUD and handles touch and controller selection. The graph recomputes when a destination changes or the actor moves roughly 0.7 m from the previous planning point.

The optional version 1 field `pace` maps stable car IDs to eight strictly increasing elapsed times from each car's quickest finished lap. Older slots default to an empty dictionary and retain their overall best. Current splits and manual routes belong to the runtime session.
