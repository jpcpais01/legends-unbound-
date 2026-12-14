# Legends Unbound

**[Download the latest Android APK](https://raw.githubusercontent.com/jpcpais01/legends-unbound-/android-apk/LegendsUnbound.apk)** · [GitHub Releases](https://github.com/jpcpais01/legends-unbound-/releases/latest)

Open the APK on an ARM64 phone with Android 7.0 or later. This is a debug-signed test build.

![Dawnwild gameplay in Legends Unbound](docs/sunspire.png)

An offline, landscape action RPG for ARM64 Android. Explore two connected regions with 24 named locations, 27 enemy camps, eight bridges and six treasure chests. The Dawnwild opens into Nightfall Vault. Defeating the Hollow King and entering his gate lets you start a harder cycle.

![The crossing into Sunspire](docs/crossing.png)

## Play

- Walk up to both shrines in either order to restore health and awaken the region’s king. Kill him and enter the gate. You can bypass enemy camps or search the side trails for treasure.
- Tap the compass beside the bag (M) to pause and see your route. Tap anywhere to close the map. A gold arrow points along the path. Light blue water at low banks is shallow enough to wade through. Use the bridges to cross the deeper channels.
- Steer with the left stick or WASD. Travel at any angle and ease the stick back to slow down. Push farther to go from walking to running. During an attack the hero turns toward a nearby target and can keep facing it while backing away.
- Hold the large button (J) to chain attacks, or tap up to 170 ms before recovery ends to queue the next strike. Slide around the target while striking, or release attack and run past a pack. Use the rod or bow for ranged attacks.
- The blue button (K) triggers the equipped weapon skill. The upper button (L) triggers the cape special. Dodge the expanding red markers before they fill.
- Loot flies to the hero. The bag (I) opens the Relic Vault and pauses the fight. Choose a slot, then tap an unlocked item. Duplicate drops improve its rank. Bosses drop two weapon ranks.
- Use pause (P or Escape) for controls and sound. Death repopulates camps and returns you to the last shrine you lit in the region. Opened chests and lit shrines stay cleared for that run. Equipment, kills, completed cycles and sound preference are saved locally in user://relics.cfg. Closing the game starts the next session at the Dawnwild entrance.

![Routes across the Dawnwild](docs/routes.png)

## Develop

Use Godot 4.7.2 Standard, GDScript and the Compatibility renderer. Open project.godot and press F5, or run these from the project root on Linux with Godot on PATH.

```sh
godot --headless --import
./tests/play.sh
godot
```

The test uses a temporary Linux data directory. It checks the 16 facing sectors, sprite bounds, planted feet, level soles, stride cadence, hip motion, stopping after reversals, strike timing and queued taps at four frame rates, movement while attacking with every weapon, both regions on foot, objective connectivity, water collision, chest and checkpoint state, loot persistence, equipment skills, defeat and retry.

With a graphical display, run the following checks from the project root.

- `./tests/layout.sh` checks inventory redraws and input across six landscape aspect ratios, grass contact and recovery, and map and bag access after the camera moves. It also checks gate framing, unlocking and camera tracking during combat in both regions.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 -s tests/skills.gd` renders all nine skills in both regions, checks damage, light and wave state, and verifies cleanup after reset.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/motion.avi --fixed-fps 60 -s tests/motion.gd` runs a scripted walk, turn, run and moving sword combo.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/abilities.avi --fixed-fps 30 -s tests/abilities.gd` stages the six weapon skills and three cape specials with captions.
- `XDG_DATA_HOME="$(mktemp -d)" godot -s tests/capture.gd` writes reference frames in /tmp.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/reel.avi --fixed-fps 30 -s tests/reel.gd` records a scripted showcase. It follows the hero under the oaks, across the bridge, up to the open gate and into a staged Nightfall guardian fight.

## Game code

- exploration.gd reads the navigation field. Enemy paths, route guidance, the map and terrain collision use the same 16-pixel grid. The stick controls continuous movement.
- grove.gd groups scenery in spatial buckets. Only the visible area and overlapping crowns enter the draw list. Wind and contact tip grass from its roots. Foreground canopies fade around the hero.
- battle.gd owns the simulation, follow camera, encounters, targeting and input. arena.gd draws the depth-sorted actors, effects and controls over the animated ground shader.
- footwork.gd keeps each supporting foot at its planted position, predicts the other foot’s landing and solves each knee in 3D before projecting it onto the sprite. The pelvis dips as the legs extend. The heel lifts first during a stride and the boot settles flat on contact, triggering a footstep sound.
- magic.gd draws effects grounded in the world. Cracks and sigils sit under the combatants. Fire, ice, waves and projectiles share the character depth sort. The shaders share up to four local lights and use whole-pixel refraction along an expanding wave.
- gear.gd defines 17 items in five slots. sound.gd generates short combat sounds once and plays the looping scores.

## Code-drawn art

![The open gate to Nightfall Vault](docs/gate.png)

![Battle in Nightfall Vault](docs/nightfall.png)

The runtime loads precomputed pixel art. The image builders use geometry, palette ramps, and seeded noise, with no source images. Cinzel is distributed under the included SIL OFL.

- `tools/wilds.py` builds two 4096 × 2688 landscapes using stonework and ornament primitives from `tools/sanctuary.py`. The game loads one landscape at a time. Its alpha channel stores water depth. The ground shader refracts submerged stones and bridge reflections, adds moving caustics, foam and a wake. The ground and scenery share `art/skylight.gdshaderinc` so shafts of sunlight and moonlight move across the landscape and the objects above it.
- `tools/ancients.py` draws each oak with tapered, curved limbs, ridges of bark, roots, moss and clusters of leaves. `tools/cathedral.py` draws the carved pillars, winged sentinels, gates, bridges and smaller stonework.
- `tools/wilds.py` packs the scenery into a separate sprite sheet, places the props and checks that every objective is reachable. The older standalone sanctuary backgrounds remain reproducible and are excluded from Android exports.
- `tools/draw.py` projects articulated figures from local coordinates. The hero and four enemy types have 16 facings, 22.5° apart. Each hero facing has eight idle frames, 16 walking frames, 20 running frames and five 19-frame actions covering cuts, return swings, thrusts, spellcasting and bow draws. The frame table stores the wrist position for each pose.
- Three single-channel sprite sheets share identical pieces across poses. `art/actors.gdshader` looks up the palette and applies rim light and local flashes. The knee plates and boots each have 16 views per equipment style. The feet can animate independently of the torso during an attack.
- `tools/magic.py` bakes 157 pixel sprites into a single sheet. The frame table records the ground anchor of each trimmed sprite, including separate near and far halves for Tidal Heal.
- `tools/icon.py` draws the sun lion, its starry background and the silhouette for Android themed icons.
- `tools/metal.py` draws the interface medallions. The Relic Vault displays equipped gear on a larger character model.
- `tools/music.py` synthesizes the music with NumPy and ffmpeg.

![Six weapon skills and three cape specials](docs/abilities.png)

![Sixteen views of the hero](docs/facings.png)

![Equipped hero in the Relic Vault](docs/vault.png)

The baked assets are included in Git. From the project root, regenerate the visuals with Python, Pillow, NumPy and SciPy.

```sh
python tools/draw.py
python tools/magic.py
python tools/metal.py
python tools/icon.py
python tools/sanctuary.py
python tools/wilds.py
./tests/rebuild-art.sh
```

The check rebuilds the images and frame table in an empty directory and compares them byte for byte. For exact rasterization this build used Python 3.12.14, Pillow 13.0.0, NumPy 2.3.5 and SciPy 1.17.0.

## Android

Install matching Godot templates. In Godot editor settings configure the Java SDK, Android SDK and a local debug keystore. The tested toolchain used OpenJDK 21, Android platform 36, build-tools 36.0.0 and platform-tools. No Gradle project or external Godot plugins are required.

```sh
mkdir -p ../build
godot --headless --export-debug Android ../build/LegendsUnbound.apk
apksigner verify --verbose ../build/LegendsUnbound.apk
adb install -r ../build/LegendsUnbound.apk
```

Keep signing keys outside the repository. The test build is debug signed. Before distribution, profile on actual phones, including simultaneous touch, background/resume, sustained frame time and thermal load. The landscape viewport expands to reveal more of the landscape on wide phones. Controls follow the safe screen edges. A store release needs private release signing and an Android App Bundle. iOS export will require macOS, Xcode, a separate preset, provisioning and device validation.

## Publish a tested Android build

Increment the version code and version name in export_presets.cfg before exporting. Use the same signing key so Android can install updates over existing saves. After pushing the tested source to main, run `tools/publish-android.sh` with Android build-tools on PATH and GitHub CLI access. It checks the package, version, signature and alignment, updates the android-apk branch, then creates the matching GitHub Release. GitHub Actions verifies the checksum and attaches the exact APK. The workflow can also be rerun manually for a published tag if the upload fails.
