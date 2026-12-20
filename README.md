# Bro-Fu: Night Shift

One vacancy, four superheroes, no paid time off. A single-screen local PvP platform game for Windows x64 and the web, built with Godot 4.8 and typed GDScript. The pixel art, synth sounds, heroes and rooftop arenas are original and generated in the game. Expect exaggerated pixel blood and flying robot parts.

**Five shots each. One clean hit knocks you out.** Aim independently of movement. Run off either edge or fall through the city and come back on the opposite side. Shots wrap too. Two blue caches supply ammo. One roaming special offers superhero suits, a shield or a temporary rule for the whole city.

## Clock in

[Play in your browser](https://ofekw.github.io/bro-fu/) with WebAssembly and WebGL 2 enabled. Click the game to focus it and enable audio.

Extract the Windows ZIP and run `Bro-Fu.exe`. **Enter / pad Start** from an empty lobby puts you straight into a duel with a CPU. For a team match, press **T / D-pad Up** to fill the other seats with CPUs, then **Enter / Start**.

**Playing with friends:** Join with **F** for keyboard and mouse or **A/X** on each gamepad. Use one keyboard and mouse plus up to three pads, or up to four pads. Press Join again in the lobby or pause to **find your card**. Cream tickets are people, blue-gray tickets are CPUs. The four-player rack groups partners together: **AM (P1 + P3)** faces **PM (P2 + P4)**.

**Quick pair:** Press **F**, then **D-pad Up** on your friend's pad, then **Start**. Up joins the pad and puts you together against two CPUs. Start alone on a spare pad doesn't take a seat in a match you've set up. To watch a CPU duel, press **C** twice and **Enter**.

**T / D-pad Up** also changes partners without making anyone rejoin. With two people, **Team Up** puts you together against CPUs and **Face Off** gives each of you a CPU partner. With three or four people and a full rack, **Mix Teams** cycles through pairings. Check your new player number and color. Teams lock when the match starts.

Move the gold selector with **A/D** or **D-pad Left/Right**. **C / pad RB** adds or removes a CPU there. **G / pad B** leaves your own slot. You can also click the cards, mode names and buttons. Clicking an empty card joins with keyboard and mouse if it's not already in use.

**Tab / pad Y** changes mode. The game remembers your choice. **Enter / Start** begins, skips a settled map result, or rematches with the same seats on fresh maps. Extra starts during the countdown are ignored. **Esc / Back** pauses even during the countdown; **Enter / Start** resumes. **F11** toggles fullscreen; **M** toggles sound.

| Controls | Move | Jump | Drop through | Aim | Shoot | Dash |
|---|---|---|---|---|---|---|
| Keyboard + mouse | A / D | W | S | Mouse | Left click | Space (also G or Shift) |
| Gamepad | Left stick / D-pad | A | Down | Right stick | RT / R2 or X | B |

These are the defaults. Rebind them in **Settings → Controls** (see House rules). Pad buttons use Xbox positions: south jumps, east dashes and west is an alternate shot. Push the left stick mostly down to drop through a roof; ease it back toward center before dropping again. A diagonal run stays on the roof. D-pad Left or Right overrides the stick until released.

Only players with a fighter can pause, unless every fighter is a CPU; a spare controller's Start is ignored. The player who pauses runs the break, and only they resume or return to the lobby. If they yield or their pad drops, or the break came from a lost pad, any player can. In pause, **O / pad LB** opens your own controls to rebind mid-series. A player who joins in pause can do the same; a device without a seat is asked to take one first. Only the device that opened it can steer that editor, and it closes unsaved if that pad drops. House rules stay locked until the lobby. The guide on the pause and lobby screens shows the layout of whoever pressed something last, or the selected card's until someone seated has. Wait for the **Yield** and **Lobby** prompts. Press **G / pad B** to hand your fighter to the CPU or **Esc / Back** to return to the lobby. The first 0.38 seconds ignore those presses, so a dodge can't accidentally give away a seat. An unused device can select a CPU and join it. A dropped pad pauses the match with CPU cover; a returning player gets their old seat first if still CPU-controlled. If the controller reconnects as a new device, select the seat manually. Switching pilots clears queued inputs but keeps the same fighter, team and score.

## House rules

Open **Settings** with **O / pad LB** in the lobby; in pause the same keys open only your controls. Switch tabs with **Tab / RB** or **Q / LB**. Use arrows, WASD or D-pad to select a row and change its value, or click the tabs and value arrows. The ticket shows the current mode's timer and returns. Press **R / X twice** to reset the draft without changing modes. **Esc / B** discards edits; **Enter / A** saves them locally.

The Windows preset is `%APPDATA%\BroFuNightShift\house-rules.cfg`. If the game can't read it, you can still change modes and play with defaults. Only saving in Settings replaces the rejected file. If saving fails, your draft stays open for retry or cancel. Controls are kept apart in `controls.cfg` beside it, and saving from pause writes only that file. A damaged controls entry is dropped on its own, an action left with nothing bound takes its defaults, and the game says so; an unreadable controls file loads the defaults without touching the house rules.

**Match** sets starting shots (1-9, also your cap), starting suit and shield, Wide or Compact roofs, Glide or Classic dash, wall grip, respawn time and timed map length. Starting gear is the same for everyone and independent of pickup pools. Wide adds an extra rooftop route and 25% more space on each axis.

**Pickups** sets cache amount, both refill clocks, the prize shield, opening order and world duration. **Suits** and **World** let you enable individual offers or the whole pool. Turn both off and disable Prize Shield for a caches-only match.

**Low Gravity** gives extra hang time. **High Gravity** pulls harder; use both jumps. **Flip World** pulls you onto roof undersides and you jump down, but the mouse and right stick still point where you aim. **Rush Hour** speeds up running by 30%. **Slow Mail** halves shot travel speed, not firing recovery. Only one world can run at a time; the special doesn't recharge until the rule expires.

**Roofs** lets you disable individual parts of the city's night service. The map seed picks which enabled routes are running. Ride the center lift and upper express cars or take the fixed stairs. Glass cracks, drops away and comes back. Tap **Jump** on a yellow pad without steering to reach the high flank on Wide, keeping your air jump. Press **Drop** in a purple door to cross to its twin; move clear before reusing. Only fighters transfer, not shots in free flight. **Still City** freezes the skyline, trains and weather without stopping playable platforms.

**Controls** rebinds Move Left, Move Right, Jump, Drop, Shoot and Dash. Each player, P1 to P4, keeps their own layout with three keyboard and mouse slots and two gamepad slots per action, used by whatever device sits in that seat. The editor opens on your own seat. Opening it in the lobby before joining puts you in an empty seat: save to keep it, or cancel to hand it back. It never takes over a CPU; join with **F / pad A** for that. In the lobby, **Left / Right** or a click on the **P1 CONTROLS** picker shows another player. A team shuffle carries each layout with its player and saves at once. Press **Space / pad Y** to enter edit mode, pick a slot with the arrows or D-pad, then press **Enter / A** and the new key, mouse button, pad button or trigger. Each press fills one slot, so give an action a second input by binding its next slot. **Esc / pad Back** (View, Create or minus on other pads) cancels a capture and leaves the slot as it was; every other button except Start and Guide, B included, can be bound. With the mouse, click a slot, then press a key, click the same slot for the left button or use any other mouse button; click anywhere else to back out. An input drives one action at a time, so binding it again moves it. Binding a fixed menu key or button warns you about its menu job, such as G also leaving in menus. A mouse wheel bound to Jump gives only a short hop, because a wheel notch presses and releases at once. Key names follow your keyboard layout. **R / X**, Backspace or right-click clears a slot. **Esc / B** leaves edit mode and **pad Start** saves straight from it. **R / X twice** outside edit mode restores the default controls for the player shown, without touching other players or pages. The sticks always move and aim. Menu commands stay put so a rebind can't lock you out: A/D and D-pad select, F and pad A/X join, G and pad B leave, and Esc, Enter, F11, M, Start, Back and Guide can't be bound.

Watch the outside walks: gold warning lights give you a second to jump, dash or drop before the teeth rise. A single extension can't break your shield and knock you out. Spikes never score a KO for an opponent. The center floor is always safe to drop through for a wrap.

## Make it count

**Aim the colored crosshair.** Your mouse points from your fighter toward the cursor. On a pad, aim with the right stick, then let it center to keep your last direction. There's no auto-aim. Lead a moving rival or point out of the arena for a wrap shot. The center is open when empty. A diamond means you have a shot; its center turns white when ready.

**Click or squeeze once per volley.** Even a multi-pulse attack spends just one shot. Wait for the white center before the next press. Holding fire or pressing while empty won't spend the next charge.

**Chase the punch clock.** The first prize opens in the center after 1.35 seconds. Look for the card popping out and the white arrows. A suit refills your ammo; by default the first suit also has the map's only gold pickup shield. If suits are disabled, the shield can appear on its own. Look for the gold shield next to its owner's number. Shields don't stack. The brief flash protects against simultaneous hits. A new shot can then knock you out, but the rest of the shield-breaking volley can't, even on its return.

**Need ammo?** Each blue cache gives up to two shots every four seconds by default. Crates never change your suit or shield. Full players leave them for others. Move away before claiming the same cache again, even if someone else takes a refill in between. A KO ends your visit. There's no passive reload. Watch for returning shots even when everyone is empty.

**Steal a shot with a perfect dash.** Dash through an incoming hit just before contact. Gold diamonds and a rising chime mark a perfect block. Your dash bar under your number refills sooner. Below capacity, earn one shot per incoming volley, even if you catch all three pulses of a Fan. A regular white-ring block still stops the pulse, even for someone behind you. Glide coasts briefly after the guard ends. Hold forward to run or reverse to brake immediately.

## Winning a shift

- Two seats duel. Three play free-for-all, rotating through the high left roof, high right roof and lower bridge each map. All three starts are equally far from the opening prize. Four automatically split into **AM (P1 + P3, square badges)** and **PM (P2 + P4, round badges)** with no friendly fire. Your tie, split ribbons, battery pack or wing stays with P1, P2, P3 or P4 respectively, even when your suit changes.
- **Slayer** adds credited opponent KOs over **exactly seven** maps, even after a clinch. By default the last surviving side ends each map. The intermission shows just that map's KOs; the top scores are the running totals. The highest total wins; tied leaders draw. Trades count, but the grid and spikes award no kills. In 2v2 Slayer, **KO BY P1** on your card means P1 scored, even if their cast landed after they went out.
- **Timed Slayer:** Set Respawn Time to a delay instead of Off. Each map then lasts the chosen 15-60 seconds and KOs count across all seven maps.
- **Last Man Standing** gives the last surviving side one point. **First to four** wins. The countdown names anyone on match point. A wipe gives no point; draws or split three-way scores can extend the usual best of seven.
- **Hot Desk:** Stand between the lit posts without a rival to earn two points a second. The job moves every five seconds, sometimes onto a moving car. The posts leave starting spots clear. Get to NEXT early and you start earning when it lights up. The team gets paid once, not twice, and a contested desk pays nothing.
- **Punch Run:** Race through the green GO gate for one point, then dash to NEXT. You can cross in midair. Anyone waiting inside when a gate opens must leave and re-enter. Simultaneous crossings score once for each side that made it.
- **Payday:** Grab the green envelope and evade your rivals for two points a second. The carrier can jump, dash and use routes but can't shoot. A KO drops the check right there, even in midair. The closest pilot takes it; an exact tie leaves it loose.
- Each round opens a new mirrored map. A district can appear twice in a row, never three times. Look for the coffee cup on Uptown's stair climb, the split sunset between The Cut's high outer roofs, or the freight crane over Switchyard's zigzag. The six-digit seed at bottom right identifies the layout for that player count.
- In elimination play only, a warning at 19 seconds precedes the closing grid at 22. At 33 seconds, **Blackout** damage goes through guards until the round resolves.

**The three objective modes** last three timed maps (30 seconds each by default). Most points in total wins, tied leaders draw. Hits resolve before points, even at the bell. KOs interrupt the other side but never score. Hot Desk and Payday bank a point per half second of work; unfinished fractions stay with the side until the map ends.

**Returns:** Respawn Time sets the delay in all timed modes. Slayer's Off setting shows as **2 Sec Auto** in objective modes. Last Man Standing never has returns. You come back with starting gear, away from other players and the active goal. A white arc protects the first 0.7 seconds, ending as soon as you shoot. Shots pass through you unless you dash to block them. You can't score an objective or contest the desk under that arc. On return, your discs and any orbs still linked to you dissolve. Shots already flying free can still score KOs, but won't give your next life a bonus.

The final timecard shows series totals. The portraits belong to the series winner, including both partners in 2v2 even if they went out on the last map. A draw has no winning portrait.

When the two white lights meet, the strip turns gold and your shot diamond lights up for the last tenth of a second before **GO**. Tap Jump, Drop, Shoot or Dash while it's gold to queue the move for the first playable moment. For Drop, press Down again rather than holding it from the last map.

Tap Jump for a short hop, hold to climb higher or jump again in the air. To climb a striped post, hold toward it as you fall or press toward it again at its foot. You climb, hang, then slide down. Let go to drop, jump to kick away or dash out. Jump from the roof beside a post for a normal jump. Hold toward it and press **Jump + Dash** for a diagonal escape, even from the floor.

Away from a rail, pressing Jump during a dash queues a hop or an available air jump for the exit. With a shot ready, tap Shoot in the ring to counter on the way out. A queued shot keeps the angle you picked, even through a wrap.

### Read the prize

With suits enabled, each map cycles through three forms from **240** combinations, one prize at a time. Your form lasts until you take another suit, respawn or start a new map. The icon tells the hero. The small mark underneath tells the pattern. The HUD shows your equipped pattern and effect. Each hero keeps a distinct cast sound across all variants, like Skip Ad's three blips or Cashback's double chime.

| Mark | Pattern | What to expect |
|---|---|---|
| Solid gold diamond | Heavy | One extra-wide pulse |
| Three rays | Fan | Immediate wide coverage |
| Two dots | Echo | A delayed repeat from the same spot, except Orb Boss moves with you |
| Outward arrows joined by a line | Back | Front and rear at once |
| Three bars | Stack | Three staggered lanes, slower recovery |
| Inward arrows around a white dot | Pincer | A second pulse closes in from ahead |

**Spin Doc** throws a disc that returns to you; catching the current main disc trims dash and cast recovery but doesn't reload. **Hype Man** sends an expanding wave. **Tax Comet** arcs into a burst. **Skip Ad** blinks over safe gaps. **Buzz CEO** weaves along your chosen line. **Cashback** bounces off roofs. **Orb Boss** circles with you, then flies in the direction you aimed. **Late Fee** marks a future pulse; get out before the ring fills.

**The last word on your card changes every shot, even a miss.** Push kicks you back from your aim, Pull nudges you toward it, and Lift gives you a small hop. You get one short move per volley. Dashing or having your shield broken interrupts it. Frost slows the shot so it lingers; Haste speeds it up. The base cooldown stays the same, but Spin Doc's disc can return later or sooner.

Break a shield and Push, Pull or Lift also moves your rival. Frost briefly slows them. Haste gives you a burst of running speed on a hit.

## Reproducible playtests

From the repository root in PowerShell, point `$godot` at the Godot 4.8 console executable. These runs load `game\main.tscn`, send ordinary viewport input events and advance the same 60 Hz game tick as the release. The driver does not supply replacement combat, scores or CPU logic. No editor or asset import is needed. Each headless process can run independently without desktop focus. Give concurrent processes separate `--log-file` paths if saving engine logs.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=rush,kite,guard,rush --mixed
& $godot --headless --path . --script .\tests\drive.gd -- --seed=424242 --mode=last --seats=rush,guard,cpu,cpu --mixed --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=2 --mode=last --seats=surge,surge,surge --seconds=38
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=desk --seats=cpu,cpu,cpu,cpu --rules=seconds:15 --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=129 --mode=run --seats=cpu,cpu,cpu
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=pay --seats=cpu,cpu
```

Use two to four comma-separated seats. `cpu` uses the shipping CPU, including objective play. `rush`, `guard`, `kite`, `wall` and `sample` use simulated controls to chase the prize, counter, retreat, chain rail kicks into dashes or wait for a transformation before firing. `idle` stands still; `surge` times dodges against the closing grid. The default simulates separate pads. `--mixed` uses keyboard and mouse for P1 unless that seat is a CPU.

Runs ignore local settings. Override `game\rules.gd` options with `--rules=ammo:1,wide:false,first:1` (Compact, one shot, suits first). Suit-first seeds 0 through 239 cover the entire deck in order. `--rules=first:2,worlds:4,respawn:2,seconds:15` starts with Flip World and enables two-second returns in Slayer. The `forms` and `worlds` bit masks follow menu order; zero disables the pool.

For precise inputs, `tape` changes its held buttons at each `--moves=frame:seat:buttons` entry. Frames and seats start at 1. `L R J F D S` mean left, right, jump, fire, dash and drop; an empty button field releases everything. `--aim=frame:seat:x:y` sets an absolute 1280 by 720 mouse position for mixed P1, or right-stick components from -1 to 1 for a pad. Positive Y points down. Example: shoot diagonally across the arena with P1 and straight up with P2 on the first playable tick.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=tape,tape,idle,idle --mixed --aim=69:1:942:266,69:2:0:-1 --moves=69:1:F,69:2:F,70:1:,70:2: --seconds=3 --detail
```

Output is a stream of JSON lines after Godot's startup banner. `frame` is absolute; `in_map` starts at GO. `--detail` includes aim on casts, shot and shield state on casts, pickups and perfect dashes, and movement events. A `hit` breaks a shield, `ko` eliminates, and a `perfect` is also counted in `absorb`. `GRID` has no attacker. The objective modes are `desk`, `run` and `pay`: `point` includes running totals, `move` gives the new stop, and `carry` / `drop` track possession. `summary` reports scores, counters and whether the series finished within `--seconds` (default 300, max 900). A timed sample isn't a match win. Re-run the same inputs with graphics and an absolute PNG path for a real viewport capture. Omit `--frame` to capture the first KO. Headless mode has no framebuffer.

```powershell
& $godot --audio-driver Dummy --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=cpu,cpu,cpu,cpu --frame=230 "--capture=$PWD\action.png"
```

To exercise an extracted Windows build, keep the matching revision's test scripts outside the package and load the embedded game as the main pack:

```powershell
$exe = (Resolve-Path '.\dist\Bro-Fu.exe').Path
$driver = (Resolve-Path '.\tests\drive.gd').Path
& $godot --headless --main-pack $exe --script $driver -- --seed=119 --mode=pay --seats=cpu,cpu --detail
```

## Build and check

### GitHub Pages

Set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**. Check the site's visibility before publishing: Pages can be public even when the repository is private. Every push to `main` runs **Publish web game**. To republish, run that workflow manually on `main`.

The `Web` preset runs without threads because Pages doesn't supply cross-origin isolation headers. To preview locally with the matching Godot export templates installed:

```powershell
New-Item -ItemType Directory -Force .\dist\web | Out-Null
& $godot --headless --path . --import
& $godot --headless --path . --export-release Web .\dist\web\index.html
py -m http.server 8000 --bind 127.0.0.1 --directory .\dist\web
```

Open http://127.0.0.1:8000/ rather than opening `index.html` directly.

### Windows

Use the matching Godot 4.8 Windows x86_64 release template. The preset embeds game resources in the executable and excludes the test directory. Keep the [Godot license notice](https://godotengine.org/license/) with redistributed builds.

```powershell
New-Item -ItemType Directory -Force .\dist | Out-Null
& $godot --headless --path . --import
& $godot --headless --path . --export-release 'Windows Desktop' .\dist\Bro-Fu.exe
foreach ($suite in 'bindings','controls','movement','arenas','powers','counterplay','series','game') {
    & $godot --headless --path . --script ".\tests\$suite.gd"
    if ($LASTEXITCODE) { throw "$suite failed" }
}
```