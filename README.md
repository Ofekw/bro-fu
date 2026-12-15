# Bro-Fu: Night Shift

One vacancy, four superheroes, no paid time off. A single-screen local PvP platform game for Windows x64, built with Godot 4.8 and typed GDScript. The pixel art, synth sounds, heroes and rooftop arenas are original and generated in the game. Expect exaggerated pixel blood and flying robot parts.

## Clock in

Extract the Windows ZIP and run `Bro-Fu.exe`. Press **F**, **K**, or **A/X** on a gamepad to join. Select a slot with **Left/Right**, **A/D**, or the D-pad. **C / pad RB** fills an open slot with a CPU or removes a CPU. **G / L / pad B** leaves your own slot. A solo player can press **F**, then **C** three times for a full 2v2. Each input keeps its slot number and color.

**Tab / pad Y** switches modes. **Enter / Start** begins a match, skips a settled round result, or rematches with the same seats. **Esc / Back** pauses; press it again to return to the lobby, or use **Enter / Start** to resume. **F11** toggles fullscreen; **M** toggles sound.

| Controls | Move | Jump | Drop through | Attack | Dash |
|---|---|---|---|---|---|
| Keyboard F | A / D | W | S | F | G |
| Keyboard K | Left / Right | Up | Down | K | L |
| Gamepad | Left stick / D-pad | A | Down | X | B |

Pad buttons use Xbox positions: south jumps, west attacks, east dashes. Use four pads or two keyboard layouts plus two pads. Some physical keyboards limit simultaneous keys.

In pause, use your **Dash** button to hand your fighter to the CPU. An unused device can select a CPU and join it. A dropped pad pauses the match with CPU cover; the same device or a returning keyboard gets its old seat first if still CPU-controlled. Select the seat manually if the pad came back with a different ID. No life, side or points reset.

## One life per map

- Two seats duel. Three play free-for-all, rotating through the left roof, right roof and bridge each map from a seeded starting order. Four automatically split into **AM (P1 + P3)** and **PM (P2 + P4)** with no friendly fire. The last side standing ends the map. Eliminations on the same tick count together.
- **Slayer** adds credited opponent KOs over **exactly seven** maps, even after a clinch. The highest total wins; tied leaders draw. Trades count, but the grid awards no kills.
- **Last Man Standing** gives the last surviving side one point. **First to four** wins. A wipe gives no point; draws or split three-way scores can extend the usual best of seven.
- A fresh mirrored district opens after each round. The center lift and cracking glass are optional shortcuts. A warning at 19 seconds precedes the closing grid at 22. At 33 seconds, **Blackout** damage goes through guards until the round resolves.

Tap Jump for a short hop, hold to climb, jump again in air, or jump against a side rail to kick away. Jump and Dash together on a wall for a diagonal escape. Dash on the ground or in air: the white ring consumes incoming hits; a well-timed absorb shortens recovery. The bar under your number refills for the next dash. Tap Attack in the ring to queue a counter, or hold to cast repeatedly. Face a rival to angle a cast toward them. The **Temp** already has a usable attack.

### Read the kiosks

Touch a diamond to transform until another pickup or the next map. Each arena offers three mirrored choices from **240** combinations. The icon tells the hero. The small mark underneath tells the pattern; its name also appears during the countdown. The HUD shows your equipped pattern and effect.

| Mark | Pattern | What to expect |
|---|---|---|
| Solid gold diamond | Heavy | One double-strength cast |
| Three rays | Fan | Immediate wide coverage |
| Two dots | Echo | A delayed repeat from the same spot |
| Outward arrows | Back | Front and rear at once |
| Three bars | Stack | Three staggered lanes, slower recovery, at most two hits per rival |
| Inward arrows | Pincer | A second pulse closes in from ahead |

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

Output is a stream of JSON lines after Godot's startup banner. `frame` is absolute; `in_map` starts at GO. `--detail` includes casts, pickups, hits and movement events. `summary` reports scores, counters and whether the series finished within `--seconds` (default 300, max 900). A timed sample isn't a match win. Re-run the same inputs with graphics and an absolute PNG path for a real viewport capture. Omit `--frame` to capture the first KO. Headless mode has no framebuffer.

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