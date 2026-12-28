# Architecture

Bro-Fu is one simulation with a view on top of it. The simulation is plain data stepped 60 times a second. The view reads that data and draws it. Headless runs, such as every test suite except `tests/hud.gd`, create no view at all.

## The rule

**The view reads the simulation and never changes it.** Anything that affects who wins lives in the simulation. Anything that only affects how it looks lives in the view, and no simulation file may depend on it.

## A tick

`game/main.gd` runs everything in `tick(dt)`: it samples controls, lets the CPU players decide, steps `Series`, then tells the view and the interface to catch up. Views animate from `tick(dt)` and seeded random numbers, never from the wall clock, so a capture of the same match always comes out the same.

`Series` emits `event(kind, actor, target, at, value)` for everything that happens, such as a jump, hit, KO or new map. Views and sound react to events; they don't watch for changes themselves.

## Space

- The simulation counts pixels with **y pointing down**. A fighter's `pos` is at its feet and its hitbox is 32 px tall.
- 3D space is `Vector3(x, -y, z) / 32`, so that hitbox is **1 unit tall** and y points up. `Stage.place()` does the conversion.
- The fight happens at **z = 0**. The camera is at +z looking towards -z, and scenery recedes towards -z.
- `arena.view` maps simulation pixels to a 1280 x 720 screen by one scale and one shift. The 3D camera puts the z = 0 plane in exactly the same place, so mouse aim and every marker in the interface use `arena.view` in both views.
- The eye leans a little towards the action and the lens shifts back by as much. The fight stays exactly where it was while everything nearer or farther slides past it, so there is parallax even when the view holds still. Still Scenery stops it.
- The view can pass the left and right edges, and `arena.view` never jumps back by an arena width, so scenery can scroll for ever.
- The world wraps in x and y. Draw anything near a seam on both sides of it, except somebody who hangs whole in the picture while it turns (`overlay.reach()`).

## Data the view reads

- **Ground.** `arena.ground` is `game/ground.gd`, a plain data class. `CELL` is a cell's size in pixels. `columns`, `rows` and `cells: PackedByteArray` hold the grid row by row, where 0 is air, 1 dirt, 2 harder rock and 3 bedrock that never breaks. `changes: Array[Rect2i]` lists the cell areas edited since the view last cleared it, cut at the seams. A new map or a turn brings a new object, so rebuild when the reference differs. Fighters climb rock in 8 px steps; flat drawing adds `Vector2(0, settle)` to `pos` to smooth that out. Every hole also emits `event(&"dig", actor, -1, centre, radius)`.
- **Day and night.** `arena.night: bool` comes from the map seed and the MIX / DAY / NIGHT house rule. The light never changes during a round.
- **Turning the world.** Three cards show another side of it. *Swing* spins it a quarter turn about its vertical axis, *Roll* tips it over in the plane of the fight, and *Flip* goes on past that onto its head. About once a round the arena also makes one of those turns by itself, on a clock with its own dice (`arena.stirs`). A map has two sides. `arena.far` is the one not in play and goes by the same names as the arena itself: `ground`, `platforms`, `doors` and so on. The arena swaps the two on the first tick of a turn, then `arena.turn` is set for as long as it lasts, with the side it comes `from`, the side it goes `to`, its `progress` and which `way`. Fighters hang where they are meanwhile. Only whoever an edge of the picture would cut in two comes in from there first (`turn.inward`), and whoever the rock would land on is moved clear of it (`turn.aside`, which counts both).
- **Fighters.** `game/view/crew/fighter_model.gd` is a `Node3D` with its origin at the feet, +Y up, facing +X. `static func build(player: int)` makes the bro that player has picked and `func pose(body: Fighter, dt: float)` animates it from the simulation, `settle` included. The stage puts it at `Stage.place(body.pos)` and draws it 1.35 times as tall as its hitbox, so it reads from across a room. Each player then moves a unit nearer the eye than the one before and shrinks to match, which changes nothing on screen but stops two who overlap from cutting through each other. Whoever has just come in stands in front of them all. A fist or a pair of boots that can hit someone burns white, in front of everyone, for exactly that long (`fore` and `heat` in `bro.gdshader`).
- **Sword power-ups.** `series.perks` is `game/perks.gd`, or null without swords. `kits[id]` lists what a player carries, the oldest first, `prize` is the one on the map and `fuses` are swords about to blow up. A prize whose `world` isn't NORMAL turns the canyon, and then its `perk` doesn't count: `_plan_next()` decides that a second before it comes up, among the turns that are switched on (`Rules.CARDS` has their bits in `rules.perks`, above those of the swords), and `_hold_out()` calls `series.turn_over()` for whoever touches it. If the round is over before the canyon has turned, `series.owed` keeps that turn for the next map, where `_make_good()` gives the warning before GO. `game/view/blade.gd` says what a beam looks like with any of them: `strokes(kit)` for one sword. Everything that draws a sword takes its shape from there. `Icon.perk(kind)` is the sign for one and shows what it does, because eight little swords in a circle all look the same in a fight.

## Colour

`game/view/look.gd` is the only source of colour, light, sky and haze, for 3D and for the interface. Take colours from it by name and add new ones there. Shadow is cobalt or violet, never black or grey, and the brightest thing on screen is always energy.

An hour of the day is one dictionary in `look.gd`, and `Look.apply()` repaints every material for it. Materials share one light, `light.gdshaderinc`, through global shader parameters. Meshes hold no hour of their own, so changing it rebuilds nothing. The rock of the fight is the exception: its colours are in its mesh, so `World.show_map()` has to follow `Look.apply()`. Get materials from `Look.rock()`, `Look.far_rock()`, `Look.paint()`, `Look.cloud()` and `Look.neon()`.

The Compatibility renderer passes colours straight through, so shaders work in sRGB and a palette colour comes out exactly as written.

## Switches

`Main` has two switches for its look. Set them before it enters the tree, in the page's address or on the command line. `stage_night` (`?night=1`, `--night=1`) forces the canyon to night with 1 and to day with 0. `stage_weather` (`?weather=1`, `--weather=1`) keeps one of the hour's kinds of weather for good, counted from 0 in the order of `weathers` in `look.gd`. One more only works in the address or on the command line, and only as long as somebody still has to choose. `gold=royal` is how the golden sword looks: solid gold in a pale light, with rays round it and a crown for whoever has it. `gold=metal` is the same without light, rays and crown, `gold=crown` has both but is still a beam, and `gold=beam` is how it used to be.

A browser builds a shader the first time something uses it, which can take half a second. `Stage` draws a speck of everything in the scene while the game loads, so have every material in the tree by the end of its `_ready()`.

The engine also builds every 3D material four times over for scenes lit by a sky, before anything is drawn. Nothing here is, so the page (`html/head_include` in `export_presets.cfg`) gives the browser empty programs for those, which halves the wait on a first visit. Never give the 3D view an `Environment` with a sky: on the web everything in it would vanish.

The game draws at the window's own resolution with 4x MSAA. Mouse positions and the interface count in 1280 x 720 whatever its size.

## Who owns what

Several people and agents work on this at once. Edit only your own part and ask for the rest.

| Part | Files |
|---|---|
| 3D stage and world | `game/view/` except `crew/`, `game/main.gd`, `project.godot`, `export_presets.cfg`, `.github/`, `licenses/`, this file |
| Fighters | `game/view/crew/` |
| Ground, maps, the camera's path and the turning powers | `game/ground.gd`, `framing.gd`, `arena.gd`, `fighter.gd`, `debris.gd`, `cpu.gd`, `series.gd`, `objective.gd`, `rules.gd`, `powers.gd` and their test suites |
| Title, menus and HUD | `game/settings.gd`, `game/ui/` and the on-screen words in `game/main.gd` |
| Music, sound effects and rumble | `game/sound.gd`, `game/audio/`, `game/rumble.gd`, `tools/audio/`, the `_sound` and `_rumble` lines in `game/main.gd`, and `[audio]` in `project.godot` |
| Playtest lab | `tests/drive.gd`, `tools/` |
| Sword power-ups | `game/perks.gd`, `game/view/blade.gd`, `tests/perks.gd` |

## The 3D view's files

- `stage.gd`: the root. Owns the camera and passes each tick on.
- `jolt.gd`: one push of the whole picture, up to 11 pixels, that swings back in a quarter of a second: down when a big block of rock lands, the world locks into place after a turn or the canyon hits the ground. `stage.gd` puts it on the camera's `h_offset` and `v_offset`, so aim never notices. Off without Dynamic Camera and under Still Scenery. A test that measures the screen has to tick the stage once first, or the camera isn't in place yet.
- `look.gd`: palette, hours and materials. The shaders beside it are what those materials run.
- `heavens.gd`: sky colour, sun and stars, which ride on the camera. The stars twinkle and fall.
- `backdrop.gd`: the canyon behind the fight, from the near valley to three rows of mesas out to the horizon. Each map arranges the same shapes afresh, in rows that repeat for ever. However thick the haze, rock keeps a share of its bands (`traces` in `look.gd`), and the last row sinks into the colour of the horizon. A wind takes along the clouds and their shadows on the valley floor.
- `valley.gd`: that floor, flat steps of rock down to a river that runs through the gate. Its `under()` tells how high up something has to stand on it.
- `fliers.gd`: the hot-air balloons over the canyon.
- `weather.gd`: the weather over the canyon, which comes and goes during a map: dust storms and sun showers by day, an aurora, thunderstorms and falling stars by night. It only touches what stands behind the fight. Its aurora and its rainbow share `glimmer.gdshader` with the stars.
- `rocks.gd`: shapes of banded rock. The mesas are all buttresses and gullies, and light from one side splits each into a warm flank and a cool one, however far off it is.
- `shape.gd`: builds flat-shaded meshes a face at a time.
- `world.gd`: both sides of the map's rock and everything fixed to them, and the turn that swaps them. In a Swing its `whip` says how far the canyon behind has swept past. `stage.gd` slants the canyon by it, so whatever stands further off goes further, and sets the global `look_whip`, by which `row_trail()` in `row.gdshaderinc` drags out everything in the canyon's rows. Halfway it's too fast to follow, and there it starts over from the other side, so it ends where it was. When the canyon turns onto its head (`turn.quarters` is 2), the landscape goes round with the rock, and `passes` says so for as long as it lasts.
- `fall.gd`: Tilt World, the canyon that falls onto its back and lies there until somebody gets the prize that stands it up again or the round is over. The rock leans back about the bottom edge of the map while the eye climbs over it, so the ground ends up facing the camera and every place on the map shows where it always was. `over` and `climb` are those two angles. `world.gd` leans the standing rock by them until it hits the ground, and from then on `upland.gd` is the ground. Up and down on the lying map is `arena.rise` on the screen. `Fall.shift(body)` and `Fall.moved()` lift people and events by it, so everything drawn over somebody goes through them. The ground under anybody's feet is `relief.under(place)`, which goes down into the pits, while `relief.at()` only knows the hills. A thin ring shows where whoever is at the controls will come down (`body.landing`), and it fills up until they do. Round the feet of somebody they're about to land on (`body.prey`) it's bolder, with four wedges that point at it. Computers only have that one, and only when it's a person they'd get. In a pit the ring is there for whoever is punched in as well, and the floor is lit for exactly as long as Jump springs them straight out (`Slopes.ripe()`). When it hits the ground everybody is thrown apart: `Slopes.scatter()` finds each a place in full view, `arena.thrown` carries them there from 0 to 1, `Fall.soars(body)` sends whoever is highest in the picture up the furthest, and `trick()` in `crew/bro.gd` gives every player a stunt of their own that's over before they land.
- `upland.gd`, `upland.gdshader`: the lying ground, made from the heights in `relief.gd` in pieces of 220 pixels. Tops, slopes and low ground are big flat facets, and the layers of the rock show on its cliffs. A few jobs a tick build a whole map before it's needed. The facets are those of the rock before anybody cut into it, and they stay. What's gone since is in two small pictures: how high the rock still is in every cell (`_cuts`), and where the edges of the holes are, which comes from `hollows.gd`. The shader follows the line of sight through them on down to the wall or the floor of the hole, so a hole of any shape shows at once. Inside one cell all of that is flat, so it goes from cell to cell and works out exactly where the two meet. `Look.hills` says which of three looks its slopes have, `hills=` in the address sets it, the shader is only built for that one, and one of them will stay: the flat one with striped cliffs, soft slopes, and dunes in the colors of the standing canyon. In the last one every facet gets its color from how high it is and how far it faces the light: sides in the light are plain, the others show the layers of the rock, and every hill in the open is a dome of three rings (`_dome()`). `relief.pits` are deep round holes that people can be punched into, with a bright line round the edge and dark sides. When a sword with BLAST tears one open in the middle of a round, `cave()` lets the shader cut it into the ground as it was, with sides and a floor of its own, until the pieces around it have been built anew. The river winds through the low ground if there's room for one, and round the pits. When the canyon lands, the sand buckles round the foot of every rock and a ridge rolls away through the low ground, both in the shader.
- `hollows.gd`: everything that has been cut out of the lying ground, as shapes with flat sides and sharp corners. Holes that meet become one, and so do two with only a thin bit of rock between them, so the edges stay clean however often somebody cuts there. The sides are walls with the layers of the rock on them, except on the side towards the viewer, where the rock would hide a wall. There the hole gets wider and goes out further, and one broad ramp of a few big facets leads down into it. `rims` is the picture of all the sides for the shader, in which every cell knows up to four that matter there.
- `slam.gd` and `puffs.gdshader`: the dust that rolls up behind the far edge of the ground as the rock hits it. It's there at once as a wide ridge, still dark with earth. That splits in the middle into two swells of pale dust, a tall one and a low one, and they run off to either side. It's calmer and paler than anybody in front of it, because everybody has to find their fighter right then. For a canyon that gets up, there's a low bank of the same dust along that edge and the sand that slides off it. Also the drops when somebody runs through the river, and the dust when they land in a pit.
- `block.gd`: the rest of the block of rock both sides are carved from. It comes up behind the fight just before a turn, goes round with it and sinks again. While it turns, its wall closes up to the ledges, and rock and wall change into the same broad bands in plain light (`Terrain.light_up()`, `bare` in `terrain.gdshader`, `broad` and `sides` in `look.gd`), so they read as one mass. The edge between its faces lights up. `tests\hud.gd` checks that no canyon shows through it.
- `whirl.gd`: what flies past in a Swing: lumps of rock, and the lines of colour that the canyon turns into while it's at its fastest. It all stays behind `Stage.BEFORE`, is gone when the turn is over, and comes from the map's key and the turn's progress alone.
- `keel.gd`: the rough undersides of the canyon. The map ends right at the edges of the view, so they only show while it turns onto its head: mesas hang from its foot, and from the foot that comes in from above. `world.gd` has them made a few pieces at a time in the second before, so nobody feels it.
- `terrain.gd`: the rock and ledges of one side, a block of the map at a time. A block is rebuilt when a hole touches it.
- `outline.gd`: turns the ground's cells into the smooth edges that `terrain.gd` builds on, with round holes.
- `boulders.gd`: rock that has come loose, with its cracks, the pulsing line round it and the striped strip where it will land.
- `props.gd` and `props/`: doors, launch pads, spikes, the lift and glass bridges.
- `blade.gd`: the shape of a sword's beam with any three power-ups, as lines that get wider and narrower. `metal()` forges the golden sword out of the same lines, so it can carry every power-up as well.
- `blades.gd`: stand-in swords drawn flat over the picture, with the prize on the map and the ring and flash of one that blows up. A prize for a sword is a round disc. One that turns the canyon is a square card.
- `card.gd`: the sign on that card. A toy canyon in a square frame swings, rolls, turns onto its head or falls onto its back the way the real one will, and an arrow round it points that way. For its head there's one on either side. For the way back the arrows turn round as well. It's flat faces seen in 3D that can be drawn on any `CanvasItem`, so the menus can show it too. Each step of a turn is one mesh, cut when it's first needed and then kept.
- `verdict.gd`: who did it, from far away. For a blink after a throw knocks somebody out, the whole way it came burns in the colour of whoever threw it, off every wall. Nothing else may leave that light. Over the fight, `ui/marker.gd` leaves a big skull in the colour of whoever is out, beside the stone of whoever did it.
- `beacons.gd`: the light of every sword. Whoever holds one stands in it, and that's how to tell from across the room who's where and who can cut. One that nobody holds lies in a pool of it that breathes, and nothing else in the canyon does.
- `calm.gd`: soft patches that quieten the scenery behind every fighter and knockout, so the fight stands out. In a Swing they lie over the turning block.
- `actors.gd`: the fighters, with their copies across the seams.
- `crew/roster.gd`: the four bros. Each is a file in `crew/bros/` with his looks and his own way of moving, on top of `bro.gd`, which has what they share, and `physique.gd`, which turns a pose into bones. `facet.gd` builds their low-poly mesh.
- `crew/gore.gd` and `crew/wreck.gd`: the blood, and what's left of whoever is out: two halves that go on for a moment, a pancake, or pieces that come to rest. `crew/scraps.gd` is the one thing that flies off each of them.
- `heat.gd`: the glow round a fist or a pair of boots while it can hit, and the flash as those boots hit the floor. Only what's going to hurt someone is white-hot, so nothing else may be.
- `forms.gd` and `burn.gdshader`: shapes in layers, each with an outline of its own, for what blows leave in the air, and the look of what burns.
- `hang.gd`: puts something flat before or behind the fight without moving it on the screen.
- `lamps.gd`: the light that live fists and boots, fresh holes, blocked blows and knockouts throw on the rock and the props. `lamps.gdshaderinc` is the shaders' half of it.
- `blows.gd` and `blow_models.gd`: the rays of a knockout, the plates of a dash and a block, the streaks of a punch and a dive, the wake of a dash, the floor that a landing breaks, and sparks and dust. All of it is coloured, and none of it is white-hot.
- `overlay.gd`: what is still drawn flat, such as rubble, the ropes at the end and the rings where people will come down. The stage paints it on a picture of its own and hangs that between the rock and the fighters, because a canvas on top of the 3D scene would cover them.
- `lean.gd`: how the picture leans in the second before the canyon turns. The camera goes round the middle of the picture for it, and whatever is drawn flat over the fight asks `Lean.spot()` where it has to be. The other way round, `Lean.under()` turns the mouse's place on the screen into one on a level picture.
- `air.gd`: what everything that hangs in the air before the rock has in common: bars and shapes a little nearer than the fight, over the very pixels where they are in the fight. `beacons.gd`, `verdict.gd`, `ui/herald.gd` and the next two are built on it.
- `traces.gd`: splinters, where two fists or blades meet and where boots hit the floor.
- `prize.gd`: the prize on its rope, the bird that brings it and the heart that comes down for whoever catches it.
- `../blueprint.gd`: the ledges a turn is about to bring, and a mark for where everyone would land, drawn on the overlay.
- `../landing.gd`: the sword game only shows the people at the controls where a turn will put them: a ring for each.
