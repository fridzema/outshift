# Mission II delivery plan

|Priority|Problem and solution|Acceptance evidence|Dependency|Status|
|---|---|---|---|---|
|0|Reproduce 2256751 in isolated checkout|14 passing scripts, pack launch, wet stop and timed route|Godot 4.7.2|Passed baseline|
|0|False race success and inconsistent tooling. Pin engine, validate scripts and uploaded logs|Reject canceled run, wrong engine, incomplete pack|Baseline|Verified locally|
|0|Versioned save boundary, lifecycle recovery, prop reset|Migration and invalid data tests, reset displaced objects|Isolated slots|Verified locally|
|1|Separate simulation and presentation, expose wheel telemetry|Match drive and handling logs|Vehicle view|Verified locally|
|1|Editable Kestrel and Motor Works|Matched captures of eight scenes, test physics proxies|Blender and local X11|Verified locally|
|2|Replaceable tires and physical stations|Swap and retain worn parts across saves, verify grip|Save schema|Verified locally|
|2|Profile mobile risks|Capture timings, quality comparison, device checklist|GPU and Metal for Apple work|Partial host only|
|1|Metal waits and hardware risk|Both modes on phone and tablet, traces and lifecycle checks in DEVICE_CHECKLIST.md|Mac and provisioned hardware|Blocked on host|
|1|Validate player comfort and recovery|Human lap and drift review plus mirrored split-grip, slalom and side-impact tests|Physical controllers and handling fixtures|Open|
|2|Reduce workshop GPU cost|Compare draw counts, memory and frame times on a fixed route|Device GPU trace|Open|
|2|Extend component model|Gearset swaps retain wear and alter measured acceleration|Tire rack and schema 2|Open|
