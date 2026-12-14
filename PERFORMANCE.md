# Mission III profiling

Linux x86_64 on an Intel Xeon Platinum 8573C. Godot 4.7.2, Mesa 25.0.7 llvmpipe LLVM 19.1.7 software OpenGL compatibility renderer, 1280 × 720, quality mode, dummy audio, temporary X11 display. No hardware graphics counters. X11 reported unsupported V-Sync. Scripted delta at 13 FPS advances the simulation reproducibly. Interval statistics use wall time. Other jobs overlapped captures on a shared host.

| Run | Intervals | Wall s | FPS | Median ms | P95 ms | P99 ms | Max ms | Over 33 ms | Mean draws | Physics monitor ms | Peak static MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| e97cd61 matched views |67|26.15|2.56|222.1|878.0|4550.2|4550.2|67|276.1|2.688|68.8|
| Mission III matched views |67|22.08|3.03|257.9|832.3|941.8|941.8|67|257.6|1.371|69.9|
| Mission III full Harbor Run |849|243.65|3.48|265.29|488.34|538.34|926.23|849|242.5|1.432|69.4|

The eight-view sequence includes PNG readbacks and warm-up. The median rose 35.8 ms despite fewer average draws. A single extreme baseline stall inflates its total. Treat these runs as host observations. They do not prove a graphics speedup. The complete drive covers eight gates through traffic in rain, from countdown to the 62.4 simulated second finish. It was captured before the phone and final menu changes. The final mixed sequence showed 2–5 nearby NPCs and 8–143 active bodies including startup settling. Static memory is the engine monitor, not process RSS. Neither target frame budget was demonstrated. Historical Metal waits remain unresolved.

In a separate back-to-back headless three-chassis fixture with three 500-tick samples per case, median whole-process cost fell from 570 µs/tick at e97cd61 to 550 µs with three occupied cars and 184 µs with three dormant cars. Automatic wheel queries fell from 12 to zero, with one support probe every three ticks per car. An impact moved the parked pickup 0.327 m and damaged its body. The CI rerun has different absolute timings. Compare within each pair only.

Evidence lives in artifacts/mission3. See before.log, after.log, road.log, parked-before.log and parked-after.log. Run the new parking fixture with the baseline argument in an archived e97cd61 tree to skip new APIs. The before render uses the same matched camera script through yard_day and omits the new career screens.

```sh
./run.sh --headless --fixed-fps 100 --script parked_test.gd
./run.sh --audio-driver Dummy --fixed-fps 13 --script benchmark_test.gd -- mission3/local
./run.sh --audio-driver Dummy --fixed-fps 13 --script route_test.gd
```

# Mission II measurements

Linux x86_64, Intel Xeon Platinum 8573C, Godot 4.7.2, Mesa 25.0.7 llvmpipe LLVM 19.1.7 software OpenGL compatibility renderer, X11 1280 × 720, dummy audio. No hardware graphics device, Metal, GPU counters, battery or thermal data. X11 reported unsupported V-Sync. All intervals are wall-clock times. Fixed FPS sets simulated delta for repeatable input. It does not impose that speed on software rendering.

| Scene | Intervals | s | FPS | p50 ms | p95 ms | p99 ms | max ms | >33 ms | mean draws | physics monitor ms | peak static MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2256751 mixed |67|24.47|2.74|206.2|773.2|3971.6|3971.6|67|269.6|1.835|68.3|
| Mission II mixed |67|18.72|3.58|213.4|735.1|743.1|743.1|67|276.1|2.090|68.8|
| Motor Works quality |349|153.89|2.27|416.3|551.2|570.8|591.5|349|483.2|1.026|68.7|
| Motor Works performance |349|92.10|3.79|258.4|313.6|362.1|386.1|349|432.7|1.386|68.7|

The mixed run includes eight PNG readbacks, shader warmup and changing scenes. Mean draws rose by 6.5 and median time rose by 7.2 ms. A single long baseline interval dominates the FPS difference. No speedup claim follows from these short runs. Captures had 2–5 nearby NPCs and 9–143 active bodies including startup settling. The two stationary samples exclude readbacks and follow 12 warmup frames per mode. Quality ran first. Other headless tests overlapped part of the timing run on this shared host. Captures precede the final airborne and split-grip changes, controller and audio edits. The sustained run profiles the revised visuals. Neither mode reached target here.

Reproduce on a graphical desktop with a fresh output name under artifacts. The first 67 intervals correspond to the matched scenes. Detail and facade are additional inspection angles.

```sh
EXTRA_FRAMES=350 ./run.sh --audio-driver Dummy --fixed-fps 13 --quit-after 1200 --script benchmark_test.gd -- review
for hz in 60 100 120; do
  ./run.sh --headless --fixed-fps "$hz" --script rate_test.gd -- "$hz"
done
```

At 60/100/120 Hz, Kestrel four-second speeds were 16.48/17.55/17.74 m/s and wet stops to below 0.5 m/s were 21.46/21.26/21.24 m. The 60 Hz calibration loses about 6% acceleration by this measure. Keep 100 Hz. The handling regression uses a different stop threshold. See artifacts/rates.log, before.log and after.log.

Performance uses 75% render scale, 39 m directional shadow distance and 520 rain particles. Quality uses full scale, 72 m and 1,400. The mobile targets remain 60 and 30 FPS. Both need device measurements. Investigate Motor Works material batches and transparency before changing physics. See DEVICE_CHECKLIST.md for Metal drawable waits.

## Historical measurements from earlier revisions


The compiled pack rendered at 1280 × 720 with Mesa 25.0.7 llvmpipe LLVM 19.1.7 software OpenGL using the compatibility renderer. These are snapshots of engine monitors during the short quality-mode capture, not averages or GPU timings.

| Scene | FPS | Process ms | Draw calls |
|---|---:|---:|---:|
| Title | 2 | 372 | 390 |
| Walking at garage | 2 | 400 | 542 |
| Garage camera | 2 | 376 | 314 |
| Countdown | 3 | 318 | 471 |
| Drift area | 6 | 177 | 228 |
| Clear intersection | 6 | 182 | 189 |

See artifacts/render.log. This host falls well below real-time targets. Fixed-time headless tests do not measure display throughput. These Linux measurements exclude GPU timings and thermal behavior.

Quality targets 60 FPS on macOS and 30 FPS elsewhere with full resolution, 72 m shadows, 1,400 rain particles, six nearby lights and 65 m traffic activation. Performance targets 60 FPS with 75% 3D scale, 39 m shadows, 520 particles, four lights, reduced trees and 45 m traffic activation. Both use a 100 Hz simulation, sleeping props, a fixed traffic population, batched detail meshes, 88 reusable tire marks per car and bounded geometry visibility.

F3 displays FPS, process time, draws, active physics objects, engine static memory and visible agents. Next profile GPU overdraw, shadow casters, UI cost and parked vehicle raycasts on representative hardware. Benchmark the same route at both presets before changing the physics rate.

## Harbor Run on macOS, 2026-12-12

Apple M5 Pro, macOS 27.2.1, Godot 4.7.2, 1280 × 720, Quality, night rain and audio enabled. Each row covers a rendered automated lap including countdown. Times measure intervals between process frames. They include waits for the display.

| Renderer | Mean FPS | p95 ms | p99 ms | Maximum ms | Frames over 33.33 ms |
|---|---:|---:|---:|---:|---:|
| Metal 4.0 Forward Mobile | 59.05 | 17.72 | 18.22 | 1020.95 | 2 |
| OpenGL 4.1 Compatibility | 59.93 | 17.68 | 18.14 | 83.22 | 3 |

The Metal stall recurred during a separate sampled run. The main thread was waiting in CAMetalLayer nextDrawable. Compatibility is the default because it avoided that long pause in this comparison. Occasional missed frames remain. These runs do not establish thermal stability or performance on other Macs.

Run `./run.sh --script route_test.gd` for the default renderer. To compare Metal, run `./run.sh --rendering-method mobile --rendering-driver metal --script route_test.gd`.

## Updated district run

With the revised wet-road shader, traffic audio and vehicle contact shading, a rendered Harbor Run on the Apple M5 Pro, OpenGL 4.1 Compatibility, 1280 × 720, Quality at night averaged 59.75 FPS over 3,934 process intervals. The 95th percentile was 17.34 ms and the 99th was 17.89 ms. Six frames exceeded 33.33 ms and the longest took 143.95 ms. See artifacts/mac-route.log. This source run preceded the final near-stop gear change guard. The fixed-clock regression after that change reproduced the same checkpoint times. Capture harness timings include screenshot readback and are unsuitable for benchmarking. No iOS performance data is available.

## Dispatch screen checks on Linux

The 1280 × 720 software OpenGL check with Mesa llvmpipe under dummy X11 reported 465 draws on the order board, 341 on the rainy approach and 312 at the daytime yard. Short fixed-step captures reported 1–2 FPS during concurrent headless testing. These are inspection frames, unsuitable for hardware comparisons. See artifacts/dispatch-render.log. No Apple benchmark was repeated for this revision.

## District map and destination captures

Godot 4.7.2, Linux x86_64, 1280 × 720, Mesa 25.0.7 llvmpipe OpenGL compatibility renderer, local dummy X display. Capture samples reported 637 draws for the paused map, 310 for the fuel approach, 239 at the pumps, 211 at Drift Crew and 183 at the arena. Reported throughput was 1–2 FPS during a parallel regression run. This host uses CPU rendering and a fixed-step capture script. Neither these frames nor the headless route time measures target-device throughput. V-Sync was unavailable. Raw output is in artifacts/navigation-render.log.

## Mission IV

The Linux graphical Network check used Mesa llvmpipe Compatibility and a fixed 13 FPS simulation argument for capture. This is not a measured frame rate. No sustained mobile or server throughput figures. Full state is returned after each command and polled every 20 seconds in practice. Profile long histories and lock contention before increasing population.

## Mission V

In backend run node bench.mjs with a dedicated DATABASE_URL. Ten simultaneous drivers bought one alloy each for ten rounds. Baseline 189 commands/s, p50 29.86 ms and p95 69.94 ms. Initial row-lock build 351/s, p50 22.78 ms and p95 36.10 ms. Mean response sizes 2457 and 2516 bytes. Single local runs before final UI and projection edits. See artifacts/mission5/before.txt and after.txt. No production capacity inference or sustained Apple profiling.

## Mission VI • Metal Forward+ default on macOS (2026-12-14)
Apple M5 Pro, macOS, Godot 4.7.2, 1600×900, Dummy audio, full Harbor Run via route_test.gd:
* Metal 4.0 Forward+: 60.00 FPS, p95 17.70 ms, p99 18.17 ms, max 23.27 ms, 0 frames over 33.33 ms, physics monitor 3.78 ms.
* OpenGL 4.1 Compatibility: 59.80 FPS, p95 17.72 ms, p99 18.19 ms, max 106.63 ms, 11 frames over 33.33 ms, physics monitor 1.04 ms.
The earlier pauses were measured on Forward Mobile, not Forward+. macOS now defaults to Forward+ (project.godot feature overrides) with SSR, SSAO, SSIL, ACES tonemapping, MSAA 4x plus SMAA and an 8192 shadow atlas; pavement.gdshader darkens and glosses wet asphalt when hifi=1. Other platforms keep their renderers. look_test.gd captures fixed views; references in artifacts/mission6/look-*.jpg. Thermals over long sessions and older Macs are untested.

### Correction and lighting pass (same day)
The single clean Forward+ run above was not representative. Repeated full Harbor Runs on the same M5 Pro (desktop apps open) show an occasional stall of about 1.0 s on Metal Forward+, in roughly half the runs, at varying points; the previous commit (e70bac9) reproduced it in 2 of 3 runs, so it predates the lighting pass. The fixed ~1 s length matches the Metal drawable wait recorded in KNOWN_ISSUES.md. Compatibility showed no 1 s stalls but 7–11 frames over 33 ms and maxima of 107–122 ms per run. Tried without success: omni instead of spot lights, no sky reflections, light_size 0, constant light visibility, swapchain_image_count 4. Some runs on both renderers had 200+ slow frames, consistent with background desktop load.
Lighting pass: lamp() now records lights in world space (they were stored in block-local coordinates, so every intersection lamp lit the area around Motor Works and the roads stayed dark). Forward+ uses up to 24 downward spot lights placed under the lamp lenses, a night sky for reflections, tighter glow levels, glass with real reflections, and a roughness floor of 0.2 on wet asphalt to stop specular hot spots.
