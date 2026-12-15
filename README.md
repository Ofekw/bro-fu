# Bro-Fu: Night Shift

One vacancy, four superheroes, no paid time off. A single-screen local PvP platform game for Windows x64, built with Godot 4.8 and typed GDScript. The pixel art, synth sounds, heroes and rooftop arenas are original and generated in the game. Expect exaggerated pixel blood and flying robot parts.

## Clock in

Extract the Windows ZIP and run `Bro-Fu.exe`. Press **F**, **K**, or **A/X** on a gamepad to join. Your numbered card lights up. Press Join again in the lobby or pause to **find your card** without moving the gold selector.

Before joining, move the gold seat selector with **Left/Right**, **A/D**, or **D-pad Left/Right**. The stick moves your fighter, not the selector. With four seats filled, **P1 + P3** face **P2 + P4**. **C / pad RB** fills an open slot with a CPU or removes a CPU. **G / L / pad B** leaves your own slot. A solo player can press **F**, then **C** three times for a full 2v2.

**Sharing one keyboard?** From an empty lobby, press **F, C, K, C, Enter** to team up as WASD and arrows against two CPUs. **F, K, C, C, Enter** puts you on opposite teams with a CPU partner each. Teams lock at the start, even if you pause to swap pilots.

**Tab / pad Y** switches modes. **Enter / Start** begins a match, skips a settled round result, or rematches with the same seats. Extra starts during the countdown are ignored. **Esc / Back** pauses even during the countdown; **Enter / Start** resumes. **F11** toggles fullscreen; **M** toggles sound.

| Controls | Move | Jump | Drop through | Attack | Dash |
|---|---|---|---|---|---|
| Keyboard F | A / D | W | S | F | G |
| Keyboard K | Left / Right | Up | Down | K | L |
| Gamepad | Left stick / D-pad | A | Down | X | B |

Pad buttons use Xbox positions: south jumps, west attacks, east dashes. Push the stick mostly down to drop through a roof; ease it back toward center before dropping again. A diagonal run stays on the roof. Holding D-pad Left or Right overrides the stick, even when taking a seat. Release to steer with the stick again. Use four pads or two keyboard layouts plus two pads. Some physical keyboards limit simultaneous keys.

In pause, wait for the **Yield** and **Lobby** prompts, then press your **Dash** button to hand your fighter to the CPU or **Esc / Back** to return to the lobby. The first 0.38 seconds ignore those presses, so a dodge can't accidentally give away a seat. An unused device can select a CPU and join it. A dropped pad pauses the match with CPU cover; a returning player gets their old seat first if still CPU-controlled. If the controller reconnects as a new device, select the seat manually. Pausing preserves queued jumps and counters. Switching pilots cancels those inputs but keeps health, team and score.

## One life per map

- Two seats duel. Three play free-for-all, rotating through the left roof, right roof and bridge each map. All three face an equally close first pickup; the bridge player approaches the center from either side. Four automatically split into **AM (P1 + P3, square badges)** and **PM (P2 + P4, round badges)** with no friendly fire. Your tie, split ribbons, battery pack or wing stays with P1, P2, P3 or P4 respectively, even when your suit changes.
- The last side standing ends the map. Eliminations on the same tick count together. **Slayer** adds credited opponent KOs over **exactly seven** maps, even after a clinch. The intermission shows just that map's KOs; the top scores are the running totals. The highest total wins; tied leaders draw. Trades count, but the grid awards no kills. In 2v2 Slayer, **KO BY P1** on your card means P1 scored, even if their cast landed after they went out. A grid KO just says **OUT**.
- **Last Man Standing** gives the last surviving side one point. **First to four** wins. The countdown names anyone on match point. A wipe gives no point; draws or split three-way scores can extend the usual best of seven.
- Each round opens a new mirrored map. A district can appear twice in a row, never three times. Look for the coffee cup on Uptown's stair climb, the split sunset between The Cut's high outer roofs, or the freight crane over Switchyard's zigzag. The six-digit seed at bottom right identifies the layout for that player count.
- The center lift and cracking glass are optional shortcuts. A warning at 19 seconds precedes the closing grid at 22. At 33 seconds, **Blackout** damage goes through guards until the round resolves.

The final timecard shows **total KOs across all seven maps** or **survival points**. The portraits belong to the series winner, including both partners in 2v2 even if they went out on the last map. A draw has no winning portrait.

When the two white lights meet, the strip turns gold for the last tenth of a second before **GO**. Tap Jump, Drop, Attack or Dash while it's gold to queue the move for the first playable moment. For Drop, press Down again rather than holding it from the last map.

Tap Jump for a short hop, hold to climb, jump again in air, or jump against a side rail to kick away. Hold toward a nearby rail and press Jump and Dash together for a diagonal escape, even from the floor. Away from the wall, pressing Jump during a dash queues a hop or an available air jump for the exit. Tap for a short jump or keep holding for height.

Dash on the ground or in air. The white ring consumes incoming hits, even ones headed for a teammate behind you. If two guards meet the same hit at the same point, the newer dash takes it. Dash just before impact for **gold diamonds and a rising chime**: the bar under your number refills sooner. Tap Attack in the ring to queue a counter if the cast is ready at or shortly after the exit, or hold to cast repeatedly. Face a rival to angle a cast toward them. The **Temp** already has a usable attack.

### Read the kiosks

Touch a diamond to transform until another pickup or the next map. Each arena offers three mirrored choices from **240** combinations. The icon tells the hero. The small mark underneath tells the pattern; its name also appears during the countdown. The HUD shows your equipped pattern and effect. Each hero keeps a distinct cast sound across all variants, like Skip Ad's three blips or Cashback's double chime.

| Mark | Pattern | What to expect |
|---|---|---|
| Solid gold diamond | Heavy | One double-strength cast |
| Three rays | Fan | Immediate wide coverage |
| Two dots | Echo | A delayed repeat from the same spot |
| Outward arrows joined by a line | Back | Front and rear at once |
| Three bars | Stack | Three staggered lanes, slower recovery, at most two hits per rival |
| Inward arrows around a white dot | Pincer | A second pulse closes in from ahead |

**Spin Doc** throws a returning disc; catching the current main disc trims dash and cast recovery. **Hype Man** sends an expanding wave. **Tax Comet** arcs into a burst. **Skip Ad** blinks over safe gaps. **Buzz CEO** curves after nearby rivals. **Cashback** bounces off roofs. **Orb Boss** circles before release. **Late Fee** marks a future pulse; get out before the ring fills. Effects push away from the caster, pull inward, lift the target, frost their movement or grant the caster haste.

## Reproducible playtests

From the repository root in PowerShell, point `$godot` at the Godot 4.8 console executable. These runs load `game\main.tscn`, send ordinary viewport input events and advance the same 60 Hz game tick as the release. The driver does not supply replacement combat, scores or CPU logic. No editor or asset import is needed. Each headless process can run independently without desktop focus. Give concurrent processes separate `--log-file` paths if saving engine logs.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=rush,kite,guard,rush
& $godot --headless --path . --script .\tests\drive.gd -- --seed=424242 --mode=last --seats=rush,guard,cpu,cpu --mixed --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=2 --mode=last --seats=surge,surge,surge --seconds=38
```

Use two to four comma-separated seats. `cpu` uses the shipping CPU. `rush`, `guard`, `kite`, `wall` and `sample` use simulated controls to chase, counter, retreat, chain wall kicks into dashes or take the starting kiosk and hold fire. `idle` stands still; `surge` times dodges against the closing grid. The default simulates separate pads; `--mixed` uses the F and K layouts for the first two non-CPU positions if they occupy P1 and P2. The first kiosk pair on seeds 0 through 239 covers every variant in order (try 0 for Heavy Spin Doc, 19 for Echo Skip Ad, 32 for Stack Spin Doc and 47 for Pincer Late Fee).

For precise inputs, `tape` changes its held buttons at each `frame:seat:buttons` entry. Frames and seats start at 1. `L R J F D S` mean left, right, jump, fire, dash and drop; an empty button field releases everything. Example: run toward the first pickup, jump, dash and counter.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=0 --mode=last --seats=tape,cpu --moves=69:1:RF,86:1:RJF,103:1:RFD,116:1:F,160:1: --seconds=8 --detail
```

Output is a stream of JSON lines after Godot's startup banner. `frame` is absolute; `in_map` starts at GO. `--detail` includes casts, pickups, hits and movement events. A `perfect` is also counted in `absorb`; `GRID` has no attacker. `summary` reports scores, counters and whether the series finished within `--seconds` (default 300, max 900). A timed sample isn't a match win. Re-run the same inputs with graphics and an absolute PNG path for a real viewport capture. Omit `--frame` to capture the first KO. Headless mode has no framebuffer.

```powershell
& $godot --audio-driver Dummy --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=cpu,cpu,cpu,cpu --frame=1237 "--capture=$PWD\action.png"
```

## Build and check

Use the matching Godot 4.8 Windows x86_64 release template. The preset embeds game resources in the executable and excludes the test directory. Keep the [Godot license notice](https://godotengine.org/license/) with redistributed builds.

```powershell
New-Item -ItemType Directory -Force .\dist | Out-Null
& $godot --headless --path . --import
& $godot --headless --path . --export-release 'Windows Desktop' .\dist\Bro-Fu.exe
foreach ($suite in 'controls','movement','arenas','powers','counterplay','series','game') {
    & $godot --headless --path . --script ".\tests\$suite.gd"
    if ($LASTEXITCODE) { throw "$suite failed" }
}
```