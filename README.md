# Starfall

An offline action RPG set in the suspended courtyards of **The Shattered Spire**. You play the Night Courier. The first enemies wait for your first move.

## Courier visibility · v0.4.2

Android now sends a finished colour image to a separate sprite layer in addition to the sorted world draw. If the live renderer is unavailable or returns an empty body, the game has 1,776 independent animation frames covering sixteen directions and three swords.

If the courier disappears on your device, turn on **Pause → Settings → Safe sprites**. This draws those frames above the scenery and remembers the selection. It uses a fixed outfit per sword and a reduced set of poses. Turn it off for live cloth, wardrobe changes and continuous rotation. Install over v0.4.1 to keep your progress.

## Turning the blade

Drag the courier in Pause, the Wardrobe or the defeat screen to turn and tilt the view. Open **Armory** to watch the three-hit chain and counter for any blade. Pause the move or drag the timeline to an impact, then rotate the courier to study the grip. Change swords to compare the same point in a strike.

Choose **Inspect** for the blade alone. Drag to turn it and tap to give it a quarter turn around the grip. **Moves** returns to the courier.

## Through the Spire

Break the siege at the Broken Stair. Restore the seals in Orchid Vault and the Ember Choir in either order. The path to the king opens when both seals are lit and the guardian of the Crossing falls. Step through the arch behind the throne to finish.

The map has eight islands and three small aeries. Select a destination on the map to pin it. There are several reasons to leave the main path.

- Carry three letters for **the Night Post**. Once a court is clear, stand beside Mara at the Broken Stair, Sena in Orchid Vault or Orso at the Ember Choir. Open Journey and choose Letters to find them on the chart. The illustrated letters stay in your archive on future journeys. Deliver all three in one journey and accept the invitation at Daybreak to see **The First Dance**. Tap the sky to send lanterns over the city.
- The Star Lotus in **the Quiet Garden** restores health, refills your flasks and grants a blessing. Stand quietly by the tree after it flowers.
- Echo Iona’s song in **Bellwater** to earn Tidesilk and the Glassreed estoc.
- Release Oryn from **the Wreck of Dawn** to earn Stormwake and the Stormkeel falchion.
- Master the ten attacks in Field Guide practice to earn the embroidered **White Crane** mantle.
- Look for the three stranded moths in the **aeries**. Rescue all three in one journey to earn the Lanternmoth mantle.

Inspect and equip blades in the Armory and change mantles in the Wardrobe. You keep earned equipment across journeys. Cleared courts, discoveries and outstanding blessing choices save locally. Defeat returns you to a checkpoint. After victory, Ascend keeps your blessings for a tougher run.

On an Ascent, three guardians summon **the Unsent**. A sealed letter unfolds into a stranger carrying your own weapon. Stand your ground and press Sword as the diamonds reach the gold band. A clean clash sends the letter back into the guardian and readies a counter. You can also dodge or walk clear of the red inlay.

## Combat

The defeat page names the move that caught you. Study opens the field guide on the foe who landed the blow, even for a projectile already in flight.

Open the **Field guide** from Journey, How to play, or the defeat screen. Turn any of ten creatures with a drag, A and D, or the controller bumpers. Drag along the timeline to study a strike. The amber mark shows when the attack lands or the projectile leaves the hand. Space or the controller’s X button freezes the pose.

Choose **Practice** to try the attack in a safe encounter. Press Space, press X on a controller or tap the scene as the diamond enters the gold band. Press again to land a counter when one is ready. You can practise in slow motion or at full speed. Returning to the journey restores the paused fight exactly where you left it.

Hold your sword button for a three-hit chain. The third cut is critical. Starcut sweeps across groups, Glassreed makes quick thrusts with a second strike, and Stormkeel breaks guards and calls lightning. Ruin Shards raise attack power. Land hits to restore energy.

Watch the floor when an enemy commits to an attack. Step out of the mark or dodge just before contact to recharge Veil Step, regain energy and ready a counterstrike. Face an incoming shot and meet it with the middle of your swing to return it to its caster. A glancing block shatters it. Cut the silken thread of a diving Spindle before it springs to interrupt its dive. In the Ember Choir, watch the firebird’s shadow and cut as the bird dives. A critical hit or a flank can break a spear guard’s buckler. Meet the spear or the Hollow King’s sweep with your blade to turn the blow. Centred contact readies a counterstrike. Dodge his overhead strike. Break a boss’s teal gauge to interrupt the attack and deal extra damage.

| Action | Touch | Keyboard and mouse | Controller |
| --- | --- | --- | --- |
| Move | Drag on the movement side, gently to walk and farther to run | WASD or arrows, hold Shift to walk | Left stick or D-pad |
| Aim | Tap a target on the action side or use assisted aim | Mouse | Right stick |
| Sword | Hold the sword | J or left mouse | X or RT |
| Veil Step | Swipe on the action side or tap the bird | Space or right mouse | A, B or LT |
| Crimson Flask | Red bottle | Q | LB |
| Shard Fan | Violet shards | K | RB |
| Sunburst | Radiant star | L | Y |
| Map | Tap the minimap | M | View |
| Pause | Pause icon | Esc | Menu |
| Choose a blessing | Tap a card | 1, 2 or 3 | D-pad and A |

With **Hints & trail** on, the first fights highlight the flask at low health, Sunburst near a group and Shard Fan across a clear lane. Each hint retires when you use that action or see the full tip.

In **Settings**, choose **Arrange touch controls** to move an action, tap two actions to exchange them, or switch sides. The joystick follows your first touch on the movement side. Size and layout persist across journeys.

**Settings** includes optional vibration for Android and supported controllers. Short pulses distinguish blade contact, counters, spells and incoming hits. Vibration starts off.

**High refresh** raises the game’s limit from 60 to 144 frames per second. VSync stays on. Your display and device determine the actual rate, and higher rates can increase battery use.

**Frame times** shows gameplay timing on your device. The line, peak and 95th percentile cover up to 144 recent frames. The six small figures show average milliseconds spent in selected parts of the game script, including simulation, preparing the scene, issuing drawing commands and painting the HUD. They exclude driver and system work. GPU time is for the main viewport when the driver reports it. A dash means no reading. Opening a menu clears the history. Measurements stay on your device.

## Running the project

Open `project.godot` in Godot 4.7.2 and run the main scene. The Android package uses ARM64, landscape orientation and the application ID `com.jpcpais.starfall`. Starfall has its own save directory and needs no network access. Keep Android release signing credentials outside Git.

After importing, run `bash tests/run.sh` on Linux. Each Godot check uses its own temporary user directory. When sharing a machine with a video recording or an export, `STARFALL_TEST_TIMEOUT=150 bash tests/run.sh` allows up to 150 seconds per process. The checks include combat contacts and evasions, cover, movement, controls, navigation, save upgrades, side quests, alternate equipment, the journey to the king and cold startup. For a pixel-by-pixel check of characters and scenery run `python3 tests/artwork.py`. On a desktop display run `STARFALL_TEST=1 godot --audio-driver Dummy --script tests/relief.gd` to check steel and depth against rendered pixels. Run `STARFALL_TEST=1 godot --audio-driver Dummy --script tests/stone.gd` to compare packed and uncut terrain at eleven resolutions.

### Android character rendering

The two libraries in `native/` are built from `tools/print.c` with `bash tools/build_mobile.sh` (Godot 4.7.2, Clang 19 and LLD on x86-64 Linux). ARM64 Android uses the image renderer by default. To exercise it on Linux after importing the project, set `STARFALL_RASTER=1`. Run `STARFALL_TEST=1 STARFALL_RASTER=1 godot --rendering-driver opengl3_es --audio-driver Dummy --script tests/visibility.gd` on a display to compare the mobile image against the desktop viewport across all six mantles and three swords.

Rebuild the backup frames with `godot --headless --script tools/safety.gd` after rebuilding the renderer. To check the independent sprite when the main canvas is hidden, run `STARFALL_TEST=1 STARFALL_RASTER=1 XDG_DATA_HOME="$(mktemp -d)" godot --rendering-driver opengl3_es --audio-driver Dummy --script tests/dropout.gd`. Use `STARFALL_RASTER=frames` to simulate a missing extension.

### Full touch playthrough

Run `STARFALL_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy --script tests/expedition.gd` to play from the cover to the optional ending. To exercise the window transform on a display, replace `--headless` with `--resolution 1600x720`. The test uses taps, drags and held actions. It checks all eight courts, three aeries, the garden encounter, three deliveries and the lantern release. It refuses to open an existing checkpoint.

## Art and sound

The original artwork and audio are included. Rebuilding them is optional. The generators in `tools/` run from the project root and use Python, Pillow, NumPy, SciPy, zstandard, DejaVu Sans Condensed Bold and FFmpeg with libvorbis.

- `tools/motion.py`, `tools/jointwork.py` and `tools/clearance.py` solve the courier’s movement in three dimensions. `tools/folio.py` packs 667 poses per sword and a cache of sixteen projections per pose. In play, `poses.gd` interpolates the joints and projects at the actual facing. The hand, edge, contact tests and trail share the same transform.
- `tools/raiment.py` and `tools/blades.py` build the courier, six outfits, three weapons and their palettes. `studio.gd` renders into a small depth buffer. The ink pass reads each surface’s material, depth and lighting to keep crisp pixel edges through a turn.
- `tools/watch.py` and `tools/fauna.py` build the enemy, projectile and companion models. `tools/courier.py` packs the animated title portrait in interchangeable layers. `tools/pigment.py` stores the remaining painted animations as lossless palette indices.
- `tools/fieldbook.py` binds the six stages and ten enamel portraits. The interactive field guide renders the combat rigs with a separate clock.
- `tools/nightpost.py` models the three keepers. `tools/dispatch.py` folds the letters into paper swallows. `tools/letters.py` draws the stationery, signatures and three scenes from the letters.
- `tools/salon.py`, `tools/waltz.py` and `tools/candle.py` draw the balcony, dancers and lantern release. `tools/valse.py` scores the first dance in three-quarter time.
- `tools/plan.py` defines the shared ground plane for navigation, paving and the chart. The scenery, lighting and water layers share this projection.
- `tools/masonry.py` packs the stonework into 120 sections with one-pixel margins. A single fixed mesh renders them in the game. Keep `paving.png` for editing and run the packer again after changing it. `tools/paving.py` does this automatically.
- `tools/houselights.py` reads the finished stonework after `tools/paving.py` to cut out the visible glass. The windows relight as a district recovers, with silhouettes passing behind the mullions.
- `tools/music.py` and `tools/resonance.py` generate the score and its synchronized combat accompaniment. The game mixes them with spatial effects and local ambience. `tools/tempered.py` blends isolated Sound recordings of steel, glass, wood and air with the synthesized impacts. `tools/tempered.npz` holds the source samples. Only the finished sounds ship.

Godot and third-party notices are in `GODOT-LICENSE.txt` and `GODOT-COPYRIGHT.txt`. Cinzel and Barlow Condensed font licenses are in `fonts/`.
