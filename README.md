# Starfall

An offline action RPG set on six islands suspended above a sea of stars. This first chapter, **The Shattered Spire**, begins in combat. The enemies wait for your first move.

## Through the Spire

Break the siege at the Broken Stair. Cross the northwest and northeast bridges to restore two seals, in either order. The southern garden holds a Star Lotus that heals you, refills your flasks and grants an extra blessing. Reach the Crossing, defeat its guardian and climb to the Hollow King. Step through the arch behind his throne to finish.

Ruin Shards increase attack power. Every third strike in a chain is a critical hit. Hits replenish energy. Dash through an incoming hit to recover energy, reset your dodge and charge a counterstrike. The king calls reinforcements below half health. After victory, Ascend keeps your blessings for a tougher run.

## Controls

| Action | Touch | Desktop |
| --- | --- | --- |
| Move | Drag on the left, gently to walk and farther to run | WASD or arrows, hold Shift to walk |
| Starcut | Hold the sword or the right side | Hold J or left mouse |
| Veil Step | Swipe on the right or tap the arrow | Space or right mouse |
| Crimson Flask | Red bottle | Q |
| Shard Fan | Violet blade | K |
| Sunburst | Radiant star | L |
| Map | Tap the minimap | M |
| Pause and settings | Tap the pause icon | Esc |
| Blessing | Tap your choice | 1, 2 or 3 |

Cleared courts save locally. At a seal or the garden, confirm a blessing to save the checkpoint. Returning after defeat restores the last checkpoint. Sound and screen shake have independent toggles.

## Running the project

Open project.godot in Godot 4.7.2 and run the main scene. The Android package uses ARM64, landscape orientation and the application ID `com.jpcpais.starfall`. The project has its own save directory and needs no network access. Supply your own Android release signing credentials outside Git for local exports.

After importing, run `bash tests/run.sh` on Linux. It uses disposable Godot data directories. The checks cover atlas bounds, all 16 directions, sweeping hits, bridge clearance, touch input, the dodge counter, skill buttons, checkpoint restoration, boss gates, the six-island route and Ascension.

## Art and audio

The original artwork and audio are included. Rebuilding them is optional. Run the scripts in `tools/` individually with Python from the project root. They use Pillow, NumPy, SciPy, DejaVu Sans Condensed Bold and FFmpeg with libvorbis. Two hero atlases store 2,320 individually projected poses across 16 directions. Each pose has a right-hand grip and sword point. The sword trail follows the recorded positions during each cut. The creatures animate from jointed sprites with mirrored facings. Scenery and collision share a projected ground plane.

Godot and third-party notices are in GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt. The Cinzel and Barlow Condensed font licenses are in fonts/.
