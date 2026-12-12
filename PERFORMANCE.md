# Performance evidence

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
