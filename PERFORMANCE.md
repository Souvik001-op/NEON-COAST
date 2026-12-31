# NEON COAST rendering notes

## What was measured

The cloud computer provides two CPU cores and no hardware GPU. These short runs used Godot 4.4.1 with the OpenGL compatibility renderer, Mesa llvmpipe, a virtual X11 display, a 960 × 540 output window and VSync disabled. Low is the recommended setting here. Results will vary on real GPUs and in browsers.

Each shot moves the car and camera through a short section of the district with AI, lighting and the HUD active. Simulation steps are fixed to 1/60 second for comparable motion. Elapsed time comes from the wall clock between rendered frames. The test drops six warm-up frames and measures 18 frames at each of four locations. Overall FPS divides all 72 sampled frames by their combined elapsed time. Frame-time p95 is the 95th percentile of individual samples. Screenshots are saved outside the timed intervals.

| Build | Sunset boulevard | Downtown at night | Daytime bridge | Beach at sunset | Overall FPS | p95 frame time |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original Lite | 12.6 | 16.3 | 21.7 | 22.7 | 17.3 | 84.4 ms |
| Original native settings | 1.8 | 1.6 | 3.5 | 4.7 | 2.4 | 664.9 ms |
| Low | 27.6 | 27.7 | 30.5 | 35.9 | 30.1 | 40.7 ms |
| Low with rain | 24.4 | 25.0 | 34.2 | 39.2 | 29.5 | 47.0 ms |
| Medium | 13.0 | 13.8 | 20.3 | 22.3 | 16.4 | 82.4 ms |
| High | 7.5 | 5.6 | 9.8 | 14.9 | 8.3 | 191.6 ms |

These numbers describe a preset comparison. Original Lite used 64% linear internal resolution, Low used 50%, Medium 78% and High 100%. The previous native default used 2× MSAA. Current presets use single sampling. The UI stays at output resolution. Timing varies between runs, especially on shared CPUs. The final shoreline adjustment also received a separate Low check at 32.0 FPS overall. A steady 30 FPS is not guaranteed.

## Browser check

Playwright drove Chromium at 960 × 540 under ANGLE and Mesa llvmpipe. Twenty requestAnimationFrame intervals during acceleration averaged 9.5 callbacks/s on the previous build and 11.5 on the updated Low build in the first comparison. This measures browser animation cadence, which includes browser overhead and can differ from GPU presentation. The software WebGL path remains slow. Use a hardware-accelerated browser or run Godot directly. Switching to a preset for the first time may pause briefly for shader compilation.

## What changed

A diagnostic run hiding static scenery lifted the original Lite boulevard sample to 41 FPS. A separate test on the revised build showed that full palm crowns still cost about 16,000 triangles in that view. Both checks were temporary probes. The final game keeps the scenery.

- Thin horizontal road markings and paving use a single upper face. Tower windows retain only exposed faces. Repeated geometry is batched by material, detail level and district tile.
- Palm fronds have three mesh resolutions. Low uses approximate per-vertex lighting for most static props, contact shadows under cars and batched lamp pools. Medium and High add soft directional shadows and two or four pooled nearby lights.
- All levels share a procedural texture for clouds, asphalt, water and sand. Rain uses one instanced draw with 470, 920 or 1,450 streaks. Road light streaks and vehicle beams are stylized approximations.
- The number of decorative instances increased from 13,263 to 14,965. Static collision primitives remained at 430. In the boulevard sample, triangles fell from 77,121 on Lite to 36,359 on Low.
- Daylight, rain and graphics changes leave vehicle grip, collision, traffic, pursuits and mission logic unchanged. Weather is cosmetic.

## Reproduce the native check

Run these commands in the NeonCoast directory with a graphical display and the Godot 4.4.1 editor binary. Use the same output resolution, driver and thread count when comparing results. The optional shots flag writes screenshots to the Godot user data directory. A headless run cannot measure graphics.

```sh
godot --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 60 -s render_bench.gd -- low shots
godot --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 60 -s render_bench.gd -- medium
godot --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 60 -s render_bench.gd -- high
godot --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 60 -s render_bench.gd -- low wet
```
