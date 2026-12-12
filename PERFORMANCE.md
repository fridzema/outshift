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

See artifacts/render.log. This host falls well below real-time targets. Fixed-time headless tests do not measure display throughput. GPU timing, thermal behavior, frame percentiles and physical Apple devices are unmeasured.

Quality caps at 30 FPS with full resolution, 72 m shadows, 1,400 rain particles, six nearby lights and 65 m traffic activation. Performance targets 60 FPS with 75% 3D scale, 39 m shadows, 520 particles, four lights, reduced trees and 45 m traffic activation. The performance preset has not been benchmarked. Both use a 100 Hz simulation, sleeping props, a fixed traffic population, batched detail meshes, 88 reusable tire marks per car and bounded geometry visibility.

F3 displays FPS, process time, draws, active physics objects, engine static memory and visible agents. Next profile GPU overdraw, shadow casters, UI cost and parked vehicle raycasts on representative hardware. Benchmark the same route at both presets before changing the physics rate.
