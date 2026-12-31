# NEON COAST

## Play in your browser

Choose **Play** or press **Enter**. The first load may take a moment while the browser starts WebGL 2. You start on foot beside the turquoise sports car. Press **E** to get in, then hold **W** to drive. Press **P** or use the pause icon for controls and restart. Use **Graphics** on the title screen or pause menu to choose **Low**, **Medium** or **High**. Click the game to use mouse look. Press **Esc** to release the pointer.

On touchscreens, turn the device sideways. Tap **Enter** beside the Vela GT, then hold the up arrow. Steer with the left and right arrows. Hold the down arrow to brake and reverse. Tap **Recover** if stuck. Drag across the game to look around. The browser starts on Low. In Controls or Pause you can switch presets, turn rain on or off, and advance the time of day.

To keep a copy, choose **Download game** and extract the ZIP. The top-level NEON-COAST.html contains the engine, game and art. Open it in a modern browser with WebGL 2 and gzip DecompressionStream support. Some managed browsers restrict local HTML. In that case, use the hosted link or serve the extracted folder on localhost with `python3 -m http.server 3000 --bind 127.0.0.1` and visit http://127.0.0.1:3000/NEON-COAST.html.

## Last Flight

You have **90 seconds of driving and pursuit time** to make the last departure from Aura Skyport. The clock starts the first time you enter the turquoise Vela GT. Collecting another car will leave the clock at 01:30. The gold diamond on the minimap marks the active goal. Watch for numbered rings and turn directions above the road.

1. **Pier 6** — Drive straight north along the waterfront. Ease off the accelerator before the right turn at the first junction after the ring.
2. **Solaris** — Drive east across the city. Pass the second ring, then turn left at the far end of the boulevard onto Coast 07.
3. **Coast 07** — Cross the third ring to alert Aura Coast Patrol. Accelerate north and use the airport turn to break sight. Stay out of sight until the search bar fills. If you are spotted again, the search countdown resets.
4. **Aura Skyport** — Turn left onto the airport road. Once the patrol is clear, drive the same Vela GT through the gold terminal ring. You can cross at speed.

Getting out of the car leaves the clock running. Get back in to continue. A warning sounds each second for the last ten seconds. Running out of time or being intercepted ends the attempt. Press **R** at any time during play or choose **Restart** on either result screen. After a win, press **Enter** or click **Free drive** to keep exploring.

For the original **Midnight Relay**, choose **Controls → Play Midnight Relay** on the browser title screen, or launch Godot with `--relay` after the double dash. This separate mission asks you to collect a signal case, evade the patrol and stop inside the airport ring.

## Run the original desktop project

Import NeonCoast/project.godot in the standard desktop edition of Godot 4.4 or newer. Open the project and press **F5**. The district generates at runtime. From the directory containing NeonCoast you can also run `godot --path NeonCoast`. Choose a preset with `--low`, `--medium` or `--high` after the double dash. For example, `godot --path NeonCoast -- --medium --rain` starts with rain. The earlier `--lite` switch still works.

## Controls

| Input | Action |
| --- | --- |
| W / S | Accelerate / brake. Hold S to reverse after stopping |
| A / D | Steer |
| Space | Handbrake. Steer while holding to slide. Release to restore grip |
| F | Recover upright on a nearby clear road without restarting the mission |
| E | Enter a parked vehicle or exit when nearly stopped |
| Mouse | Look around. Chase camera recenters automatically |
| WASD / Shift / Space on foot | Walk / run / jump |
| G | Cycle Low, Medium and High |
| B | Toggle rain, wet roads and heavier fog |
| T | Advance the sky to the next time of day |
| M | Toggle engine, skid, impact and mission sounds |
| Esc / click | Release / capture pointer |
| R | Restart the district and mission |
| Enter after success | Continue in free drive |
| P in browser | Pause or resume, including the mission timer |

## Sunset and weather

The sun moves continuously through sunset, night, dawn and day. A complete loop takes about 8 minutes 44 seconds of simulation. The horizon changes more slowly during golden hour. Rain fades in and out over two seconds. It darkens the sky, brings in coastal haze and adds wet road reflections without affecting the handling model.

| Preset | Draw distance | Lighting |
| --- | ---: | --- |
| Low | 194 m | Contact shadows and batched streetlight pools |
| Medium | 317 m | Soft nearby directional shadows and two local lights |
| High | 510 m | Two shadow cascades, four local lights and full palm detail |

Use Low for software rendering. See [PERFORMANCE.md](PERFORMANCE.md) for real measurements, rendering limitations and instructions for the included benchmark.

## Aura Coast Patrol

In Last Flight, the third ring triggers an alert. In Midnight Relay, collecting the signal case triggers it. In free drive, travelling above 122 km/h for three seconds can trigger another response. The nearest patrol unit switches on its light bar and pursues you. Three blue dots on the minimap show patrol cars. Pink dots show responders. During a search they turn gold and a gold outline marks the last sighting.

| Alert | Time in sight | Patrol cars assigned | Top pursuit speed | Sight range | Stay unseen |
| --- | --- | --- | --- | --- | --- |
| 1 | Initial alert | 1 | 68 km/h | 78 m | 4 seconds |
| 2 | 9 seconds | 2 | 86 km/h | 88 m | 6 seconds |
| 3 | 18 seconds | 3 | 108 km/h | 100 m | 8 seconds |

Keep moving. A patrol can intercept you if it stays within 5.8 metres with an unobstructed view for three continuous seconds while you are on foot or driving below 22 km/h. Accelerate or get away to break the hold. **F** only recovers the player vehicle. It never relocates the police.

To escape, break contact with every responding car. Turn a corner behind a hotel or accelerate along a clear straight. While searching, units drive to your last known position and sweep adjoining roads. They cannot update that position until someone sees you. Being spotted resets the escape countdown. The alert clock pauses while hidden. After a successful escape the patrols return to their circuits.

## Vehicles

The five marked parking lots each have all three vehicle types. The instrument panel shows the model, automatic gear, rev bar, speed in km/h and slide indicator. Try tapping the handbrake mid-turn and countersteering as you release it.

| Model | Top speed | Handling |
| --- | --- | --- |
| Vela GT coupe | 140 km/h | Fastest on the outer circuit, moderate grip |
| Pico RS hatchback | 122 km/h | Quick launch, strongest brakes and tightest steering |
| Roca XT pickup | 130 km/h | Soft springs, wider turns and better traction on sand |

## Explore

North is up. The white arrow shows camera heading, turquoise dots mark parked cars, gold marks the objective and pink tracks pursuing cars. Pink rings mark Pier 6 and Halo Arena. White diamonds mark the Solaris tower and Beacon Cay lighthouse.

Follow the western boulevard past the resort hotels and Pier 6. Head south over the coral cable bridge to Beacon Cay. Round the lighthouse and cross the blue arch to join the eastern expressway. Pass the airport and follow North Bend back to the beach. The continuous circuit is about 1.7 km long.

## Implementation and verification

The bounded district spans 330 by 718 metres including the inlet. Modular scenery uses spatially grouped MultiMeshes, distance-limited details and simple collision shapes. The waterfront, sky, models and audio are procedural. Text uses Godot's built-in fallback font. Buildings are exterior scenery. Pedestrians follow short sidewalk circuits and wait at designated crossings. They have no physical collision bodies. Civilian drivers slow to a stop and take turns using a shared junction reservation. A player parked across a lane can hold up traffic. Normal patrols follow circuits, with A* road routing on the grid and both bridges, local bypass probes and a reversing manoeuvre for obstacles. These are arcade agents and may hesitate in tight spaces. The population is fixed at startup. There are no chase reinforcements spawned on screen. Distant pedestrians update less often, while physics keeps vehicle collisions active. Sight, route planning and light flashes use separate update intervals. The arcade controller uses a swept upright hull, tyre slip and spring-damped wheel contacts. It does not simulate rollovers or permanent damage. The engine_changed and impact signals in chassis.gd provide hooks for replacing the generated sounds.

Run the checks from inside NeonCoast with a standard Godot editor binary.

```sh
godot --headless --fixed-fps 60 -s motion.gd
godot --headless --fixed-fps 60 -s test.gd
godot --headless --fixed-fps 60 -s route.gd
godot --headless --fixed-fps 60 -s district_test.gd
godot --headless --fixed-fps 60 -s handling_test.gd
godot --headless --fixed-fps 60 -s pursuit_test.gd
godot --headless --fixed-fps 60 -s traffic_test.gd
godot --headless --fixed-fps 60 -s visual_test.gd
godot --headless --fixed-fps 60 -s flight_route.gd
godot --headless --fixed-fps 60 -s flight_route.gd -- --careful
godot --headless --fixed-fps 60 -s flight_route.gd -- --careful --delay
godot --headless --fixed-fps 60 -s flight_test.gd
```

The Last Flight route runs use keyboard events from the starting position with normal vehicle physics, traffic and patrols. They check actual sightings, police search, escape, victory and a fresh restart. In Godot 4.4.1 at 60 physics ticks per second, the first two runs finished in 23.13 and 31.22 seconds of simulation time. The third run waited 53 seconds in the car before driving and finished at 84.22 seconds with 5.78 seconds left. Both slower runs also test free drive. These are automated results. The separate boundary tests place the car at specific locations to check gate order, early airport arrival, interception and recovery after failure. They also verify the 5,400-tick deadline, re-entry and the seven generated sound cues.

The checks cover walking, jumping, interactions, alert escalation and capture, a complete mission drive with traffic, parking access, footways, intersection turns, high-speed laps in both directions, and handling and recovery for all three models. The scripted road-clearance tests isolate the static district from traffic. The expressway chase uses scripted vehicle speeds. The pursuit fixtures also isolate each alert level to check sight loss, reacquisition, last-known positions, all three cooldowns, pin interruption and capture, recovery and a parked-car detour. The two-minute traffic check measures full stops, maximum waits, navigation, initial camera placement and average simulation cost. Its CPU timing excludes rendering.

## Rebuild the browser release

Install Godot 4.4.1 and the matching official export templates. In the extracted directory run the following commands. The custom HTML shell is in NeonCoast/web, and package.py copies the menu assets, generates precompressed files, embeds the standalone edition and creates the download archive.

```sh
mkdir -p output/web
godot --headless --path NeonCoast --import
godot --headless --path NeonCoast --export-release Web
python3 NeonCoast/web/package.py
python3 -m http.server 3000 --bind 127.0.0.1 --directory output/web
```

Browse to http://127.0.0.1:3000/. Deploy the contents of output/web together on any static host serving .wasm as application/wasm. The export uses single-threaded WebAssembly and needs no cross-origin isolation. The optional .gz copies require a server that sets Content-Encoding correctly. The original uncompressed files work without special compression settings.

Built with [Godot Engine](https://godotengine.org/license/). The web title uses Barlow Condensed Black Italic under the SIL Open Font License in web/font-license.txt. The title image is a render of the game itself.
