# Bro-Fu

**Four bros, one canyon, one glowing sword each.** Bro-Fu is a fighting game for up to four players on one screen, for Windows x64 and the web, built with Godot 4.8 and typed GDScript. The art, synth sounds, bros and canyons are original and generated in the game. Expect exaggerated blood and bros in two halves.

**First you lose your sword, then your head.** Slash whoever is right in front of you, or throw your sword across the canyon and run after it. One cut knocks it out of your hand, and the next one is the end. Run off either side or drop out of the bottom and you come back on the opposite side. Your sword does too, and wherever it hits the rock it leaves a hole. Power-ups make it a giant, a double or one that comes back by itself, and you can have three at once. About once a round the canyon turns round, tips over or falls onto its back, with everyone in it.

## Jump in

[Play in your browser](https://ofekw.github.io/bro-fu/) with WebAssembly and WebGL 2 enabled. Click the game to focus it and enable audio. For the Windows build, extract the ZIP and run `Bro-Fu.exe`.

**Solo:** Click **SOLO** or press **Space / pad X** on the title to fight the CPU right away, with your saved game and rules. The shortcut is gone while somebody else has a seat.

**The new look:** fights now happen in low-poly 3D, in front of a living canyon by day or by night. Clouds and hot-air balloons drift on the wind, a river winds down the valley and a train crosses the viaduct. After dark the stars twinkle, and now and then one falls. The weather changes while you fight: dust storms and sun showers by day, and an aurora, a thunderstorm or a rain of falling stars by night. You can stand on any bright rock top, and blue rock never breaks. If the 3D rock runs badly on your computer, [add `?rock=flat` to the address](https://ofekw.github.io/bro-fu/?rock=flat) or start the Windows build with `-- --rock=flat`. Knockouts come apart in 3D too, and `?blood=flat` (`-- --blood=flat`) brings the old blood back. For the old look, [add `?view=2d` to the address](https://ofekw.github.io/bro-fu/?view=2d) or start the Windows build with `-- --view=2d`. It goes away once everything is in 3D, and this page only describes the new one. [ARCHITECTURE.md](ARCHITECTURE.md) explains how the game and its views fit together.

**Rather have guns?** Bro-Fu used to be a shooter, and [that game is still here](https://ofekw.github.io/bro-fu/?guns=1). Add `?guns=1` to the address, or start the Windows build with `-- --guns=1`. [The gun game](#the-gun-game) tells you all about it. Your volumes and the rules both have count in both. Your keys do as well, until you save others for the swords.

## How to fight

| Controls | Move | Jump | Drop through | Aim | Slash | Throw | Dash |
|---|---|---|---|---|---|---|---|
| Keyboard + mouse | A / D | W | S | Mouse | Left click | Right click or E | Space (also G or Shift) |
| Gamepad | Left stick / D-pad | A | Down + A | The way you steer, or right stick | B, LB / L1 or RB / R1 | Y, LT / L2 or RT / R2 | X |

These are the defaults. Every player can change their own in **Settings → Controls**. Pad buttons use Xbox positions: south jumps, east slashes, north throws and west dashes. D-pad Left or Right overrides the stick until released. While everyone uses a gamepad the menus don't show any keys. Press one and they're back.

**Your sword is your armor.** A cut knocks it out of your hand, and without it the next cut is the end. Only you can take yours back, by touching it. While it's far away, the small arrow in front of you points to it. Until you have it again you fight with your hands: a punch or a jump on somebody's head knocks them down and costs them their sword, but never their head. One you've only just caught holds once, so nobody loses theirs twice in a row. Your ears and your pad tell you which it was: a lost sword clanks and whirls away, a fist only smacks, and boots honk.

**Slash** cuts whoever is right in front of you and takes a bite out of the rock. Two swords that meet clash, and nobody gets hurt. A slash at the right moment sends a flying sword back where it came from.

**Throw** takes your arm back and lets the sword fly when you let go, until it sticks in something. Then you have to go and get it.

**Dash** gets you through any blade. Hold a direction and you go that way: up, down and diagonally too, in the air or off the ground, through ledges but not through rock. On the keyboard, your Jump key is also up: press it together with Dash.

**Jump and climb:** Tap **Jump** for a short hop, hold to climb higher or jump again in the air. To climb a wall, hold toward it as you fall or press toward it again at its foot. You climb, hang, then slide down. Let go to drop, jump to kick away or dash out. Jump from the ground beside a wall for a normal jump. Hold toward it and press **Jump + Dash** for a diagonal escape, even from the floor.

**Sudden death:** At 19 seconds, 15 in a duel or 7 after the first one is out, the music stops and a clock starts to tick, and three seconds later its bell strikes for **sudden death**: every lost sword flies home, the walls close in to a ring that throws you back in, and from then on one cut is the end. The long silence is for the first time in a match and for whenever somebody could win it; otherwise the clock taps along to the music, and the band only ducks for the last tick and the bell. The score shouts it, and a small skull beside everyone's number stays to say so. The ring holds for 12 seconds before it closes for good. Add `?onecut=1` to the address to play with every cut being the end from the start.

**Read the stone over a head.** Its color, shape and number belong to one fighter for the whole match. A fist beside it means that their sword is gone. A big skull shows where somebody went down: the number on it says who, and the stone that points at it says who did it. If you're out, **Slash** or **Throw** makes the sword that your partner has lost flash and whisper, twice at the most.

Computer players are TRY-HARD unless you make them CHILLER, for a first go, or CRACKED, for whoever wants to suffer: three faces in the lobby do that.

## Three games

All three are on **Pick a Game**:

- **Last Man Standing** is the usual one: the last side standing wins the round, and four rounds win.
- **Deathmatch** brings you back two seconds after a knockout, or one if it's a duel. There's no sudden death. The most knockouts in seven maps of 30 seconds win.
- **Golden Sword:** one golden sword is stuck in the rock, and anybody can take it. You leave your own standing in its place, fight with the golden one and score two points a second for as long as it's in your hand. Throw it, lose it to a cut or get knocked down, and it's nobody's again: run for your own, or grab the gold once more. If it's left alone for nine seconds, it moves somewhere else. It rings like all the other swords at once: up when somebody takes it, down when it's free again. It's also the cork on the music: while nobody has it, the band sounds as if they were stuck in the rock below, and whoever pulls it out lets them out. The most points in three maps of 30 seconds win.

## Power-ups

The white sword on a dark disc is a prize. Touch it, and from then on yours is like that, until the match is over. You carry up to three, and a fourth pushes out your oldest. All of them work together, so a giant one that comes back and blows up is exactly that: it goes off where it turns round. To read what they do and which button they work with, pause and choose a fighter.

- **DOUBLE** has a beam at both ends. It hits in front of you and behind you, and spins when you throw it.
- **TWIN** gives you a second sword. Throw one and you still have the other.
- **GIANT** gets much further, but swings slowly.
- **SPLIT** turns one throw into three: the two short beams fly off beside your sword. They cut somebody, and then they're gone.
- **RETURN** comes back to your hand by itself, at once if it has hit somebody. Press **Throw** again to turn it round early.
- **BOUNCE** bounces three times, off rock and off people. It turns towards somebody it can see, or back to you.
- **PIERCE** reaches a little further, and nothing stops it but blue rock: not walls, not people, not another sword.
- **BLAST** blows up a moment after it sticks. The ring shows how far that reaches. Press **Throw** again to set it off in mid-air, or get to it in time and it goes out. Your own only throws you through the air.

Careful whom you disarm: a sword with BOUNCE or BLAST does its thing when it's knocked away, too. One with BOUNCE can get you as soon as it has bounced, and one with BLAST gives you just enough time to run.

From the second round on, everybody without a power-up gets one for free during the countdown. You race for all the others: the first comes up right after GO, where whoever has the fewest gets to it a little sooner, and the second comes later. Nothing comes up any more once somebody is out.

## The canyon moves

**It turns.** About once a round the canyon turns with everyone in it, and it stays like that until the round is over. **SWING** brings its far side round to face you. **ROLL** tips it over, so floors become walls and tunnels become shafts. You get a second's warning, then everyone hangs still while the rock makes a quarter turn. The middle of the map stays put, so stand there to keep your footing. If you'd end up inside rock, you're moved or a hole opens around you. Everybody at the controls sees an arrow beside their fighter that goes the way the canyon is about to, and a ring in their own color where they'll come down. The big word hangs at the bottom edge, out of the fight, and makes way if somebody comes down there. The word does what the rock is about to do: SWING turns like a door, ROLL tips over and TILT falls onto its back, away from you. The letters light up in that direction, and SWING and ROLL have a sign at the end the rock will go to.

**It falls onto its back.** In about one round out of four that happens in the middle of the fight, and you look down on it. When it hits the ground, everybody is thrown into the air, does a stunt of their own and comes down in full view, out of each other's reach. There it lies until the round is over. Some rounds start with it lying there. What was rock is now high ground, what was air is now low ground, and every hole is a hollow. Run in all directions with the left stick or **WASD**, up the slopes too, and hop over a sword with **A** or **Space**. One thrown from high ground flies faster, and one from below sticks in the cliff. The river is only for show. [Here it falls in every round](https://ofekw.github.io/bro-fu/?fall=1): that's `?fall=1` at the end of the address. With `?tilt=1` it [lies there from the start](https://ofekw.github.io/bro-fu/?tilt=1), and with `?tilt=0` it never falls. Its hills have three looks until one of them is picked: `?hills=today`, `?hills=soft` and `?hills=wave`. Put an `&` between two of these, as in `?fall=1&hills=soft`.

**It breaks.** Every slash and every throw leaves a hole. Cut a piece clean off and a line in your color pulses all round it. It shakes for about half a second, then it comes down on the stripes that show where it will land. Whoever is underneath gets squashed and loses their sword. Stand on it and you ride it down. Floating islands and most cave roofs have nothing under them to begin with, so the first hit cracks them and the second brings them down. The violet band is tougher, and blue rock never breaks.

**It's never the same.** Each round grows a new canyon from a six-digit seed, in one of six shapes: **The Mesa**, **The Cut**, **The Arch**, **Pillars**, **Sky Isles** or **The Cavern**. The same shape never comes up twice in a row, and about three maps in ten are at night, lit by the neon that runs through their rock. Swords light up whatever is near them.

## Getting everybody in

**Setup:** Click **PLAY** or press **Enter / pad Start**. The big glowing button takes you through **Pick a Game → Fighters → Twists** and into the match. **Esc / pad Back** steps back without losing your choices.

**Pick a game:** **A/D** or **D-pad Left/Right** shows each game and its goal. **Tab / pad Y** goes through them here and on Fighters, where a button under the title names the one you picked.

**Fighters:** Everyone who's in stands on the ledge, people on the left and computer players beside them. The next place carries a glowing sign with its number: **JOIN**, or **TAKE OVER** when a computer player stands there. Keyboard and mouse join with **F**. One keyboard and mouse plus up to three pads can play, or up to four pads. Press **F** or **pad A** again in the lobby or in pause and your fighter shows you where you are. With nobody in, **NEXT** gives you a place on the device you pressed it with, and a CPU to fight.

**Gamepads:** Every connected gamepad has a fighter. A computer player keeps the place until somebody touches that gamepad. Any button, trigger or stick will do, and the first touch does nothing else. The row at the bottom shows every gamepad the game can see, in its player's color. If yours is missing, press a button on it: browsers hide a gamepad until then.

**Choose another place** with **A/D**, **D-pad Left/Right** or a click. **+ CPU** (**C / pad RB**) puts a computer player there, and the minus beside its tag sends it away again. Press **C** twice with nobody in to watch two of them duel. The three faces at the bottom left set how good all of them are: **CHILLER**, **TRY-HARD** or **CRACKED** (**V / pad RT**, or click a face). The game remembers it. **G / pad B** gives up your own place, and **F**, or **A/X/Start** on a pad, gets you back in.

**Pick your bro:** there's **Major Broblem**, **The Chosen Bro**, **Officer Brotocol** and **The Bro-800**, and they're all equally fast and equally easy to hit. Once you're in, **left and right** turn you into somebody else. That's **A/D** or the arrow keys, the D-pad or a flick of the left stick, or a click on the arrows beside the name or on the bro himself. Anybody can be anybody, even the same one as somebody else. Computer players make way and take who's left, and the game remembers your choice. Where the next one joins is up to the arrows on the glowing sign, or to left and right on a gamepad that isn't in yet.

**Teams:** Four fighters play two against two, and partners stand side by side: **MOON (P1 + P3)** faces **SUN (P2 + P4)**. The button at the bottom right makes them (**T / D-pad Up**): **2V2** fills the empty places with computer players and puts two people on the same side. Once everyone stands there it's a switch between **2V2** and **FREE-FOR-ALL**, everyone for themselves. The teams come back mixed, so press it twice for another partner. On a gamepad that isn't in yet, **D-pad Up** joins and teams up at once. Who fights whom is fixed once the match starts.

**FIGHT!** (**Enter / Start**) begins the match. The same button skips a finished map's result, or starts a rematch with the same fighters on fresh maps. Extra presses during the countdown do nothing. **Esc / Back** pauses, even during the countdown, and **Enter / Start** resumes. **F11** toggles fullscreen; **M** mutes everything, and [Sound](#settings) sets how loud the music and the effects are.

**How to play:** **H / D-pad Down** opens the guide from any setup screen, and **H / pad Y** while paused. A fighter acts out one move at a time, with the buttons for it right below. Press any button and your own fighter does what it does. **Enter / pad Start** shows the next move, and a click on a sign shows that one. The guide shows the buttons of whoever pressed one last. **Esc**, or **pad B** held down, closes it without giving up your seat or resuming play.

Only players with a fighter can pause, unless every fighter is a CPU. The player who pauses is in charge: their stone stands beside **PAUSED**, and only they can resume or press **END MATCH** to return to Fighters. If they leave or their pad drops, or a lost pad caused the pause, any player can. In pause, the gear (**O / pad LB**) opens your own controls. On a gamepad without a fighter the same button gets one first; the keyboard is asked to take one. Only the device that opened it can steer that editor, and it closes unsaved if that pad drops. Everything else stays locked until you're back in the menus.

**To join a match,** press any button on a gamepad without a fighter, or **F**. You take over a CPU fighter with its team and score, and the match goes on. If people play all of them, you're in the next match. If a match was started with the keyboard or the mouse and nobody plays that fighter for five seconds, it goes to a gamepad that's waiting.

**To leave a match,** pause it. The door under your stone (**G / pad B**) hands your fighter to the CPU, and **END MATCH** (**Esc / Back**) takes everyone back to Fighters. Both appear 0.38 seconds into the pause, so a button you still press from the fight can't give away a seat. Every CPU fighter has a **TAKE OVER** button here. Someone new presses **F** or any pad button and gets the one that glows. **A/D** or **D-pad Left/Right** moves the glow for them, and a click on any of the buttons takes that one. A dropped pad pauses the match with CPU cover; a returning player gets their old fighter first if it's still CPU-controlled. Switching players clears queued inputs.

**To read somebody's power-ups,** pause and choose a fighter with **A/D** or **D-pad Left/Right**, or click their stone. What they have and how it works stands below the row, and the goal of the game in the top left corner.

## Settings

Open **Settings** with **O / pad LB** from the title or any setup screen. If you haven't joined, Settings borrows an empty seat while it's open. You only keep it by saving new buttons, because they belong to the seat. Switch tabs with **Tab / RB** or **Q / LB**. Use arrows, WASD or D-pad to select a row and change its value, or click the tabs, the arrows and the cells of a number. The fighter on the right acts out the rule you're on. Press **R / X twice** to reset the draft without changing modes. **Esc / B** discards edits; **Enter / A** saves them locally.

The Windows preset is `%APPDATA%\BroFuNightShift\house-rules.cfg`. If the game can't read it, you can still change modes and play with defaults. Only saving in Settings replaces the rejected file. If saving fails, your draft stays open for retry or cancel. Controls are kept apart beside it, in `sword-controls.cfg`, and those for the gun game in `controls.cfg`. While a match is paused only **Sound** and **Controls** open, so nothing you save there can change the rules of the match. A damaged controls entry is dropped on its own, an action left with nothing bound takes its defaults, and the game says so; an unreadable controls file loads the defaults without touching the house rules.

**Match**, **Moves**, **Pickups**, **Suits** and **Twists** are mostly about [the gun game](#house-rules). With swords, **Match** has the respawn time and how long a timed map takes, and **Moves** the feel of a dash.

**Terrain** starts with **Map Size**. **Wide** (default) is 1,136 x 640 world pixels, with room for four. **Compact** is 768 x 432 and draws fighters half as big again. Both keep the whole map on screen. **Dynamic Camera**, on by default, slides the picture sideways after the fight, even past the edge where the map wraps round. While the canyon lies on its back, it goes up and down as well if one or two people are at the controls. If you're the only one there, it never loses you. It also jolts the picture when dynamite goes off, a lot of rock lands or a bro-ulder runs into something. Turn it off and the picture never moves. **Time of Day** keeps most maps in daylight, or pins them all to day or night.

The page also turns each kind of toy on or off: lifts, glass bridges, launch pads, doors, spikes, dynamite and bro-ulders. They're all on by default, but no map gets more than one kind, so there's less to keep track of. The map seed picks from the kinds left on that fit, and about one map in six has none. Leave just one kind on, and it's on every map with room for it. Turning one off never moves the rock. Glass sheds shards from both ends. The full white edge holds until the gold strip runs out, then the pane drops away and later returns. The down arrow on a purple door means **Drop**, even upside down. It sends you to the other door; move clear before reusing. Only fighters go through, not flying swords or shots. Spikes, dynamite and bro-ulders only come up in the gun game. **Falling Rock**, on by default, brings down any rock that's [shot loose](#make-it-count), floating islands and cave roofs included. Turn it off and it all stays up. **Dynamite** puts a few red bundles in the rock that [blow up when they're shot](#make-it-count). **Bro-ulders** leaves a giant stone head on a ledge that [rolls when it's shot](#make-it-count). Compact maps hardly ever have room for one. **Still Scenery** freezes the background and stops the jolts, but not the lift.

**Sound** sets how loud **Music** and **Effects** are, each from off to 10. You hear the change as you make it. **Rumble** sets how hard controllers shake, and yours shakes as you change it. A controller shakes only for its own player: hardest when you go down, less when you lose your sword or knock someone out, and lightly for each slash or shot. In a browser, rumble needs Chrome, Edge or Safari. Firefox has none.

**Launch pads:** Tap **Jump** on the yellow chevrons and keep your hands off the stick. The pad throws you the way they lean, onto level ground across the map, in any gravity. Steer whenever you like to take over, and you still have your air jump.

**Controls** rebinds Move Left, Move Right, Jump, Drop, Slash, Dash and Throw. In the gun game that's Shoot instead of Slash, and Bro-Fu instead of Throw while that move is on. Each player, P1 to P4, keeps their own layout with three slots per action for keyboard and mouse and three for a gamepad, used by whatever device sits in that seat. The editor opens on your own seat. Opening it before you join borrows an empty seat, which stays yours if you save new buttons. It never takes over a CPU; join with **F / pad A** for that. In the lobby, **Left / Right** or a click on the arrows beside the player's number shows another player. A team shuffle carries each layout with its player and saves at once. Press **Space / pad Y** to enter edit mode, pick a slot with the arrows or D-pad, then press **Enter / A** and the new key, mouse button, pad button or trigger. Each press fills one slot, so give an action a second input by binding its next slot. **Esc / pad Back** (View, Create or minus on other pads) cancels a capture and leaves the slot as it was; every other button except Start and Guide, B included, can be bound. With the mouse, click a slot, then press a key, click the same slot for the left button or use any other mouse button; click anywhere else to back out. An input drives one action at a time, so binding it again moves it. Binding a fixed menu key or button warns you about its menu job, such as G also leaving in menus. A mouse wheel bound to Jump gives only a short hop, because a wheel notch presses and releases at once. Key names follow your keyboard layout on Windows. In the browser they show the physical positions on a US QWERTY keyboard. **R / X**, Backspace or right-click clears a slot. **Esc / B** leaves edit mode and **pad Start** saves straight from it. **R / X twice** outside edit mode restores the default controls for the player shown, without touching other players or pages. The sticks always move and aim. Menu commands stay put so a rebind can't lock you out: A/D and D-pad select, F and pad A/X join, G and pad B leave, and Esc, Enter, F11, M, Start, Back and Guide can't be bound.

## The gun game

[Play it in your browser](https://ofekw.github.io/bro-fu/?guns=1), or start the Windows build with `-- --guns=1`. Getting in, pausing and most settings work as above. This part is about everything that doesn't.

Four superheroes, one piñata, no manners. **Five shots each. One clean hit knocks you out.** Every map hands everyone the same random superhero gun. Aim independently of movement. Run off either edge or drop out of the bottom and come back on the opposite side. Shots wrap too, and they punch holes in the rock. Two blue crates supply ammo. Out of shots? Throw your gun, punch someone or land on their head. Knocked out in a team match? Hop back to your teammate as a head, and you're in the fight again. One piñata at a time hangs over the map. Burst it and catch what comes out: it swaps your gun, changes the rules for the whole arena, or turns the canyon round or tips it over for a few seconds. About once a round the canyon does that by itself, and then it stays that way.

| Controls | Move | Jump | Drop through | Aim | Shoot | Dash | [Bro-Fu](#house-rules) |
|---|---|---|---|---|---|---|---|
| Keyboard + mouse | A / D | W | S | Mouse | Left click | Space (also G or Shift) | Right click or E |
| Gamepad | Left stick / D-pad | A | Down | Right stick | RT / R2 or X | B | LB / L1 or LT / L2 |

Pad buttons use Xbox positions: south jumps, east dashes and west is an alternate shot. Push the left stick mostly down to drop through a ledge; ease it back toward center before dropping again. A diagonal run stays on the ledge.

**Twists:** These are the changes to the world that can come out of the piñata. Browse with **A/D** or **D-pad Left/Right**, and switch one on or off with **Space / pad A** or the button beside **FIGHT!**. A green tick means it can turn up, not that the match starts with it. Your game and your twists are saved by themselves.

**To read a suit,** pause and choose a fighter with **A/D** or **D-pad Left/Right**, or click their stone. Their suit and what it does stand below the row, and the goal of the game in the top left corner.

### House rules

**Match** sets starting ammo (1-9 shots, also the most your gun can hold), starting suit, Warm Up, starting shield, respawn time and timed map length. Starting gear is the same for everyone and independent of pickup pools. By default that's a new random suit each map and no shield, and in the countdown one gun goes off to show what everyone's does. **Warm Up**, on by default, opens every match with guns that fire one big shot per press: until a side is halfway to winning in Last Man Standing, and for the first half of the maps in every other mode. After that, anything can turn up. Two more rules are on the same page:

- **Photo Finish**, on by default: In Hot Rock, Gate Run and Gold Rush, two maps win the match. The last five seconds of a map count double, and a level map goes on until somebody scores, for 15 seconds at most.
- **Back a Winner**, on by default: For three fighters, or four on their own, in a mode without respawns. Once you're out, push left, up or right to back the one you think will win. If they do, you start the next map with one more shot.

**Moves** sets the feel of a dash (Glide slides on a little after it, Classic stops dead), whether it goes any way or only sideways, and wall grip. It also switches the extra moves on and off:

- **Fists**, on by default: With no shots left, tap **Shoot** to throw your empty gun, or hold it for a punch.
- **Boots**, on by default: Press **Drop** in the air to land boots first on someone's head.
- **Hop Home**, on by default: In team matches without respawns, a knockout isn't the end. [Make It Count](#make-it-count) explains how to get back in.
- **The Bro-Fu**, on by default and for two against two: Hold **Bro-Fu** to put an arm up. A thin line runs to your teammate, and the button that answers it shows over their head. You can still run and jump, but not shoot or dash. Once they put theirs up too, it hums for half a second. For the last 0.3 seconds of that you both stand still, so the others can see where it's going to burn. If neither of you lets go, the canyon goes dark around you and each of you throws a giant arm of light. The two fists bump in the middle, and every rival and all the rock in between are gone. A dash beats it. It works even if one of you is out: the arm comes out of the floor where you fell. Each pair gets one a round, or one every 20 seconds in a mode with respawns.
- **Return to Sender**, on by default: Dash straight at a shot and you catch it. You hold it in both hands for a beat, still in the color of whoever fired it, and nothing else can hit you until it goes. Then it flies back at whoever fired it, slowly enough that they can catch it too. Every return is faster than the last, and the ball knocks any other shot out of its way. A ring closes in on whoever it's after, and the sign for a dash on it points at the ball. Once that sign beats, dash towards the ball and you go straight at it, even up or down. Point somewhere else and you just get clear.
- **Night of the Living Bros**, on by default: On night maps without respawns, a knockout isn't the end either. [Make It Count](#make-it-count) explains how to climb back out. There it takes the place of Hop Home.
- **Pick the Poison**, on by default: Whoever is out first chooses the gun everybody starts the next map with. [Make It Count](#make-it-count) explains how.
- **Throw the Gold**, on by default: In Gold Rush, whoever has the gold can throw it, and two players are enough. [Make It Count](#make-it-count) explains how.

**Pickups** sets how many shots a crate gives, both refill times, the prize shield, what the first prize is and how long a twist lasts. **Heads Up**, on by default, warns everyone one second before a world prize hits, and again before it wears off. **Piñata**, on by default, hangs the prize up high, where it takes three hits to burst. Turn it off, and the prize waits on a gong that you only have to reach. **Suits** and **Twists** let you enable individual offers or the whole pool. Turn both off, and leave Prize Shield off, for a match with nothing but crates.

A piñata with a pink middle changes the world for everyone. Its sign goes to the top of the screen, where the ring round it runs out with the change. **Low Gravity** (a balloon) gives extra hang time. **High Gravity** (a weight) pulls harder; use both jumps. **Flip World** pulls you up onto ceilings and the undersides of ledges, and you jump down, but the mouse and right stick still point where you aim. **Tailwind** speeds up running by 30%. **Heat Haze** halves shot travel speed, not firing recovery. **Swing World** turns the canyon to its other side. **Roll World** tips it over. Every other world prize is one of those two. Only one world can run at a time; the special doesn't recharge until the rule expires.

**Swing World:** Every canyon has two sides, and this prize brings the far one round to face you. You get a second's warning: arrows along the top and bottom of the screen curl round one corner of the canyon and fill up the way it will turn, and the rest of the great block the canyon is cut from rises behind the fight. See-through ledges show the ground that's on its way, and a cradle in your colour shows where you'll come down. They fill up as the second runs out, so jump or dash if you don't like your landing. Then everyone hangs still while it makes a quarter turn and the canyon behind it rushes past. The fight carries on with new ledges, tunnels and crates until the rock swings back. If this side has dynamite or a [bro-ulder](#make-it-count), the far side usually has its own. The middle of the map stays put, so stand there to keep your footing. If you'd end up inside rock, you're moved or a hole opens around you. Holes stay on the side you shot them in.

**Roll World:** This prize tips the canyon onto its side. For a second, arrows up one side of the screen and down the other fill up the way it will go, and the same see-through ledges and cradles show what's coming. Then everyone hangs still while the rock makes a quarter turn. Floors become walls, tunnels become shafts and the bands in the rock stand on end. The mountains and the sky go over with it, and the great viaduct ends up on end behind the fight. The middle of the map is the rock you were just fighting in, holes and all. What comes in at either side is new, with its own crates, and the ends of the old map go off the top and bottom. A hole shot in the middle is still there once the canyon tips back. If you'd end up inside rock, you're moved or a hole opens around you.

**By itself:** About once a round the canyon turns without anybody taking a prize for it. It swings or rolls, with the same second's warning, and stays like that until the round is over. Nobody can take the prize during the warning, but if somebody has already hit it, the canyon holds back for up to two seconds so that they can finish. A gun or a shield that's still up comes along and hangs in the middle of the other side, with the hits it has had. From then on that's where every prize comes up, and none of them changes the world any more. Switch off Swing World or Roll World under Twists, and the canyon doesn't do that one by itself either.

**Spikes:** Gold warning lights give you a second to jump or dash clear before the teeth rise. A single extension can't break your shield and knock you out. Spikes never score a KO for an opponent.

### Make it count

**Read the stone over your head.** Its color, shape and number are yours for the whole match, and every sliver beside it is one shot, not a hit of health. An emblem in front of the slivers means you're holding a different gun from the one everybody started with. With no shots left there's a fist, and beside it your empty gun until you throw it. A gold bar means your hands are full of gold. The light rim round the stone goes out when you dash and comes back with your next one. When somebody else is right behind it, only the small stone is left. In a pile-up it slides to the side, clear of everyone, and its tip points at you.

**Follow the arrow in front of you.** Your next shot goes where it points, and a white heart in it means you're ready to fire. Your mouse points from your fighter toward the cursor, even as the camera moves. On a pad, aim with the right stick, then let it center to keep your last direction. There's no auto-aim. Lead a moving rival or point out of the arena for a wrap shot. With the gold in your arms, the arrow only shows while you take it back for a throw.

**Take cover.** Rock, the thin sandstone slabs and lifts stop shots from either side. Only the striped breakaway glass lets shots through. Fire along a ledge or peek over the edge to shoot down. Cashback rebounds off the landing face; an orbit goes quiet behind cover and resumes on the exposed side.

**Blast the rock.** Every shot leaves a hole where it hits, wide enough to dash through. One shot opens a wall or roof about as thick as you are tall. Clear a line to someone in a cave, cut your own way out or drop the floor from under them. The violet band is tougher and the navy bedrock never breaks. Bursts from Tax Comet and Late Fee leave the biggest craters. Blast what a crate stands on and it falls. The dark back wall of a cave is only scenery, so you can walk, jump and shoot in front of it.

**Drop the rock.** Cut a piece clean off and a line in your colour pulses all round it, with cracks running right through. It rains chips, shakes for about half a second and comes down on whoever is underneath. Arrowheads drop from it, faster and faster, onto a striped strip that shows where it will land and fills up until it does. All of that has the colour of whoever gets the point. When rock lights up above you, get off the stripes, dash through it or blast a hole in it. A ledge or the lift overhead stops it, and a shield takes one hit. Stand on a piece and you ride it down.

**Bring down the roof.** Floating islands and most cave roofs have nothing under them to begin with. One hit leaves dark cracks right through them, and they hang there dropping pebbles. The next hit brings them down, whoever fires it. The biggest arches never crack, and rock that doesn't crack won't fall.

**Light the dynamite.** On some maps, a few bundles of red sticks poke out of walls and ceilings. Shoot one, or the rock right beside it, and it turns your colour and its fuse burns down. The ring shows how far the blast will reach, and a second circle grows inside it. When the two meet, about three quarters of a second later, everyone in the ring is knocked out. The fire fills the ring for as long as it hurts, a fifth of a second, and once it's smoke you can run through. Get out of the ring, dash as it goes off or put rock in between. Anyone just outside the ring goes flying instead, unhurt, even with rock in between. A jump right before the bang sends you more than twice as high as usual, and a dash holds its course. It spares nobody, so mind your team and yourself: only rivals are worth a point, and it goes to whoever lit the fuse. Computer players run from a lit one, and they'll light one next to you. The crater is twice as wide as an ordinary shot's, which can bring down rock and set off the next bundle.

**Roll the bro-ulder.** Some Wide maps have a giant stone head lying on a ledge, grinning behind its sunglasses. You can stand on it or hide behind it. Shoot it, punch it or dash into it, and it turns your colour, screams and spins on the spot for a moment. Arrows show where it's about to go and light up one after another. When they're all lit it's off, away from you and faster than anyone runs: straight through dirt and rock, off ledges and round the edge of the map. It knocks out everyone it runs over, on your side too. Only rivals are worth a point, and it goes to whoever sent the head last. Shoot it from the front or dash into it, and it stops, spins and rolls back for you. A shield saves you once. Jump over it, or land on top and bounce off. The rock it cuts loose comes down as usual. After about six seconds the head bursts.

**Climb the rock.** Hold toward any wall as you fall to climb, hang and slide. Jump to kick away or steer over the lip once your feet clear it. Drop takes you through the thin slabs, never through rock.

**Click or squeeze once per volley.** Even a multi-pulse attack spends just one shot. Wait for the arrow's white heart before the next press. Holding fire or pressing while empty won't spend the next charge. The flash stays where the shot left. Follow the shot itself, even across an edge. Gold plates flying apart mean a shield broke, not a KO.

**Watch the arrow in front of a CPU.** It shows aim, not a flying shot. A fighter can aim back over one shoulder while running away. In Last Man Standing and Slayer, a CPU can jump an opening shot and fire back. If it steps back at close range and holds the arrow steady, jump clear of that line or dash through the reply. Don't wait for the shot to leave.

**Burst the piñata.** A bird brings the first one to the middle of the map. After 1.35 seconds a gong rings and the rings round the prize light up: now you can hit it. Shoot it, or dash, punch or dive into it. Every hit breaks a ring and gives you a shot. The third one sends the prize up into the air, still dark. At the top it lights up, and then it floats down on a parachute to whoever touches it first. So get your teammate under it before you burst it. Whatever is in it, you have all your shots back, and a suit swaps your gun as well. Nobody has a shield unless you switch on Prize Shield: the first suit then also has the map's only gold shield, or it can appear on its own if suits are disabled. Look for the big gold plates going round its owner. Shields don't stack. The brief flash protects against simultaneous hits. A new shot can then knock you out, but the rest of the shield-breaking volley can't, even on its return.

**Need ammo?** Look for a blue crate with cyan rounds in it. They rise while it recharges, then light up and hover once they're ready. Each crate gives up to two shots every four seconds by default. Crates never change your suit or shield. Full players leave them for others. Move away before claiming the same crate again, even if someone else takes a refill in between. A KO ends your visit. There's no passive reload. Watch for returning shots even when everyone is empty.

**Out of shots?** You still have your hands. Tap **Shoot** to throw your empty gun: it knocks a rival back a step, but never out. Or hold **Shoot** until your arm is all the way back, then let go to lunge the way you're aiming. A line with a fist at its end shows everyone where the punch will go and how far. It knocks out anyone who doesn't dash through it, and takes up to two of their shots. Once the gun is gone you only have your fists, until you find new shots.

**Land on a head.** Press **Drop** in the air. You curl up for a moment, then come down boots first. A line with a boot beside it runs down to a plate on the floor and shows everyone where. Over an open shaft it's only a short line under your boots. Land on a rival's head and they're out, and you spring off with a shot back. Miss, and you're down on one knee for a moment. A dash beats it.

**Knocked out? Hop home.** If your teammate is still up, your head pops off, once a round. The heart behind them shows where to go. Get there within six seconds and you're back in the fight with one shot. **Left** and **Right** hop. Hold **Jump** until the ring around your teammate is full, then let go to fly straight to them. If they jump and catch you in midair, you each get an extra shot. Rivals can boot your head away, once each, but on that long leap it burns white like a shot, and you knock them over instead.

**Knocked out at night? Climb out.** A moment after a knockout the ground bulges over you, once a round. **Left** and **Right** steer the bulge to where you want to come up, and the dots show which way you'll leap. Press **Jump** or **Shoot** and your hand comes up right there, and a third of a second later you burst out that way in one great leap. Without a press your hand comes up after a second, and after another one you go by yourself. Now you're a zombie: slower than the rest, with no gun and no dash, and one shot puts you down for good. You can still jump, and **Shoot** makes you rear up and pounce. Bite a rival and you swap places: you're breathing again, with two shots, and they're in the ground. As long as one of your side's zombies is up, the round isn't lost. Knocked out once more, all you have left is your head, and nobody can bring it home. It still hops about, and **Jump**, held and let go, sends it flying at the nearest rival to knock them over. They can boot it away whenever it has come to rest.

**Out first? Choose the next gun.** A switch opens on your side of the score with two guns on it, and both show how they fire. The knob is your number, and the lit gun is what everybody starts the next map with. It grows large in the middle as soon as the round is over. **Dash** flicks it over, as often as you like, until that map opens. Everyone can see which way you're leaning, so let them beg. If your teammate brings you back, whoever is out next gets the switch. Players go before CPUs. Leave it alone and you get the first gun, which is as good as a draw.

**Dash any way you like.** Hold a direction and dash that way: up, down and diagonally too, in the air or off the ground. On the keyboard, your Jump key is also up: press it together with Dash. While it's only holding up a jump, a dash to the side stays level. With nothing held you go the way you're facing. Every dash is as long as a level one and takes you through ledges, not through rock. On your way you take along whatever you come close to, on any side of you: shots for your gun, a loose prize, your teammate's head or the gold. CPUs do all of this too.

**Steal a shot with a perfect dash.** Dash through an incoming hit just before contact. The curved plates in front of you shrink as your guard runs out, and the trail behind you shows which way you went. A burst of blades and a rising chime mark a perfect block, and the rim round your number is back sooner. Below capacity, earn one shot per incoming volley, even if you catch all three pulses of a Fan. A regular block, a ring in your own color, still stops the pulse, even for someone behind you. Glide coasts briefly after the guard ends. Hold forward to run or reverse to brake immediately.

### Winning a match

- Two fighters duel. Three play free-for-all. Everyone starts about the same run from the opening prize. Four split into **MOON (P1 + P3)** and **SUN (P2 + P4)** by themselves, with no friendly fire. **P1** is the courier with a cap and a long scarf, **P2** the trickster in a split coat, **P3** the heavyweight with an old monitor for a head and **P4** the acrobat with a crest of blades. They keep their shape, color and number whatever suit they wear, and they're all equally easy to hit. At a wrap, the second figure across the edge is still you.
- **Slayer** adds credited opponent KOs over **exactly seven** maps, even after a clinch. By default the last surviving side ends each map. The scores at the top are the running totals, and the small bars between them count the maps. The highest total wins; tied leaders draw. Trades count, but the grid and spikes award no kills.
- **Timed Slayer:** Set Respawn Time to a delay instead of Off. Each map then lasts the chosen 15-60 seconds and KOs count across all seven maps.
- **Last Man Standing** gives the last surviving side one point. **First to four** wins. The board says so when it's match point. A wipe gives no point; draws or split three-way scores can extend the usual best of seven.
- **Hot Rock:** Stand on the marked rock without a rival to earn two points a second. The sign over it takes the color of the side that's scoring, or shows a clash while both are in it. Its rim runs out until the spot moves, every five seconds, and shortly before that a small see-through sign shows where to. The ground under it can't be blasted away. Get to the next spot early and you start earning when it lights up. A team earns once, not twice, and a contested rock pays nothing.
- **Gate Run:** Cross the lit gate for one point. The small see-through sign hangs over the next one. You can cross in midair. Anyone waiting inside when a gate opens must leave and re-enter; the exit sign over them says so. Simultaneous crossings score once for each side that made it.
- **Gold Rush:** Grab the gold and evade your rivals for two points a second. The carrier can jump, dash and use routes but can't shoot, and runs a tenth slower. Hold **Shoot** to take the gold back over your head, aim, and let go to throw it. It flies dead straight for a third of a second and knocks out the first rival it hits. Off them it bounces in a high arc to the far side of the map, so whoever threw it has to run for it like everyone else. A teammate catches it at a full run, a rival only in a dash. Once it's down it's for whoever gets to it first, and after six seconds alone it's back at its stop. A KO drops the gold right there, even in midair. The closest fighter takes it; an exact tie leaves it loose. With Throw the Gold off, this mode needs three fighters: with two seated you can't pick it, and if it was picked earlier, CPUs fill in.
- In elimination play only, a warning at 19 seconds precedes the closing grid at 22. **Sudden death** starts at 33 seconds. Only grid surges bypass your dash. A shield still takes the hit, and you can still dash through normal shots.

**The three objective modes** are played on timed maps, 30 seconds each by default. The most points win a map, and two maps win the match. For the last five seconds every point counts twice: a golden **×2** hangs over the rock, the gate or the gold, and each second lands with a thump. A level map goes on until somebody gets ahead. If nobody has after 15 more seconds, it goes to no one. With Photo Finish off it's always three maps and the most points in total win; tied leaders draw. Hits resolve before points, even at the bell. KOs interrupt the other side but never score. Hot Rock and Gold Rush bank a point per half second; unfinished fractions stay with the side until the map ends.

**Knockouts:** Once the pieces have flown apart, a skull in your color shows where you went down. The stone that points at it belongs to whoever did that, and if it came from far off, a small sign between them shows what it was. If nobody did it, as with spikes, the skull hangs there alone.

**Returns:** If you can still return on this map, your stone at the top of the screen fills up until you do. Respawn Time sets the delay in all timed modes. Off means **Auto** in objective modes: one second with two players, two seconds with more. Last Man Standing has no timed returns. You come back with starting gear, away from other players and the active goal. A ring of plates in your color protects the first 0.7 seconds. It runs out like a clock, and ends as soon as you shoot. Shots pass through you unless you dash to block them. You can't score an objective or contest the hot rock inside that ring. On return, your discs and any orbs still linked to you dissolve. Shots already flying free can still score KOs, but won't give your next life a bonus.

At the end everyone stands on columns of rock with the match totals below them. The winners get the tallest, both partners in 2v2 even if they went out on the last map. In a draw, everyone in the lead stands equally high.

Before every map, a ring in your shape closes round your fighter. Once it's shut, for the last tenth of a second before **GO!**, you can already tap Jump, Drop, Shoot or Dash, and the move happens the moment play starts. For Drop, press Down again rather than holding it from the last map.

Away from a wall, press **Jump** during a dash to jump when the guard ends. On the keyboard, wait a moment for that: pressed right at the start, it turns the dash upward. If you press while still on the ledge or just past its edge, you keep your air jump even if the dash carries you farther out. If gravity flips mid-dash, the jump follows the new gravity rule without costing that air jump. Press later in midair and you use your air jump instead. With a shot ready, tap **Shoot** while the plates are still round you to counter on the way out. A queued shot keeps the angle you picked, even through a wrap.

#### Read the prize

With suits enabled, each map cycles through three forms from **240** combinations, one prize at a time. Your form lasts until you take another suit or the map ends. If you return mid-map, you have the gun everyone started with. The sign over the piñata shows the hero's emblem. Once you have it, the same emblem stands beside your number, and pause tells you what the suit does. Each hero keeps a distinct cast sound across all variants, like Skip Ad's three blips or Cashback's double chime.

| Pattern | What to expect |
|---|---|
| Heavy | One extra-wide pulse |
| Fan | Immediate wide coverage |
| Echo | A delayed repeat from the same spot, except Orb Boss moves with you |
| Back | Front and rear at once |
| Stack | Three staggered lanes, slower recovery |
| Pincer | A second pulse closes in from ahead |

**Keep away from anything white-hot.** That's a shot, a bomb about to go off, or a fist or a pair of boots while they can hit you. If it's only colored, it can't hurt you. Every shot is in its owner's color.

**Spin Doc** throws a disc that returns to you; catching the current main disc trims dash and cast recovery but doesn't reload. **Hype Man** sends an expanding wave. **Tax Comet** arcs into a burst. **Skip Ad** blinks over safe gaps. Brackets mark its next stop. **Buzz CEO** weaves along your chosen line. **Cashback** bounces off the ground. **Orb Boss** circles with you, then flies in the direction you aimed. **Late Fee** throws a clock that passes through everyone and goes off when its hand is back at the top. A thin ring marks how far the burst will reach, and the disc inside it grows until it fills the ring. Fixed cover hides Skip Ad's brackets and Late Fee's rings, but a moving lift can still block a marked shot.

**The effect applies even on a miss.** Push kicks you back from where you aim, Pull nudges you forward, and Lift gives you a small hop. You get one short move per volley. Dashing or having your shield broken interrupts it. Frost slows the shot so it lingers; Haste speeds it up. The base cooldown stays the same, but Spin Doc's disc can return later or sooner.

Break a shield and Push, Pull or Lift also moves your rival. Frost briefly slows them. Haste gives you a burst of running speed on a hit.

## Reproducible playtests

From the repository root in PowerShell, point `$godot` at the Godot 4.8 console executable. These runs load `game\main.tscn`, send ordinary viewport input events and advance the same 60 Hz game tick as the release. The driver does not supply replacement combat, scores or CPU logic. No editor or asset import is needed. Each headless process can run independently without desktop focus. Give concurrent processes separate `--log-file` paths if saving engine logs.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=rush,kite,guard,rush --mixed
& $godot --headless --path . --script .\tests\drive.gd -- --seed=424242 --mode=last --seats=rush,guard,cpu,cpu --mixed --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=2 --mode=last --seats=surge,surge,surge --seconds=38
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=desk --seats=cpu,cpu,cpu,cpu --rules=seconds:15 --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=129 --mode=run --seats=cpu,cpu,cpu
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=pay --seats=cpu,cpu,cpu
```

Use two to four comma-separated seats. With `--rules=throw_gold:false`, `pay` needs three, or `--set=gold_for_two:true`. `cpu` uses the shipping CPU, including objective play, and `late` is the same CPU with hands 0.2 seconds behind its eyes. In the sword game `person` has those hands too, but it's used to them: it aims for where everyone will be by then, and times its slashes for it, a little off now and then, like people do. There `cpu` plays as well as `skill` says, while `late` and `person` always think like CRACKED. CHILLER goes easy on both of them, as it does on people. `pilot` is the CPU at a person's controls, for whatever the screen only shows to people, and so that the camera follows it. `guest` is `person` at a person's controls: take that one to see what people see. `rush`, `guard`, `kite`, `wall` and `sample` use simulated controls to chase the prize, counter, retreat, chain wall kicks into dashes or wait for a transformation before firing. `idle` stands still; `surge` times dodges against the closing grid. The default simulates separate pads. `--mixed` uses keyboard and mouse for P1 unless that seat is a CPU.

Without `--rules=swords:true` this and the tools below still play the gun game. Runs ignore local settings. Override `game\rules.gd` options with `--rules=ammo:1,wide:false,first:1` (Compact, one shot, suits first). Suit-first seeds 0 through 239 cover the entire deck in order. `solo:true` gives each of four players a side of their own, `bets:false` plays without Back a Winner, and `photo_finish:false` plays three maps of a job for the most points in total. `--rules=first:2,worlds:4,respawn:2,seconds:15` starts with Flip World and enables two-second returns in Slayer. `--rules=first:2,worlds:32` starts with Swing World, and `worlds:64` with Roll World. The `forms` and `worlds` bit masks follow menu order; zero disables the pool. `--rules=fists:false,boots:false,hop_home:false,bro_fu:false,rally:false` plays without the extra moves. `hop_home` and `bro_fu` need four seats. `--rules=pinata:false` puts the prize on a gong that you only have to reach. `--rules=restless:false` keeps the canyon still until somebody takes a prize that turns it. `--rules=swords:true` plays the sword game, and `--rules=swords:true,disarms:false` the one where every cut is the end. `skill:0`, `1` or `2` makes computer players there CHILLER, TRY-HARD or CRACKED. TRY-HARD is the default, and CRACKED is how they played before there were levels. `tilt:0` stops the canyon from falling onto its back there, and with `tilt:1` it always lies on it. The `perks` bit mask says which power-ups can come up, in the order above, and `--kits=RETURN+BLAST,,GIANT` gives some to P1 and P3 right away.

For precise inputs, `tape` changes its held buttons at each `--moves=frame:seat:buttons` entry. Frames and seats start at 1. `L R J F D S B` mean left, right, jump, fire, dash, drop and Bro-Fu; an empty button field releases everything. With swords, `F` slashes and `B` throws. `--aim=frame:seat:x:y` sets an absolute 1280 by 720 mouse position for mixed P1, or right-stick components from -1 to 1 for a pad. Positive Y points down. Example: shoot diagonally across the arena with P1 and straight up with P2 on the first playable tick.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=tape,tape,idle,idle --mixed --aim=69:1:942:266,69:2:0:-1 --moves=69:1:F,69:2:F,70:1:,70:2: --seconds=3 --detail
```

Output is a stream of JSON lines after Godot's startup banner. `frame` is absolute; `in_map` starts at GO. `--detail` includes aim on casts, shot and shield state on casts, pickups and perfect dashes, and movement events. A `hit` breaks a shield, `ko` eliminates, and a `perfect` is also counted in `absorb`. A `dodge` is a shot that just misses a rival, and a `miss` is one that fades without touching anything. An `omen` warns that a prize is about to change the world, or that a change is about to end. One for Swing or Roll World without a `player` is the canyon about to turn by itself. After the `world` of Swing or Roll World, `turned` marks the moment the rock stops and play goes on. So it does when the canyon has fallen onto its back; the `bang` before that is it hitting the ground. On its way, a shot can send `volley` (the late shot of an Echo, Stack or Pincer leaves), `comeback` (a disc turns round), `burst` (a comet or a Late Fee goes off) and `bounce`. `teeth` comes a second before the `spikes` do, and `crack` is a landing on a pane that drops with `glass`. A `split` is an island or a cave roof cracking, and the next hit brings it down. A piece of rock is `loose` while it shakes; then it's a `fall`, a `crash` when it lands, a `grind` for each tick it wears away and a `crumble` as the last of it goes. `charges` adds `fuse` (someone lights a bundle of dynamite), `blast` (it goes off) and `fling` (it blows someone off their feet). `stones` adds `rev` (someone wakes the stone head or turns it round), `roll` (it goes, or someone else sends it on), `plough` (a bite it takes out of the ground), `ram` (it runs into rock), `slam` (it lands hard), `boing` (someone bounces off it) and `smash` (it bursts). `empty` is a press of fire with no shots left. `fists` adds `windup` (an arm goes back), `punch`, `clash` (two punches meet), `throw` and `clonk` (the gun hits someone). `boots` adds `dive`, `stomp` and `thud` (a dive that only finds the floor). `loot` counts the shots that either one takes. `hop_home` adds `pop` (a head comes off), `hop`, `coil` and `leap` (it winds up and goes), `punt` (a rival boots it), `butt` (it bowls a rival over), `rescue` (a teammate picks it up) and `fizzle` (its time ran out). `bro_fu` adds `offer` (an arm goes up), `answer` (the second one does), `waver` (one of the two lets go too soon), `snub` (the first arm goes down and nobody answered) and `beam`. `pinata` adds `whack` (someone hits the prize; its value is how many hits are left). `swords` adds `slash`, `disarm` (a sword is knocked out of a hand), `stick` (it stays in the rock), `fetch`, `parry` (a flying one is sent back), `knock` (a punch), `boop` (a jump on a head), `prize` (a power-up comes up), `perk` (someone gets it), `sudden` (sudden death starts) and `boing` (a wall throws someone back). `how` says what did the damage: a shot, a thrown gun, a punch, a stomp, a beam, falling rock, a `blast` of dynamite, a `roll` of the stone head, the spikes or the walls. `GRID` has no attacker. The objective modes are `desk`, `run` and `pay`: `point` includes running totals, `move` gives the new stop, and `carry` / `drop` track possession. `summary` reports scores, counters and whether the series finished within `--seconds` (default 300, max 900). A timed sample isn't a match win. `--stats` adds a line of totals for `tools\measure.py`. `--set=stage_3d:false` changes a variable on `Main` before the game starts, here to draw the old flat look. Re-run the same inputs with graphics and an absolute path to a JPEG or PNG for a real viewport capture. Omit `--frame` to capture the first KO. Headless mode has no framebuffer.

`python tools\tale.py LOG` tells such a log of the sword game in plain words, a line for everything that happens, for testers who can't watch the match. Numbers after it pick rounds, as in `LOG 1 3`.

```powershell
& $godot --audio-driver Dummy --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=cpu,cpu,cpu,cpu --frame=230 "--capture=$PWD\action.jpg"
```

To see how much the sword power-ups are worth, let four computer players fight thousands of rounds with random ones. It lists how often each set of three wins, where an average one wins a quarter, and how long a round takes. The same seeds play the same rounds.

```powershell
$env:GODOT = $godot
python tools\odds.py C:\shots\odds
python tools\odds.py C:\shots\lead --carry=0,0,0,3
python tools\odds.py C:\shots\one --only=GIANT+TWIN+RETURN --rounds=1000
```
To exercise an extracted Windows build, keep the matching revision's test scripts outside the package and load the embedded game as the main pack:

```powershell
$exe = (Resolve-Path '.\dist\Bro-Fu.exe').Path
$driver = (Resolve-Path '.\tests\drive.gd').Path
& $godot --headless --main-pack $exe --script $driver -- --seed=119 --mode=pay --seats=cpu,cpu,cpu --detail
```

### Pictures, clips and blind tests

The Python 3 scripts in `tools\` run on Windows with Godot, Git and Edge, and install nothing. One command plays a match and saves stills, contact sheets of consecutive frames and a WebM clip for a browser. It draws on a hidden desktop, so it never takes the keyboard. Save outside the repository, or Godot will import the pictures.

```powershell
python tools\capture.py C:\shots\before --rev=origin/main
python tools\capture.py C:\shots\after --like=C:\shots\before
python tools\capture.py C:\shots\tour --seed=108,204 --light=day,night --camera=follow,still --view=3d --at=go:1+30,busy,ko:1+4,4.5s
```

`--at` takes ticks (`240`), times (`4.5s`) and events from the driver: `ko` is the first KO, `ko:3` the third, `ko:last-30` half a second before the last, `jump:1@2` P2's first jump, and `busy` the moment with the most shots in the air. `--rev` captures another commit without touching your checkout. `--like` repeats another set's match, moments and layout with a new look, view or rules. `--help` lists the rest.

Judges can't play the clip. To let them follow a fighter through a fast fight, take stills in a row: `--at=busy,busy+12,busy+24,busy+36,ko:1+4`.

To compare two sets without bias, shuffle them into folders named A and B. The answer key is stored elsewhere until `reveal`:

```powershell
python tools\blind.py pack C:\shots\before C:\shots\after --goal="Fighters stand out from the rock" --bar="You can find all four within a second"
python tools\blind.py reveal PACK
```

`pack` also takes two folders of plain pictures, such as a fighter on its own or a menu, and pairs them by file name. Use `--note` to tell the judge how to read them.

A pack of captures has 12 pictures: the busiest moments and the knockouts, from every light and camera. Pick the moments that test your change with `--at=busy,ko:1+4`, or ask for up to 32 with `--pictures=32`.

The app keeps every picture an agent opens in memory, and all sessions share it. So open JPEGs of under 1 MB, with several moments on one sheet. Contact sheets and packs already come that way; `jpeg.py` turns other PNGs into JPEGs beside them:

```powershell
python tools\jpeg.py C:\shots\menu.png C:\shots\tour\*.png
```

To check readability before asking a judge, score how far each fighter and shot stands out in a set's stills:

```powershell
python tools\standout.py C:\shots\before C:\shots\after --sheet=C:\shots\cuts.jpg
```

A score counts the other places in the picture that catch the eye at least as much, so lower is better. It picked the same winner as the blind judges in all five comparisons it was checked against. It also names the pictures where someone is hardest to find, and `--sheet` saves cut-outs of every fighter, easiest first.

Before you change what anything looks like in the sword game, find out whether four people on a couch can still follow the fight. The couch test finds the busiest moments of two dozen matches, draws them from your working tree and from the version of `main` you started from, and ends with PASSES or DOES NOT PASS:

```powershell
python tools\clutter.py gate C:\shots\gate
```

It gives you the eyes of each player in turn: sharp on their own fighter, and more and more blurred away from there. FOUND is how many of the others, and of the swords that lie about, somebody still finds that way. In the same moments, that comes within 3 points of what four blind judges find. LOUD is how much of whatever catches the eye belongs to the fight. `gate.jpg` shows where your version did worst, next to the old one. Add `--rules=tilt:true` for Tilt World. If your change makes the fights themselves go differently, it says so, and then only big differences count. It needs numpy and Pillow, and it draws for a quarter of an hour, so it's best run on GitHub.

To find out more, use its parts. `draw OUT --swords` makes one set, `--like=OLD` the same moments as in another, and `show OLD NEW` compares them. `--each` leaves one thing after another out of the picture, to see what hides people the most, and `--hide=score,sun` tries out a picture without some of them. Leave out `--swords` for the gun game. `pack` turns the pictures into questions for a judge, such as who knocked out whom, and `mark` marks the answers.

Run any other graphical script out of sight with `python tools\quiet.py --audio-driver Dummy --path . --script tests\hud.gd`.

### Try it in a browser

`tools\web.mjs` plays the web build in Edge, out of sight but on the real graphics chip. It prints the page's log, takes pictures and measures how evenly frames arrive. Give it an exported folder or an address. It needs Node 22 and installs nothing; the options are listed at the top of the file.

```powershell
node tools\web.mjs .\dist\web --query="night=1" --play --shot=C:\shots\night.jpg
node tools\web.mjs https://ofekw.github.io/bro-fu/ --size=1920x1080 --play --pace
```

`--pace` reports two times per frame: `gap` is what a player feels, and `work` is what the game's one thread spent. Other programs lengthen both, so alternate the versions you are comparing.

Play every film to its end on this PC before you show it to anyone. One made with ffmpeg can stop after two frames on a real video chip and still play on GitHub's machines, which have none. `fix_colour.py` repairs it without encoding it again; clips from `capture.py` don't need it:

```powershell
python tools\plays.py C:\shots\film.webm
python tools\fix_colour.py C:\shots\film.webm C:\shots\film-fixed.webm
```

To start Edge any other way, always pass `--disable-features=msImplicitSignin,msEdgeImplicitSignin`. Without it, a new profile signs in to the Windows user's Microsoft account and syncs their extensions into it, even with `--guest` or `--inprivate`.

### Measure how it plays

```powershell
python tools\measure.py run C:\shots\before.json --rev=origin/main
python tools\measure.py run C:\shots\after.json
python tools\measure.py show C:\shots\before.json C:\shots\after.json
```

`run` plays 30 matches of four CPU players without drawing them, which takes about a minute. On a computer with nothing else to do, `--jobs=4` plays four at a time. `show` puts batches side by side: the pace, how long people sit out, what causes KOs, how crowded it gets and how close matches are. Brackets show where a repeat with other seeds would land nine times out of ten, and a star marks a clear difference from the first column. `--by=mode` or `--by=players` splits a batch, `--powers` lists which suits, patterns and effects get used and get KOs, `--guns` shows how rounds go with each starting gun and which ones fill the screen, and `--events` counts everything the game announces, so a new mechanic shows up by itself. To see how often quicker reactions win, pit `cpu` against `late`: `--seats=cpu,late --seats=late,cpu`. In the sword game, `person` is closer to a real one, so it tells how hard a level is: `--seats=person,cpu --seats=cpu,person --rules=swords:true,skill:0`. CPU players aren't people, so trust the differences more than the figures.

`python tools\tweak.py sword.REST=0.4 fighter.TREAD=420.0` puts other numbers into `game\sword.gd` and `game\fighter.gd`, to measure one version after another in a single job. `habits.late=[18,9,0]` changes a line of the table in `game\habits.gd` that says how CHILLER, TRY-HARD and CRACKED fight, and `drive.TIMING=0.12` makes a `person` worse at timing a slash. `git checkout -- game tests` takes them back, along with everything else you haven't committed there.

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

Use the matching Godot 4.8 Windows x86_64 release template. The preset embeds game resources in the executable and excludes the test directory. Keep [Godot's license](licenses/GODOT-LICENSE.txt) with redistributed builds.

```powershell
New-Item -ItemType Directory -Force .\dist | Out-Null
& $godot --headless --path . --import
& $godot --headless --path . --export-release 'Windows Desktop' .\dist\Bro-Fu.exe
foreach ($suite in 'ground','terrain','outline','rockfall','charges','stones','routes','turn','tilt','slopes','bindings','controls','movement','arenas','powers','counterplay','series','swords','perks','crew','game') {
    & $godot --headless --path . --script ".\tests\$suite.gd"
    if ($LASTEXITCODE) { throw "$suite failed" }
}
# The HUD suite reads the rendered ammo cells and needs a display.
& $godot --audio-driver Dummy --path . --script .\tests\hud.gd
if ($LASTEXITCODE) { throw "HUD failed" }
```
