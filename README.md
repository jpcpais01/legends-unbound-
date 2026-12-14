# Legends Unbound

**[Download the latest Android APK](https://raw.githubusercontent.com/jpcpais01/legends-unbound-/android-apk/LegendsUnbound.apk)** · [GitHub Releases](https://github.com/jpcpais01/legends-unbound-/releases/latest)

Open the APK on an ARM64 phone with Android 7.0 or later. This is a debug-signed test build.

![Sunspire Ruins gameplay in Legends Unbound](docs/sunspire.png)

An offline, landscape action RPG for ARM64 Android. This playable slice covers Sunspire Ruins and Nightfall Vault. Each arena has two packs and a boss encounter. Clearing both starts a harder cycle.

## Play

- Steer with the left stick or WASD. The hero can travel at any angle. Attacks temporarily face the nearest living enemy.
- Hold the large button (J) to chain attacks. Close the gap for melee or kite with the rod or bow.
- The blue button (K) triggers the equipped weapon skill. The upper button (L) triggers the cape special. Dodge the expanding red markers before they fill.
- Loot flies to the hero. The bag (I) opens the Relic Vault and pauses the fight. Choose a slot, then tap an unlocked item. Duplicate drops improve its rank. Bosses drop two weapon ranks.
- Use pause (P or Escape) for controls and sound. Death resets the current arena. Equipment, kills, completed cycles and sound preference are saved locally in user://relics.cfg. Closing the game starts the next session at the garden.

## Develop

Use Godot 4.7.2 Standard, GDScript and the Compatibility renderer. Open project.godot and press F5, or run these from the project root on Linux with Godot on PATH.

```sh
godot --headless --import
./tests/play.sh
godot
```

The test uses a temporary Linux data directory and simulates movement, simultaneous attacks, evasive play through both arenas, loot persistence, a death and retry, and the equipment abilities. With a graphical display, run `./tests/layout.sh` to check inventory redraws and input across six landscape aspect ratios. A graphical run of `godot -s tests/capture.gd` writes reference frames in /tmp. For a scripted showcase, use a fresh save and run `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/reel.avi --fixed-fps 30 -s tests/reel.gd`. The showcase cuts from the inventory to a staged dungeon boss encounter.

- battle.gd owns the simulation, targeting and input. arena.gd draws the depth-sorted actors, effects and controls over the animated ground shader.
- gear.gd defines 17 items in five slots. sound.gd generates short combat sounds once and plays the looping scores.
## Code-drawn art

![Battle in Nightfall Vault](docs/nightfall.png)

The runtime loads precomputed pixel art. The image builders use geometry, palette ramps, and seeded noise, with no source images. Cinzel is distributed under the included SIL OFL.

- `tools/sanctuary.py` draws the plazas, portals, stonework, foliage and lighting into two 1320 × 540 backgrounds. The Godot shader animates light rays, and the game draws flames, sparks and falling leaves.
- `tools/draw.py` projects articulated figures from local coordinates. Each hero direction has four idle, eight running and seven attack frames. Separate cape, helmet, torso and leg layers share a packed atlas with the monsters and weapons. The frame table includes wrist positions for weapon attachment.
- `tools/metal.py` draws the interface medallions and launcher crest. The Relic Vault displays equipped gear on a larger character model.
- `tools/music.py` synthesizes the music with NumPy and ffmpeg.

![Equipped hero in the Relic Vault](docs/vault.png)

The baked assets are included in Git. From the project root, regenerate the visuals with Python, Pillow, NumPy and SciPy.

```sh
python tools/draw.py
python tools/metal.py
python tools/sanctuary.py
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

Keep signing keys outside the repository. The test build is debug signed. Before distribution, profile on actual phones, including simultaneous touch, background/resume, sustained frame time and thermal load. The landscape viewport expands to reveal more of the arena on wide phones. Controls follow the safe screen edges. A store release needs private release signing and an Android App Bundle. iOS export will require macOS, Xcode, a separate preset, provisioning and device validation.

## Publish a tested Android build

Increment the version code and version name in export_presets.cfg before exporting. Use the same signing key so Android can install updates over existing saves. After pushing the tested source to main, run `tools/publish-android.sh` with Android build-tools on PATH and GitHub CLI access. It checks the package, version, signature and alignment, updates the android-apk branch, then creates the matching GitHub Release. GitHub Actions verifies the checksum and attaches the exact APK. The workflow can also be rerun manually for a published tag if the upload fails.
