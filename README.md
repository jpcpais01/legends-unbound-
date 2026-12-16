<img src="art/icon_splash.png" width="92" align="right" alt="Infinite Kingdom Daybreak knight">

# Infinite Kingdom

**[Download the latest Android APK](https://raw.githubusercontent.com/jpcpais01/legends-unbound-/android-apk/LegendsUnbound.apk)** · [GitHub Releases](https://github.com/jpcpais01/legends-unbound-/releases/latest)

Open the APK on an ARM64 phone with Android 7.0 or later. This is a debug-signed test build.

![Infinite Kingdom home screen](docs/home.png)

An offline, landscape action RPG for ARM64 Android. Explore six regions with 98 named locations, 17 bridges, four meadow fords and 19 treasure chests.

## A welcome indoors · v0.25.7

Firelight moves across the hearth, mill wheels turn behind the grain counter, brass rings turn in the shop window and censers swing beneath the chapel arches. The rooms keep moving through conversations and purchases while the outdoor encounter stays paused.

All 26 residents breathe and gesture as they speak. Merchants respond to browsing and purchases. The traveler puts their weapon away during visits and returns outside with the same equipment.

**Pause → Graphics → Motion** controls interior animation. Reduced slows the room and removes drifting particles. Still holds the scene in place.

## Sword motion · v0.25.6

All five swords have their own three-strike chains and weapon arts. The traveler shifts weight onto a planted boot, turns through the hips and shoulders, then follows the blade into the next guard. The two-handed grips stay connected as the elbows fold. Triggering a weapon art during a follow-through carries the outgoing pose into the new movement.

The same joints drive the visible sword and its melee contact path, including the curved tip of the Orchard Saber. Full combo durations and weapon cooldowns are unchanged.

## Clear sightlines · v0.25.5

The cliffs below Beacon Hill now have continuous chalk faces. Wet ledges pick up turquoise light from the shallows, with broken foam along the waterline.

Touch open play space to place the joystick under your thumb. Drag to move. Beyond full travel the base follows you, so a small turn changes direction. Lift to return the stick to its saved resting place. Use **Pause → Controls** to move that resting place and the action buttons.

Foreground branches and stone fade around the traveler as you walk. The opening widens during combat and follows enemies through attacks, jumps and recoil. The rest of the scenery stays solid. This replaces the gold outline and its visibility threshold.

## Dawn at the citadel · v0.25.4

The opening follows the first light across a mountain lake. Mist drifts under the viaducts, the gate casts a broken gold reflection and the sun catches the knight’s engraved armor and embroidered cloak. The winged sun above the loading bar returns on the title screen.

The chapter and level now sit below the title. **Begin Journey** or **Continue** appears above **World Map**, followed by the vault, options and practice maps. On ultrawide displays the menu scales with its touch targets. Keyboard focus follows the rows from top to bottom.

## Roads and shores · v0.25.3

Follow a weathered compass at The Cape to the bridge. At Windward Bay, shell beds and driftwood mark the high tide below the beacon’s curved stone steps. The pilgrim roads have chipped flagstones, patches of moss and gravel shoulders. Cart tracks wind past the orchards and through the Sunmeads. In Aurelis, brass and turquoise frame the stained glass reflected on the marble.

The terrain builders paint these details into the six existing maps. The navigation grids, water depth, landmarks and save locations are unchanged.

## Weapons on the road · v0.25.2

In a quiet stretch, walk slowly with the Worn Sword to see the tip trail along the ground. It kicks up dust, strikes tiny sparks on paving and ripples the shallows. Break into a run and the traveler lifts the blade over his shoulder. On long runs he briefly lowers it again.

All 14 weapons have a relaxed carry, a traveling carry and a ready guard. The hands, shoulders and weapon shift together as the pace changes or enemies approach. An attack can start partway through a change. Reduced Motion keeps the changes tied to activity and skips the ground particles.

## The traveler in motion · v0.25.1

The starter outfit now has a leather shoulder strap, stitched cuffs, a woven cloak and individually drawn locks of hair. The armor sets have layered plates, heraldic tabards and new cloak patterns. The art builder bakes shadows into the folds and joins of each moving part. The renderer groups highlights into pixel clusters while keeping the embroidered details and the full range of viewing angles.

Running now rolls over a planted toe into a short flight. The knee leads the next step, the hips and shoulders turn in opposite directions and the head settles as the front foot takes the weight. The sword hand and free arm follow separate arcs. Movement speed and attack reach stay the same.

## The first three chapters · v0.25.0

**Begin Journey** lands on Starfall Strand with a worn sword, linen tunic, wool cloak, leather boots and a cloth band. Follow the golden swallow through nine lessons. Leave the trail for the poppy fields or Windward Bay to find a little gold. The gate leads to Rillhaven, where orchards and villages break up the road to Water Abbey. The third chapter crosses the Dawnwild to Highwatch. After the Briar King you can keep exploring or open the world map.

**World Map** shows the three chapters on a continuous illustrated chart. Drag to pan, pinch to zoom and select a region to see the next step or travel back to its checkpoint. On a keyboard use M from home, arrows to select, WASD to pan, plus and minus to zoom and Enter to travel. Fog marks the unexplored frontier.

**Village life** spans 26 doors across five of the six maps, including 14 on the three-chapter journey. On the local map tap a gold house or turquoise shop to mark a route. Approach its lamp outside combat and tap the invitation or press E. Four illustrated room types host residents who tell stories, offer rest and accept help. Take Finn’s letter to Noll or carry Nell’s bread to Bryn. Ten merchants sell potions and equipment for gold. Back closes the shop before it leaves the room. Visits are illustrated encounters with a fixed viewpoint.

**Treasure** is banked when the chest opens. The prize rises out of the lit chest, turns in the air, bounces on landing and flies to the hero. Rarity affects lift, light and the pause before collection. Reduced motion shortens the reveal.

**Returning players** can continue their original save or choose **New Journey**. **Original Hero** and **Journey Hero** switch between their saved checkpoints. Gear, gold, potions and favors are separate. Settings are shared. **Practice Maps** offers all six maps without changing saved progression.

## Combat and frame pacing · v0.24.5

Hits still move the combatants, flash on contact and shake the camera. The rest of the scene keeps moving through the hit. Spells now use their painted colors and fades, with local light on the ground, characters and scenery. Frost and eruption reuse terrain samples throughout a cast.

**Pause → Graphics → Frame limit → Native** removes the game's software cap and lets VSync pace frames. Actual rates depend on the display, Android and available processing time. Existing 30 and 60 FPS settings carry over.

## Highwatch and the river crossings · v0.24.4

The sealed gates now have recessed oak doors, iron ribs, crossed chains and a raised enamel lock. The inner walls sit behind the doors, leaving the full seal visible. Unlocking the gate clears the doors and reveals the portal.

All five capes keep their folds and swing as the hem dries. The wet mark still follows the deepest water reached and fades separately on each cape.

## Through the trees · v0.24.3

When trees or buildings hide more than 40% of the knight, a gold outline marks the covered part of the current pose. The game now draws it in one pass over the scenery. During combat the view still opens around the knight and attacking enemies. Dropped items stay at their normal depth.

## The golden swallow · v0.24.2

In **Begin Journey**, follow the swallow from Pilgrim’s Beach. Watch the wings sweep down and fold on the return stroke. The bird banks into bends and glides between bursts of wingbeats.

Pause for a moment and it looks for a low branch ahead or settles on a dry patch beside the path. Watch for a glance, a tail flick and an occasional stretch. Start moving or pick a different route on the map and it takes flight again. Reduced motion keeps a smaller wingbeat and leaves out the drifting sparks.

## Faster grass and scene rendering · v0.24.1

The Android test build uses Godot's optimized release runtime and the existing signing certificate. Install over the previous version to keep your progress. World detail, frame limits and saved preferences are unchanged.

- Grass keeps the same roots, textures, depth order, sunlight and continuous wind. Undisturbed blades skip contact calculations. Only roots in reach of a boot, insect, wave or elemental effect need the extra work. Clumps that are still bending keep recovering at the original rate.
- Scenery uses cached bounds and depth keys. The character atlas reuses mesh bindings and hides only the instances no longer needed. The HUD reuses measured captions, gauge outlines and navigation bearings.
- Group attacks share visibility checks within a strike. Spell strips and draw commands are reused. Lamp selection tracks the moving viewport while flicker and shrine state update every frame.

## Steel, crowns and falling light · v0.24.0

- The six breastplates have raised details. New profiles distinguish the Briar King, Hollow King and Sun Regent. The Graftkeeper has a carved face and branching bark. Curved surfaces share lighting across triangles while hard edges and inset stones retain their facets.
- A sweeping sword attack aims across a close group and follows its movement during the windup. If the target falls early, the knight can pick up a nearby foe on the same side. At release the knight commits to the cut. Each enemy touched by the blade can take one hit, and solid cover still blocks contact. Thrusts and overhead attacks keep a direct line.
- Loot rises, drops almost vertically in a shaft of light, kicks up debris on contact and rebounds before hovering. Higher rarities get a higher arc, a stronger beam and a more pronounced landing. Reduced motion softens the effect.

### Finding a slow frame

Choose **Pause → Graphics → Performance**. **Off** is the default. **FPS** shows average frame time over the last 30 frames, a graph and the 95th percentile (P95) over the last 120 frames. The gold line marks the frame budget, 16.7 ms at 60 FPS or 33.3 ms at 30 FPS. A high P95 alongside a low average can indicate intermittent stalls.

**Detail** shows the longest frame (Peak) and how many frames took more than 1.5 times the frame budget (Late) in the same 120-frame window. It also shows draw calls, visible grass clumps and CPU time per frame for nine sections of game code. These measurements include preparing draw commands. Total frame time also includes engine work, rendering and waiting for the frame cap. GPU times are separate for the main viewport and the character atlas (Cast). A dash means the renderer supplied no usable timing. Compare the same spot with Full and Light world detail after a few seconds of play. Detailed sampling itself adds some overhead. Pausing stops sampling.

## From the castle to the title · v0.23.1

The castle flags, water, branches and cloak keep moving through loading and into the home screen. Full pulls the camera back to reveal the knight. Reduced uses a fixed camera with gentler wind and a fade into the menu. Still keeps the landscape frozen and fades in the title. Tapping shortens the transition. Volume keys leave it alone.

## Roads, lanterns and combat · v0.23.0

All six starting views keep the knight in sight. Trees along the main approaches leave more room to see the road. Rillhaven’s cottages and the Sunmeads mills have newly drawn roofs, dormers, chimneys and leaded windows. Hearth light spills onto the lane, smoke drifts from the rooftops and lamps catch on wet stone in Nightfall.

Melee strikes connect more reliably at the edge of their reach. Pulling back cancels an automatic step immediately. Lightning follows the blade, impact sparks start where the shot meets its target and incoming hits open a small window through foreground branches. Loose gear and inventory previews stay dry and still while the knight wades or swings.

The journey picker separates continuing a save from visiting a region. The map shows optional chest detours and the next objective. Moving out of Cider Green clears the opening title. Touch controls, potion selection and equipment comparisons are easier to read on small screens.

## Knight scale and combat visibility · v0.22.4

The knight stands 12% shorter and narrower in the world. The camera and equipment preview keep their original scale. Boot placement, armor, cape, ranged gear, projectile sockets and contact shadows follow the smaller rig. Melee weapons retain their reach, with a slightly longer step for distant pike strikes.

During a swing, a guard or an incoming attack, the branches and masonry in front of the knight soften in a small area around the action. Each attacking enemy gets a separate opening from its warning through recovery. Overlapping openings use the stronger fade. Since v0.25.5, the opening narrows around the traveler again after combat.

Run `tests/combat_view.gd` with a graphical 960×540 display and an empty save directory to check the timing and compare the tree and roof pixels before, during and after combat.

## Bells of the Rill · v0.22.3

Starfall Priory and Water Abbey have a deep D bell and a smaller A bell that answers from the opposite tower. Three more hang in the open galleries along the cider road. Each casting swings from an iron-bound beam. Its striker recoils independently and the bronze continues to resonate as it settles. The camera lifts near the steps during quiet exploration. Reduced motion keeps the bells and framing still. The Sunmeads remain quiet.

The Abbey Maul’s Vespers summons the same cast bell above the knight. Its note and the victory peal use the effects channel. Ambient tolling pauses during combat.

The bell profiles and animation are built by `tools/bells.py`. Run `tests/bells.gd` for timing, placement and visibility checks, and `tests/song.gd` for spectral and decay checks.

## The high nave · v0.22.2

The original gold outline was superseded by the local fade in v0.25.5. Dropped gear, its name ribbon and potions sit at their normal depth. Loot pickup works as before.

Follow the swallow across Starfall Strand. It banks into turns, folds its wings on the upstroke and spreads its tail as it slows. In Aurelis the Sun Minster now extends over twice as far along its quay. Look up for the crossing tower and side aisles. The chapels and priories have longer naves, and the mills and cider houses have larger doors and clear paths to their thresholds. These buildings remain exterior landmarks. The broken columns show fractured stone, while intact pillars carry lanterns or pointed finials.

## Shadows across the kingdom · v0.22.1

Follow a column’s shadow across the paving or walk under the oaks in Nightfall. Trees, towers, stonework, the hero and enemies share one light direction in all six regions. A taller object casts a longer shadow. A passing spell or a nearby flame can add a second, shorter shadow while the primary shadow stays aligned with the scenery.

## Potions, trees and touch controls · v0.22.0

Tap the top bottle to drink. Hold it for a third of a second to pause combat and open the five-bottle selector. Slide onto a bottle and release, or lift your finger and tap a bottle. Picking a potion only changes the shortcut. Tap outside to cancel. On a keyboard use **1–5** to select and **Q** to drink.

| Potion | Effect |
| --- | --- |
| Heartblood | Restore 35% of maximum health |
| Wildleaf | Restore 4% each second for 10 seconds |
| Azure Ward | Halve incoming damage for 12 seconds |
| Sunstride | Move 25% faster for 12 seconds |
| Royal Thistle | Deal 30% more damage for 12 seconds |

Heroes start with two Heartblood bottles and one of each other type. Walk close to a standing bottle to collect it. There are 40 across six regions. Each can be collected once per journey cycle. Enemies also drop bottles that fly to you after landing. Your supplies and selected potion are saved. Practice maps keep their own supplies.

Open **Pause → Controls** to drag the larger joystick and all four buttons to either side. **Reset** previews the defaults. **Save** keeps your changes and **Cancel** or Back discards them. Trees now stand two to three times as tall. Foreground branches fade around the hero, enemies and pickups.

## Five sword combos · v0.21.1

Hold the basic attack button to chain three strikes. Sunsteel finishes two crossing cuts with a thrust. Nightglass opens with the point and finishes on a rising arc. Frostbrand starts high and ends with a wide sweep. Emberfang hangs overhead before its final blow. The Orchard Saber pairs two quick flicks with a long curling cut.

Each sword has its own timing within the combo. The full sequence still takes 0.96 seconds for Sunsteel, Nightglass and the Orchard Saber, or 1.35 seconds for Frostbrand and Emberfang, before frame rounding. Damage values are unchanged.

## Rillhaven · The Cider Road · v0.21.0

Choose **Practice Maps → Rillhaven**. In older builds, heroes started at Cider Green with Sunsteel, a Scout Tunic, a Dawn Mantle, Trail Boots and a Sun Circlet. Follow the bearing below the knight. The road crosses three arms of the river, from orchard lanes and the bellfoundry to the tiled courtyards of Water Abbey. The chart tracks 14 objectives. Tap one of the five amber chests to take a detour, then tap it again to return to the road.

![Rillhaven, from Cider Green to Chapter Court](docs/rillhaven.jpg)

- **Cider Green to Willow Bridge** — Hold attack near a Thornling. Glass Moths dive through their target, so step sideways when they line up. Light the Shrine of Rain to heal.
- **The Granary to Chime Bridge** — Watch for the Orchard Cantor’s mark. Millrace Boots halve the movement penalty in shallow water. At the bellfoundry, step diagonally out of the Graftkeeper’s roots when the second row appears. His Orchard Saber opens up Blossom Cut.
- **High Pasture to Abbey Bridge** — Use the saber to recharge your cape against groups. Clear Reed Market for the Copper Brigandine. Rest at the Shrine of Springs.
- **Water Abbey** — Move between the Abbess’s jets, then leave the pool she marks. Below half health she fires five jets. She drops the Abbey Maul and opens Dawn Gate into the Dawnwild.

The chapter has 28 enemies including both bosses. Every cleared encounter and shrine is a checkpoint. Boss rewards are saved as the gear falls. Optional chests offer the Windbow, Moon Plate, Tide Cloak and extra ranks for the boots and brigandine. Gear changes are yours to make in the bag.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/rillhaven.gd` for the starter campaign. Append `-- --basic` for a basic-attack run or `-- --all-chests --60hz` for every treasure. Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/bestiary.gd` for enemy behavior. Recreate the six staged clips with `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --write-movie /tmp/rillhaven.avi --fixed-fps 30 -s tests/rillhaven_reel.gd`. The last clip brings the maul back to the choir to demonstrate Vespers.

## Light, encounters and landmarks in v0.20.0

Sunlight breaks through selected openings in the canopy and the roofs of Aurelis. In the Sunmeads, broad cloud shadows drift over the fields. In Nightfall, cool pools of moonlight give way to firelight at the foot of the shrines. Try standing beside a mirror in Aurelis as it awakens. The blue reflection on your armor turns gold.

The six regions have 140 local light sources. Up to 12 nearby fixtures influence the scene at a time, independently of the four combat lights. These sources light stone and armor, steer character shadows and glimmer on water in Full detail. The landscape carries soft contact shading. The ground, water, grass and characters read projected shade from a shared light map.

Follow the compass beside your objective at the foot of the screen. Near a sealed gate it shows what still needs lighting. In Aurelis, the view eases up as you approach a mirror. A gold outline traces the hidden part of the knight behind stonework.

Enemies spread around the knight and steer clear of chests, lamps and pillars. Husks and Nightwings start their attack warnings from farther away. Their damage and hit areas stay the same. Walk up to a chest to open it and keep moving to slide past its side.

Look for nets along the Strand, offerings around the mirrors, grass growing through cracks in the Vault and the changing profiles of the stone guardians. Bridge ends meet the bank on inset sills and piers cast deeper shadows on the water.

## Wildlife and grass in v0.19.5

At First Light in Aurelis, watch the doves feeding beside the mirror. Walk towards them and follow them up into the branches. Give them a little space after a fight and they’ll come back down. Each mirror you awaken lights the candles among the offerings at its foot.

Listen for robins in the Dawnwild, ravens in Nightfall, goldfinches in the Sunmeads and gulls on Starfall Strand. In **Pause → Graphics**, choose **Full** for both world detail and motion to see the flocks. **Audio → Ambience** controls their calls and wingbeats.

Dense fields now reuse the drawing order of stationary scenery as you move. Distant grass sways in the shader. For lighter rendering, **Light** world detail also skips overlapping clumps while keeping fire spread intact.

## Pause and settings in v0.19.4

Tap **Pause** to see your objective, health, treasure count and remaining skill cooldowns. Open **Map** to set a route or **Gear** to change equipment. Closing either returns to pause. **Resume** continues the fight. **Home** keeps the encounter available while the app stays open.

- **Audio** has four independent sliders. Music covers both the title and the journey. Sound effects covers combat and interface sounds. Ambience controls the landscape and wildlife. Steps & armor controls your boots, mail and grass rustle. Tap or drag a bar to hear the change, then release to save. **Mute all** keeps the levels you chose. **Reset levels** restores the original mix.
- **Graphics** lets you choose 30 FPS, 60 FPS or Native and set camera shake to Off, Low or Full. Full world detail is the default. Light simplifies river lighting and skips small wildlife, drifting leaves and dust. Both modes retain combat warnings and water wakes. Reduced motion limits camera moves and ambient animation. Still also freezes the title landscape.
- Preferences are shared between the campaign and temporary map tests. Test loot and progress remain separate.
- On a keyboard use **P** or **Escape** to pause, **Tab** to change tabs, up and down to select a row, and left and right to adjust it. **Space** toggles mute in Audio. **M**, **I** and **H** open Map, Gear and Home. Press **Enter** to resume.

## Branches and treasure in v0.19.3

Walk beside the river in the Sunmeads and watch the nearer boughs slide past the trunk. The outer leaves move in small groups while the roots stay planted. Meadow firs have individual tiers of sweeping branches. Along Starfall Strand, look for poppies beneath the cypresses.

Approach a treasure chest to lift the clasp and swing the lid back. The light spills onto the ground and the item you received rises from the lining. The reward and open chest are saved together when you reach it, even if you leave during the animation. Returning to the same campaign shows the chest open and empty. Reduced motion shortens the opening and removes the recoil and rays.

## Along the trail in v0.19.2

On Pilgrim’s Beach, walk along the waterline and turn back. Each boot leaves its own heel and toe impression. The first steps out of the surf are darker. Dry sand holds a print for up to eleven seconds, meadow paths for five. Watch for crabs on the sand and minnows darting through the shallows.

Brush the grass to flush out grasshoppers. Butterflies return to their flowers, and moths circle the lights in Nightfall. A leaf falling from a tree can catch under a running boot or land in the river and ripple downstream. Approach a hare in the Sunmeads or a squirrel in the Dawnwild slowly to see it stop and listen. Give the doves at the fountains in Aurelis a quiet moment to come back.

The castle scene animates during loading, on the title screen and when you return home. Tap **Options → Motion** to cycle between **Full**, **Reduced** and **Still**. Full includes wildlife, wind and camera motion. Reduced keeps the camera fixed, slows the landscape and omits the new wildlife and falling leaves. Still also freezes the title landscape. Existing Reduced saves keep Reduced. The brief Android launch icon before the castle scene is static.

## Open country and combat in v0.19.1

The Sunmeads is a quiet stretch of the journey. Follow the tracks or explore the river at your own pace. Swallows bank over the grain, the current parts around your boots and the hem of your cape slowly dries when you climb ashore. Keep an eye on how deep you go. Wading slows you down by up to 19%.

The hero and surrounding stone pick up light from nearby spells. Ice breaks into shards, vines branch out from the cast and the storm rises in layers around its target. The simpler portrait, joystick and ability controls keep the same touch areas. Footsteps are quieter, and armour sounds only occasionally while running on dry ground.

## Starfall Strand · optional tutorial

Choose **Begin Journey**. Follow a golden swallow from Pilgrim’s Beach to Dawn Gate. Walk up to the light, hold Attack near the first enemy, then touch the shrine to heal. Cross Gull Bridge, try your weapon art and claim Frostbrand at Smuggler’s Rest. Equip it in the bag to change your skill. Your cape carries a separate power. Relight the beacon and clear the High Court to open the road into the Dawnwild.

The map numbers all nine milestones. Chest icons mark optional treasure. Tap one to redirect the swallow, then tap it again to return to the main route. Every completed step is saved during a campaign. If you fall during a fight, the group resets and you return to your last milestone.

![The first steps on Starfall Strand](docs/strand.png)

![A chart of the nine milestones and two hidden chests](docs/strand-chart.png)

## In-game updates from v0.18.1

Install this build over the previous APK. Keep the existing app installed to preserve your saves. For later versions, open **Options → Check for updates** on the title screen. The game contacts GitHub only when you check. Gameplay stays offline.

1. If a newer stable release is available, check the version and size, then tap **Download**. Stay on the update screen until the download and verification finish. **Cancel** removes a partial download.
2. Tap **Install** to open Android’s package installer. If prompted, allow **Install unknown apps** for Infinite Kingdom, return to the game and tap **Install** again. Confirm the Android update.
3. Reopen the game. The installed version appears in Options. You can turn the installation permission off again in Android settings.

The updater streams the APK into app-private storage and checks its length and SHA-256 against the GitHub release asset. Android verifies the app signature and asks for confirmation. A completed download can be rechecked after restarting. Installation needs no shared storage access. If a release was just published, allow a little time for the signed APK to appear.

## Aurelis in v0.18.0

![Sun Minster and its stained light on the plaza](docs/aurelis.png)

Follow the river road in the Sunmeads to Saffron Pass. A short view of the cathedral introduces Aurelis. Tap to skip it or choose **Options → Motion → Reduced** to start at Pilgrim Quay. To visit directly, choose **Begin Journey → Aurelis**. This starts a temporary run and keeps your campaign save intact.

Follow the pale, gold-edged avenue across three islands. The long way around the orchard and the route past the reliquary reconnect with the main road. Five treasure chests lie off the avenue. Tap any amber marker on the map to find one.

![Choir Bridge over the canals](docs/choir-bridge.png)

Walk close to each of the **three mirrors** in any order. The first time a mirror catches the light, it heals you, clears nearby hostile shots and shields you for a moment. Each mirror becomes a checkpoint. The third awakens the **Sun Regent** in the Court of Rays.

His crown opens as he aims five rays, then seven below half health. The warning lasts 0.9 seconds. Step into a gap and close the distance as the last ray leaves his hands. Defeat him for a legendary weapon, then enter the gate to reach First Light. Choose **Keep exploring** to stay in Aurelis or **Next Cycle** for a harder journey.

Players who saved at the previous end of the Sunmeads resume on the road through Saffron Pass with their progress intact.

## Reading the fight in v0.17.0

**Perfect Guard** rewards a last-second skill or cape activation. Tap either ability in the 160 milliseconds before impact. A gold flash and a chime mark the catch. It returns 35% of the ability’s full cooldown once per activation. Holding a button still repeats the action, but only a fresh press can earn a guard.

In Nightfall Vault, watch the eight rays at the Hollow King’s feet. Once they appear, he commits to those directions. You have 0.7 seconds to move into a gap before the volley. Other enemies now stagger their attacks. Nightwings bank into their approaches and Oracles look for a clear line around the terrain.

![A crossing at Amber Ford with the new ability seals](docs/amber-ford.png)

Turn sharply to see the knight’s weight shift before the cape catches up. Wade through a ford to see individual footsteps break the reflection. The sound of the current follows you onto the bridge. The sky, embers, birds, windmills and butterflies move at different rhythms across the original three regions.

The Relic Vault and combat buttons now share a set of 19 illustrated ability seals. Look for the same emblem when you equip a weapon or cape.

![The new Relic Vault with skill emblems](docs/relic-vault.png)

## Along the river in v0.16.0

Start in **The Sunmeads** and follow the cart tracks from Lark Rise toward Sail Hill. The road dips into the shallows before climbing to a timber mill.

![A windmill at Sail Hill](docs/sail-hill.png)

All six regions share the same angled ground plane. The bridges now have separate decks, arches and piers. Rock shelves run down to the water, with low approaches at the four meadow fords. The steps, columns and gate line up along the same axes. At Briar Court and Hollow Court, look for the sculpted guardians with layered wings and pierced bronze halos.

![A stone guardian beside the gate at Briar Court](docs/briar-court.png)

## Practice maps

Choose **Practice Maps** to test a region. Rillhaven and Starfall Strand start with the traveler's outfit. Other maps borrow your equipment. Test loot, kills and checkpoints stay in that run. **Pause → Home → Practice Maps** lets you switch maps or return to an active test. **Continue** returns to the saved journey. Closing the game ends practice.

The launcher and title screen now say Infinite Kingdom. The Android package ID, signing certificate and GitHub download filename stay the same for existing installations.

## The Sunmeads

Step through the Hollow King’s gate into fields of ripe grain. Wind moves through the grass in waves and turns the sails of four mills. Cross either river at the shallows. There are no enemies, quests or chests in these fields.

The map shows the way to Aurelis. Reaching Saffron Pass saves a checkpoint on the northern road during a campaign.

![The river below Sail Hill in the Sunmeads](docs/sunmeads.png)

## Camp patrols and Nightfall armor in v0.14.1

Watch a camp before moving. Husks pace, Nightwings bank through short arcs, Oracles drift and the Hollow King takes measured steps. Their heads turn toward the next destination before they move. Enemies can patrol while you take in the opening view. They wait for your first input to engage.

Version 0.14.1 introduced the Nightfall portrait on the launcher, startup splash and health bezel. Its gold brow and ember visor carry through to the knight overlooking the castle.

## World perspective in v0.14.0

Watch the pillars as you cross Amber Ford. You see the right side of a pillar on your left, its face as you pass it, then the left side as it moves to your right. The camera keeps the same bearing. The painted paths, grass and riverbed stay in place.

![Sunlight on the arches at Amber Ford](docs/crossing.png)

The wind lifts the ends of the banners and moves the oak crowns above their trunks. All eight bridges have arched interiors, shadows on the current and torchlight broken up by the ripples.

![The same pillars, watchman and shrine at the left edge, center and right edge of the screen](docs/perspective.png)

## Live pixel characters in v0.13.1

The knight and enemies now turn continuously in 3D while the landscape stays in the original pixel style. Drag across the equipped knight in the Relic Vault to inspect the gear from any side. The [v0.12.0 milestone](https://github.com/jpcpais01/legends-unbound-/tree/milestone/pixel-art-v0.12.0) preserves the previous 16-direction renderer.

The new shading groups neighboring pixels into solid patches of color. A dark visor, narrow plumes, enameled shoulder pins and five embroidered cape designs keep the knight recognizable through a turn.

![The twelve equipped weapons and four creatures](docs/cast.png)

## Play

- Tap during the opening to shorten the transition once loading is complete. Select **Begin Journey** to start on the shore or **Continue** to resume, **Relic Vault** to inspect and equip gear, or **Options** to change sound and title motion. On a keyboard use arrows and Enter, I for the vault and Escape to go back.
- Select **Home** from pause to return to the title. **Continue** resumes that encounter while the app stays open. Opening the vault from home returns to home when you close it.

![Dawnwild gameplay in Infinite Kingdom](docs/sunspire.png)

- In the Dawnwild and Nightfall Vault, walk up to both shrines in either order to restore health and awaken the region’s king. Kill him and enter the gate. You can bypass enemy camps or search the side trails for treasure.
- Tap the folded map beside the bag (M) to pause and see your route. Tap a gold shrine or an amber chest to follow a route to it. Tap the ring again to clear the route. Tapping elsewhere closes the map. Guidance returns to the main objective when you reach the landmark. Light blue water at low banks is shallow enough to wade through. Use the bridges to cross the deeper channels.
- Touch open play space and drag to steer, or use WASD. Travel at any angle and ease the stick back to slow down. Push farther to go from walking to running. During an attack the hero turns toward a nearby target and can keep facing it while backing away.
- Hold the large button (J) to chain attacks, or tap up to 170 ms before recovery ends to queue the next strike. Slide around the target while striking, or release attack and run past a pack. Melee hits follow the blade from the grip to the tip. Sword combos vary by weapon. Crossing cuts can strike several enemies in one swing. The pike starts with a thrust, sweeps back and extends again. Heavy blades and axes close their combos with an overhead blow. Rod shots leave the crystal and arrows leave the bow grip. Watch the bowstring draw and snap back on release.
- By default the button left of Attack (K) triggers the equipped weapon skill. The button above the skill (L) triggers the cape special. The potion button sits above Attack. Step outside the red warning marks before the enemy strikes.
- Flame Rush, Cyclone, Aftershock and Solar Flare can ignite dry grass. Flames spread to neighboring clumps and hurt grounded enemies. Tidal Heal extinguishes fires. Ice Cleave and Glacial Seed chill the grass and prevent immediate reignition.
- Drops tumble through a shaft of light, bounce and hover briefly before flying to the hero. Rarer finds fall from higher up, shine more brightly and hover longer. Epic and Legendary items show a small name banner. The bag (I) opens the Relic Vault and pauses the fight. Choose a slot, then tap an unlocked item. Switch between Arsenal, Relics and Rillhaven to see all 14 weapons. Tap a locked item to read its ability. Duplicate drops improve its rank. Bosses drop two weapon ranks.
- Use pause (P or Escape) for your current objective, skill cooldowns, guard timing, audio and graphics. Death repopulates camps and returns you to the last shrine you lit in the region. Opened chests and lit shrines stay cleared for that run. The game saves equipment, kills, completed cycles, sound preferences and title motion settings in user://relics.cfg. After a restart, **Continue** returns to the current region’s entrance, last shrine, mirror, Saffron Pass or the final gate. Opened chests and activated landmarks carry over. Ordinary camps repopulate.

![Routes across the Dawnwild](docs/routes.png)

## Recording and checking Aurelis

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/aurelis.gd` to check the old checkpoint, arrival, mirrors, Regent, legendary reward and save isolation. Record a staged tour of the city using `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --write-movie /tmp/aurelis.avi --fixed-fps 30 -s tests/city_reel.gd`. The route skips between streets and isolates the boss encounter.

## Recording and checking v0.17.0

To record the demonstration from the project directory, run `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --write-movie /tmp/journey.avi --fixed-fps 30 -s tests/showcase.gd`. The reel uses scripted movement, staged encounters and live ability activations.

The new checks cover landmark guidance, motion at different frame rates, ability timing, guard rewards, enemy volleys and the sound mix.

```sh
for check in routes kinetics encounters mix; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s "tests/$check.gd" || exit 1
done
```

## Offline audio

The game plays 171 local Ogg Vorbis files. Ten stereo cues cover the loading panorama, home, six regions and boss encounters. Rillhaven reuses the pastoral score with local swallows, trade bells and two distinct boss tracks. Starfall Strand has a coastal theme, breaking surf, gulls and a set of discovery chimes. In the Sunmeads, a 24-bar pastoral theme plays under larks and rustling rye. The cathedral bells begin in Aurelis. The Sun Regent’s score reprises its melody over brass and drums. The score crossfades on boss engagement and defeat, drops behind menus and yields briefly to powerful spells. Wind, trees, water and fire follow the region and nearby terrain. The Vault has a longer room response than the open countryside.

Each weapon has a windup, swing, release and contact layer. A miss plays the motion without a hit. Thrown magic and arrows remember the firing item even if you change equipment mid-flight. Damage adds the enemy's material, weight, critical accent and reaction. Footfalls follow the planted foot with separate gravel, stone, bridge and water variations. Each of the 17 abilities has a release cue and delayed effects play when the simulation resolves them.

The original ElevenLabs music and effects recordings live in `tools/masters/`. Godot ignores that directory. The offline builder edits, layers and mixes those recordings with procedural foley and instrumental passages. Rebuilding uses NumPy, SciPy and ffmpeg with libvorbis. No API connection or credential is needed.

```sh
python3 tools/soundtrack.py
python3 tools/meadow_score.py
python3 tools/aurelis_score.py
python3 tools/strand_score.py
godot --headless --import
XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/audio.gd
```

The audio test checks the bank, timing from 20 to 120 FPS, creature responses, boss transitions, muting and voice limits. To record a staged run with the actual game mix, use a graphical display and a temporary save directory.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/sunmeads.avi --fixed-fps 30 --resolution 1280x720 -s tests/sunmeads.gd
XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/journey.avi --fixed-fps 30 --resolution 1280x720 -s tests/soundstage.gd
```

## Develop

Use Godot 4.7.2 Standard, GDScript and the Compatibility renderer. Open project.godot and press F5, or run these from the project root on Linux with Godot on PATH.

```sh
godot --headless --import
./tests/play.sh
godot
```

The test uses a temporary Linux data directory. It checks 360 bearings, mesh bounds, ground contact, level soles, airborne running strides, walk–run transitions, stride cadence, hip motion, stopping after reversals, strike timing and queued taps at four frame rates, movement while attacking with every weapon, all four regions on foot, objective connectivity, water collision, chest and checkpoint state, loot persistence, equipment skills, defeat and retry. It also checks all four creature families, one hit per melee swing across 16 sampled directions, Flame Rush timing, fire spread, damage, steam and frost. Moving projectile tests cover basic shots and volleys in 16 directions at 20, 60 and 120 FPS. Loot tests cover fall height, hover time and automatic pickup for all four rarities. Attack tests check that a support foot stays planted from rest, that weight shifts through the hips and that the contact drawing appears on release even at lower frame rates.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/patrol.gd` to simulate all camps and both bosses, check terrain and movement bounds, and exercise pause and detection at four frame rates.

The headless checks in `tests/facets.gd`, `tests/birds.gd` and `tests/wading.gd` cover architectural depth, gate collision, flight and shadows, crossing depth and drying cloth. Run each with the same command as the patrol test, changing the script name.

### Comparing scene performance

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/grass_profile.gd` for repeated camera passes at 1176 × 540. The first eight frames warm up each area. The report lists visible clump counts and CPU timings in microseconds. The combined column includes grass, scenery and depth ordering. The last column covers all measured drawing sections. These numbers exclude game simulation, GPU processing, screen presentation and the frame cap. Use a fresh data folder each run and the same machine and runtime to compare source changes.

For image comparisons, run `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x588 --rendering-driver opengl3_es --audio-driver Dummy -s tests/grass_profile.gd -- --capture` with a graphical display. Compare the 60 lines beginning with `hash` between builds on the same renderer. The sequences include wind, contact, frost, fire, Light detail, and enemies appearing and leaving the scene.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/cleave.gd` for clustered sword attacks, strafing, loss of a target during windup and solid cover at 20 and 60 FPS.

With a graphical display, run the following checks from the project root.

- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s tests/sculpture.gd` checks mesh indices, normals and distinct silhouettes in idle and attack poses at 16 angles.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s tests/meter.gd` checks live timings, saved preferences, switching modes and suspending measurement. Append `-- --frames` to capture the panel and both overlays.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/camps.avi --fixed-fps 30 --resolution 1280x720 -s tests/camps.gd` records the opening and the first camp before and after the player moves.

- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --audio-driver Dummy -s tests/opening.gd` checks all three motion settings, suspension, volume input, taps and timing at 20, 30, 60 and 120 simulated FPS. Append `-- --frames` to save a still at each phase under the temporary data directory.
- `godot --headless --script tests/carriage.gd` checks all three carries, hand contact at attack entry, sword tip height and changes of pace.
- `godot --headless --script tests/stride.gd` checks toe contact, heel recovery, knee drive, weight transfer and grip travel directly on the rig.
- `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/residents.gd` checks all approaches, interactions, trade balance and hero switching.
- `XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy -s tests/home.gd` tests animation during loading, the camera and music transition, independent movement in seven regions with the camera locked, menu touch targets, settings, the vault, pause, resuming a live encounter, recovering a pre-update countryside checkpoint and switching maps without overwriting campaign progress. Use `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/opening.avi --fixed-fps 30 -s tests/home.gd -- --film` to capture the opening and transition into play.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1600x1080 --audio-driver Dummy -s tests/rotation.gd` holds the pose still and checks every degree of rotation for the original 12 equipped weapons and four enemy types. Append `-- --rill` to check the other two weapons, the Copper Brigandine, the Millrace Boots and all five new enemies. It detects empty, repeated and clipped views. Every 15 degrees it also counts interior pixels that differ from all four neighbors in material or tone. The test flags isolated pixels above 7% of the painted area across 288 equipped views. This leaves room for small gems and glints. Add `-- --frames` to save a PNG sequence.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s tests/perspective.gd` checks the scenery meshes, the eight original river spans, square pillar proportions, the gate angle, statue and prop depth, mill scale, foliage on both sides of the trunk, stationary roots, wind and stability when returning to a view. Record a staged walk through the first two combat regions with `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/crossings.avi --fixed-fps 30 --resolution 1280x720 -s tests/crossings.gd`.
- `./tests/layout.sh` checks drag rotation, all 34 equipment selections, locked skill previews, inventory redraws and input across six landscape aspect ratios, grass contact and recovery, stable scenery during a fractional camera pan, and map and bag access after the camera moves. It also checks gate framing, unlocking and camera tracking during combat in the first two combat regions.
- `XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --resolution 960x540 -s tests/lighting.gd` checks the rendered hero, enemy, shadow, scenery occlusion, brazier light, inventory and moonlight. Use `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/light.avi --fixed-fps 30 -s tests/sunlight.gd` to capture a walk through the light in the first two combat regions.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 -s tests/skills.gd` renders all 19 abilities in the Dawnwild and Nightfall Vault, checks damage, lighting, projected shadows and wave state, and verifies cleanup after reset.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/motion.avi --fixed-fps 60 -s tests/motion.gd` runs a scripted walk, turn, run and moving sword combo.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/turntable.avi --fixed-fps 30 -s tests/turntable.gd` shows each solid turning in place, followed by its equipped views and a slowed basic attack.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/grips.avi --fixed-fps 30 -s tests/grips.gd` records a 14-second close-up of both sets of grips through idle, turning, running and slowed attacks.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/combat.avi --fixed-fps 60 -s tests/combat.gd` records six weapon families with the same timing and targets for animation comparisons.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/rewards.avi --fixed-fps 30 -s tests/rewards.gd` stages a moving sword combo, slow-motion rod and bow releases, and a drop of each rarity.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/battlefield.avi --fixed-fps 30 -s tests/battlefield.gd` stages sword combos, grass fires, a tidal wave and a Nightfall fight.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/abilities.avi --fixed-fps 30 -s tests/abilities.gd` stages the 14 weapon skills and five cape specials with captions.
- `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1920x1080 -s tests/facings.gd` samples 192 equipped poses at rest and at four points in each of the three combo steps.
- `XDG_DATA_HOME="$(mktemp -d)" godot -s tests/capture.gd` writes reference frames in /tmp.
- `XDG_DATA_HOME="$(mktemp -d)" godot --write-movie /tmp/reel.avi --fixed-fps 30 -s tests/reel.gd` records a scripted showcase. It follows the hero under the oaks, across the bridge, up to the open gate and into a staged Nightfall guardian fight.

## Equipment and abilities

The vault contains 34 items across 14 weapons, six armors, five capes, five pairs of boots and four crowns. Existing saves keep their equipped items and ranks. Newly added items start locked.

Common, Rare, Epic and Legendary items have distinct drop colors and stat bonuses. At rank one, the four weapon tiers grant 15, 17, 20 and 23 power respectively. Each additional rank adds three power. Outside the introductory chapters, drops prioritize missing items. Chests and guardians have better odds of granting high-tier items.

| Relic | Rarity | Skill | Effect |
| --- | --- | --- | --- |
| Orchard Saber | Rare | Blossom Cut | Sweep a wide arc and recover 1.5 seconds of cape cooldown per target, up to three seconds. |
| Abbey Maul | Epic | Vespers | Strike in a circle and clear nearby enemy shots. |
| Nightglass | Epic | Blood Moon | Restore 7 HP per enemy in the arc, up to 28 HP. |
| Emberfang | Epic | Aftershock | Strike once, then erupt beneath the group. |
| Stormspire | Legendary | Chain Lightning | Jump between up to five enemies with diminishing damage. |
| Starfall | Legendary | Gravity Well | Pull enemies together before a delayed blast. |
| Winterbloom | Epic | Glacial Seed | Shatter on impact and slow nearby enemies. |
| Dawnstring | Legendary | Sun Lance | Fire three rays that pass through successive enemies. |
| Briar Shroud | Epic | Wild Bind | Slow nearby enemies for 4.5 seconds. |
| Eclipse Veil | Legendary | Night Ward | Clear nearby enemy shots and grant brief protection. |

## Game code

- `home.gd` runs the panorama while a low-priority worker in `startup.gd` prepares pose data, navigation, scenery, the first landscape and the sound bank. The worker reads the 3D parts and joint tracks. The renderer receives the 192-row landscape strips over successive frames. Each strip includes 12 extra rows at interior edges so water refraction crosses seams. The camera pulls back over 1.48 seconds in Full. Reduced and Still use a 0.92-second dissolve. A tap shortens the remaining animation to the corresponding part of a 0.62-second transition. The two scores crossfade with the picture. One paused Arena instance survives trips back to the title.
- exploration.gd reads the navigation field. Enemy paths, route guidance, the map and terrain collision use the same 16-pixel grid. The stick controls continuous movement. The campaign stores landmarks in the original map coordinates. The `PLANE` transform projects them at load time, and its inverse maps movement and light samples back to the grid.
- `depth.gd` projects the footprint of each building. It orders overlapping structures once per region and indexes them by screen column. Each moving foot, item and effect sorts against the local cross-section of the walls in that column. The camera can cull objects without changing the order of the remaining scenery.
- `strand.gd` advances the nine opening milestones, handles the four encounters and the two optional treasures, and points the swallow along the navigation route. `herald.gd` draws its wings, tail, wake and shadow.
- grove.gd groups scenery in spatial buckets. Only the visible area and overlapping crowns enter the draw list. Wind and contact tip grass from its roots. The foreground shader uses depth tags from `occlusion.gd` to fade surfaces locally in the same draw pass. Run `tests/coverage.gd` to check depth tags and falloff. Run `tests/tree_fade.gd` at 1280×588 to measure the visible character in the final frame at Shrine of Rain and Shell Cove, including the return from combat. A separate grid tracks grass roots. Fire stops at water and blocked terrain. Up to 64 clumps can burn at once and scorched grass recovers after 26 seconds.
- patrol.gd gives each creature a local random stream, a home radius, a route and a rest schedule. Only walkable routes qualify. The same stride phase drives the 3D walk and its footstep cues.
- formation.gd scores enemy positions against nearby scenery, other enemies and the hero's silhouette. Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/formation.gd` to check spawn spacing and sustained engagements.
- battle.gd owns the simulation, follow camera, encounters, targeting and input. Melee collision and blade trails sample the same wrist position, angle and projected length as the rendered weapon. Each strike can hit a given enemy once. Camera look-ahead eases toward the direction of travel and is capped at 18 world pixels. arena.gd draws the depth-sorted actors, effects and controls over the animated ground shader.
- footwork.gd keeps each supporting foot at its planted position, predicts the other foot’s landing and solves each knee in 3D before projecting it onto the sprite. The walk, jog and run share a continuous step phase. At running speed the trailing foot pushes off before the lead foot lands. The pelvis compresses on landing and the heel rises into recovery. The heel lifts first during a stride and the boot settles flat on contact, triggering a footstep sound. The shoulders turn opposite the hips. Acceleration and braking shift the torso over the planted foot. The trailing boot folds higher and later as speed rises.
- magic.gd draws effects grounded in the world. Cracks and sigils sit under the combatants. Fire, ice, waves and projectiles share the character depth sort. Curved attacks sort in narrow strips around the hero. Four moving lights guide rim highlights, cast shadows and broken reflections on the water. A traveling wave refracts the floor and pushes aside grass.
- `rill.gd` directs the Cider Road, its encounters, checkpoints, chart and guaranteed drops. `bestiary.gd` handles the five local enemies and their warnings. `tools/rillhaven.py` builds the riverbanks, roads, houses, landscape and navigation grid.
- gear.gd defines 34 items in five slots. sound.gd manages positional voices, nearby ambience, menu feedback and music transitions. default_bus_layout.tres defines the room, compression and master limiter.

## Code-drawn art

![The open gate to Nightfall Vault](docs/gate.png)

![The open gate in Nightfall Vault](docs/nightfall.png)

Characters and solid scenery use real-time geometry. The landscapes, grass, surface textures and most interface elements use precomputed pixel art. The image builders use geometry, palette ramps, and seeded noise, with no source images. Cinzel is distributed under the included SIL OFL.

- `tools/wilds.py` builds two 4096 × 2688 landscapes using stonework and ornament primitives from `tools/sanctuary.py`. The game loads one landscape at a time. Each bridge spans a channel cut between its banks. Open arches preserve the moving water below. The landscape’s alpha channel stores water depth. The ground shader refracts submerged stones and bridge reflections, adds moving caustics, foam and a wake. Terrain, scenery, actors and their projected shadows sample the same moving shafts in `art/skylight.gdshaderinc`. The quarter-resolution light maps store shadow coverage, the height of the object casting the shadow and light from fires and shrines. This lets a character's boots enter shadow while the helmet still catches the sun.
- `tools/shadows.py` projects the neutral tree meshes, carved relief and facade surfaces into the same plan as the terrain. The quarter-resolution field stores coverage, coverage-weighted blocker height up to 1275 pixels, and local light. Rebuild it after changing scenery, tree proportions or terrain. Run `godot --headless -s tests/shadows.gd` to check the casts against live scenery dimensions.
- `tools/strand.py` builds the three coastal headlands and checks access to the named locations. `tools/beacon.py` paints the priory, lighthouse, cypresses and skiffs. `tools/illuminations.py` keeps the coastal chart on its own page to stay inside the texture size limit.
- `tools/aurelis.py` constructs the city streets, canals, mosaics and light field. It calls `tools/basilica.py` for the minster, chapels and lantern towers and `tools/heliostat.py` for the mirror, fountain and lamp. The street plan drives navigation, the illustrated map and the opening camera.
- `tools/hamlet.py` paints the timber mills from two visible walls and pitched roof planes. `tools/weathering.py` adds rubble, lichen and broken courses to the structures and their approaches. These run as part of the landscape and scenery builds.
- `tools/ancients.py` draws each oak with tapered, curved limbs, ridges of bark, roots, moss and clusters of leaves. `tools/cathedral.py` draws the carved pillars, winged sentinels, gates, bridges and smaller stonework.
- `tools/sunmeads.py` generates the third 4096 × 2688 landscape, light field, navigation grid and harvest atlas. The river depth field, roads, ford shallows and pass are shared by rendering and traversal. Rebuild all art with `./tests/rebuild-art.sh` to verify byte-for-byte reproduction.
- `tools/wilds.py` packs grass and gate bars into a sprite sheet, places the props and checks that every objective is reachable. The older standalone sanctuary backgrounds remain reproducible and are excluded from Android exports.
- `tools/ancients.py` supplies the broadleaf forks and twig tips. `tools/relief.py` places curved groups of leaves at different depths around them. `tools/conifers.py` builds fir whorls, coastal cypresses and their root flares. Each tree uses a shared mesh with painted textures and a fixed ground pivot.
- `tools/relief.py` builds the scenery meshes and paints their textures. Run it after `tools/wilds.py`. The fixed camera pitch is built into the mesh coordinates. `relief.gd` loads each mesh once, encoding its depth in the red vertex channel. `art/actors.gdshader` projects the surfaces relative to the center of the view. The deck, far railing and near parapet have separate meshes on all 14 bridges.
- `tools/figures.py` builds 94 indexed joint-local parts in `art/cast.meshbin`, a nine-ramp palette and 259 pose samples in `art/rig.json`. The hero has six armor assemblies, five mantles, five sets of greaves and boots and four helmets. The character builder reuses the color ramps and action curves in `tools/draw.py` and the solid geometry in `tools/armory.py`. The 45 earlier character sheets and the old frame table remain available for comparison and are excluded from Android exports.
- `arms.gd` solves elbows in 3D, blends stride effort into the torso pose and locks both palms to the same shaft as their spacing changes. `carriage.gd` blends the grips and compensates for body roll at ground contact. Hands, collars and the projected blade turn in the same coordinate system. The model axis drives the attack sweep and projectile socket. Arrows draw from the animated bowstring and both Oracle and player spell effects use their respective crystal positions.
- `cast.gd` uses one orthographic 3D viewport. It reuses geometry instances and gives each visible character a separate region. Depth testing resolves the limbs, cape and held item. The canvas compositor uses the stored depth to sort sections of the knight around props, enemies and trails in the 2D world. Inventory portraits, slot icons, dash echoes and tumbling drops use the same meshes.
- `art/cast.gdshader` deforms cloth and crests from fixed anchors, shades smooth curves and hard facets in discrete bands and packs material, shade and depth into the render target. Embroidery, visor slits and trim use palette steps chosen in the model builder. Both kinds of surface still receive light from the scene. `art/actors.gdshader` resolves the palette and draws silhouette outlines, contact seams and highlights from the world lights. The shadow is projected from the live silhouette.
- The Husk, Nightwing, Oracle and Hollow King each have a separate set of parts. The shared runtime poses their limbs through pursuit, anticipation, attack, recoil and recovery. Wings fold on the dive and the Oracle's staff passes through the same release pose used by the projectile code.
- `tools/magic.py` bakes 157 pixel sprites into a single sheet. The frame table records the ground anchor of each trimmed sprite, including separate near and far halves for Tidal Heal.
- `tools/horizon.py` draws the castle, lake, foreground, knight, windblown fabric, embossed title and map illustrations. The cloud field moves behind the sunlit towers. A shared gust drives 20 pennants, swaying pines, branches, meadow flowers, the helmet plume and the cape. The knight's shoulder movement carries the cloth and blade while the boots stay planted. The plume and cape use separate panels in `mantle.gd` so their free ends can move independently. Options → Motion → Still freezes the panorama.
- `tools/daybreak.cjs` draws the winged Daybreak knight. `tools/icon.py` renders the launcher icon, startup portrait and separate sky, armor and themed icon layers for Android.
- `tools/metal.py` draws the interface medallions and sets the same portrait inside the health bezel. The Relic Vault displays equipped gear on a larger character model.
- `tools/music.py` and `tools/overture.py` reproduce the earlier synthesized scores in `art/`. Android exports exclude those tracks.

![Weapon skills and cape specials in the first two combat regions](docs/abilities.png)

![The original v0.12.0 equipment sheet, retained for comparison](docs/facings.png)

![Equipped hero in the Relic Vault](docs/vault.png)

The baked assets are included in Git. From the project root, regenerate the visuals with Python, Pillow, NumPy and SciPy. The launcher and HUD builders also need Node.js and the sharp module. This build used Node.js 24 and sharp 0.35.5. If sharp is missing, install it with `npm install --prefix /tmp/lu-art sharp@0.35.5` and run `export NODE_PATH=/tmp/lu-art/node_modules` before rebuilding.

```sh
python tools/draw.py
python tools/figures.py
python tools/magic.py
python tools/metal.py
python tools/icon.py
python tools/horizon.py
python tools/sanctuary.py
python tools/wilds.py
python tools/sunmeads.py
python tools/relief.py
python tools/aurelis.py
python tools/strand.py
python tools/rillhaven.py
python tools/illuminations.py
python tools/shadows.py
./tests/rebuild-art.sh
```

The check rebuilds the meshes, images, rig and frame table in an empty directory and compares them byte for byte. For exact rasterization this build used Python 3.12.14, Pillow 13.0.0, NumPy 2.3.5 and SciPy 1.17.0.

## Android

Install matching Godot templates. In Godot editor settings configure the Java SDK and Android SDK. To build an update, supply the existing test signing key through `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. The tested toolchain used OpenJDK 21, Android platform 36, build-tools 36.0.0 and platform-tools. No Gradle project or external Godot plugins are required.

```sh
mkdir -p ../build
godot --headless --export-release Android ../build/LegendsUnbound.apk
apksigner verify --verbose ../build/LegendsUnbound.apk
adb install -r ../build/LegendsUnbound.apk
```

Keep signing keys outside the repository. The test build is debug signed. Before distribution, profile on actual phones, including simultaneous touch, background/resume, sustained frame time and thermal load. The landscape viewport expands to reveal more of the landscape on wide phones. Android uses immersive edge-to-edge rendering. HUD anchors and their touch targets share a 3% margin on each side. Menus are centered in the full viewport. A store release needs private release signing and an Android App Bundle. iOS export will require macOS, Xcode, a separate preset, provisioning and device validation.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --audio-driver Dummy -s tests/backdrop.gd` to check rendered motion during loading, on an older Reduced save, after changing the setting and after returning from gameplay. For the environmental checks, run the following from the project root.

```bash
for suite in tracks insects litter fauna shoal; do
    XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s "tests/$suite.gd" || exit 1
done
```

Run the wildlife, courtyard and grass checks with

```bash
for test in roosts plumage song courtyard grass; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s "tests/$test.gd" || exit 1
done
```

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/potions.gd` for pickup, effect, selector and persistence checks. On a graphical display, use `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --audio-driver Dummy -s tests/controls.gd` to test the touch layout editor.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --audio-driver Dummy -s tests/pause.gd` with a graphical display to test the pause controls. It checks audio buses, multitouch, mouse and keyboard input, four viewport shapes, camera shake, light water rendering, save migration and nested menu navigation.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/chests.gd` to check the opening, range, movement around the case, light, reward, repeat visits and save recovery for every chest.

Run `godot --headless -s tests/lamplight.gd` to check regional light coverage, fixture selection, range and activation. Use `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s tests/lighting.gd` to measure the rendered light and shadows on the knight.

Run `godot --headless -s tests/depth.gd` to check both sides of the walls, overlap order, bridge rails, shared gate steps and camera culling on all six maps.

Run `godot --headless -s tests/sword_rig.gd` to sample joint lengths, elbow continuity and floor clearance in 16 directions, with and without a shortened grip.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/swords.gd` to check all 15 strikes, hand placement, contact and recovery. With a graphical display, run `XDG_DATA_HOME="$(mktemp -d)" godot --fixed-fps 30 --write-movie /tmp/swords.avi -s tests/sword_reel.gd` to compare each combo at two angles at 66% speed.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/prologue.gd` to play the opening, revive, reload, equip Frostbrand and enter the Dawnwild. Run the same command with `tests/strand_reel.gd` and `--write-movie /tmp/strand.avi --fixed-fps 30` in place of the headless and dummy drivers to record the route.

Run `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/updates.gd` for offline checks of version selection, release validation, failed transfers, checksum verification and cleanup. The home tests exercise the update menu with simulated responses.

Use `XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/residents.gd` to check all 26 visits and ten shops. With a display, run `XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s tests/interiors.gd` to check the four rooms in each motion mode.

For combat timing, navigation and spell placement, run the first loop below. The remaining checks need a graphical display. Each test uses a fresh save directory.

```sh
for suite in contact guidance spellwork; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s "tests/$suite.gd" || exit 1
done
for suite in presentation sightlines; do
  XDG_DATA_HOME="$(mktemp -d)" godot --resolution 960x540 --audio-driver Dummy -s "tests/$suite.gd" || exit 1
done
XDG_DATA_HOME="$(mktemp -d)" godot --resolution 1280x720 --audio-driver Dummy -s tests/landing.gd
```

## Publish a tested Android build

Increment the version code and version name in `export_presets.cfg` before exporting. Use the same three-part version number in `project.godot`. Use the same signing key so Android can install updates over existing saves. After pushing the tested source to main, run `tools/publish-android.sh` with Android build-tools on PATH and GitHub CLI access. It checks the package, version, signature and alignment, updates the android-apk branch, then creates the matching GitHub Release. GitHub Actions verifies the checksum and attaches the exact APK. The workflow can also be rerun manually for a published tag if the upload fails.
