# Bro-Fu

**Four bros, one canyon, one glowing sword each.** Bro-Fu is a fighting game for up to four players on one screen, for Windows x64 and the web, built with Godot 4.8 and typed GDScript. The art, synth sounds, bros and canyons are original and generated in the game. Expect exaggerated blood and bros in two halves.

**One cut and you're in two.** Slash whoever is right in front of you, or throw your sword across the canyon and call it back, right through whoever is in the way. If you see one coming, slash at it: two swords that meet clash, and nobody gets hurt. Run off either side or drop out of the bottom and you come back on the opposite side. Your sword does too, and wherever it hits the rock it leaves a hole. Power-ups make it a giant, a double or one that blows up, and you can have three at once. About once a round the canyon turns round, tips over or falls onto its back, with everyone in it.

## Jump in

[Play in your browser](https://ofekw.github.io/bro-fu/) with WebAssembly and WebGL 2 enabled. Click the game to focus it and enable audio. For the Windows build, extract the ZIP and run `Bro-Fu.exe`.

**Solo:** Click **SOLO** or press **Space / pad X** on the title to fight the CPU right away, with your saved game and rules. The shortcut is gone while somebody else has a seat.

**The look:** fights happen in low-poly 3D, in front of a living canyon by day or by night. Clouds and hot-air balloons drift on the wind, a river winds down the valley and a train crosses the viaduct. After dark the stars twinkle, and now and then one falls. The weather changes while you fight: dust storms and sun showers by day, and an aurora, a thunderstorm or a rain of falling stars by night. You can stand on any bright rock top, and blue rock never breaks. [ARCHITECTURE.md](ARCHITECTURE.md) explains how the game and its view fit together.

**Rather have guns?** Bro-Fu used to be a shooter, and [that game is still there](https://ofekw.github.io/bro-fu/guns/) the way it was on its last day. It keeps its own settings, and [its own README](https://github.com/Ofekw/bro-fu/blob/gun-game/README.md) tells you all about it.

## How to fight

| Controls | Move | Jump | Drop through | Aim | Slash | Throw | Dash |
|---|---|---|---|---|---|---|---|
| Keyboard + mouse | A / D | W | S | Mouse | Left click | Right click or E | Space (also G or Shift) |
| Gamepad | Left stick / D-pad | A | Down + A | The way you steer. Right stick while you hold Throw | B, LB / L1 or RB / R1 | Y, LT / L2 or RT / R2 | X |

**You aim where you steer.** On a gamepad you slash and punch the way you push the left stick or the D-pad, one of eight, and at rest the way you're facing. A thumb that's a little off still hits level, and a diagonal has to be meant. The right stick only aims a throw, in any direction, for as long as you hold the button. If you hang on a wall, you hit away from it. While the canyon lies, you slash in whichever direction you run.

These are the defaults. Every player can change their own in **Settings → Controls**, and swap the two sticks there. Pad buttons use Xbox positions: south jumps, east slashes, north throws and west dashes. D-pad Left or Right overrides the stick until released. While everyone uses a gamepad the menus don't show any keys. Press one and they're back.

**One cut is the end,** whether it's a slash or a flying sword, and whether you have yours in your hand or not. Two things save you: a slash of your own towards it, or a dash. Your sword belongs to you alone, and once it's gone only you can take it back, by touching it. While it's far away, the small arrow in front of you points to it. Until you have it again you fight with your hands: a punch knocks somebody down and costs them their sword, but never their head. Your ears and your pad tell you which it was: a fist only smacks.

**So are boots on your head.** Come down on top of somebody and that's their end, sword or no sword, and you bounce off for the next one. They go splat, flat as a pancake, and once you're gone their face pops back up. A dash saves them, and so does a slash upwards, which gets you instead. Off a partner's head you only bounce.

**Slash** cuts whoever is right in front of you and takes a bite out of the rock. On a pad it also turns to somebody right beside you when you point past them. Two swords that meet clash, and nobody gets hurt. Even when a slash has just got to you, slashing back in that very moment stops it. A slash at the right moment sends a flying sword back where it came from. Slashing the other way doesn't help.

**Throw** lets your sword fly in an arc until it sticks in something. A tap is a short toss. Hold it and your beam grows: the longer you do, up to 0.6 seconds, the harder, higher and further it goes. You hear and feel it click its way up, and it rings when that's all there is. It doesn't slow you down. Dots show the first half of the way, and wound up too far it sails right over somebody's head. On a pad, a throw that's only a little off still gets there.

**Call it back:** hold **Throw** again and it flies back to your hand, straight through the rock, and cuts whoever is in its way. A line of light runs from the sword to your hand, so everybody can see which way it comes. One that was knocked out of your hand doesn't come: that one you have to fetch.

**Dash** gets you through any blade. Hold a direction and you go that way: up, down and diagonally too, in the air or off the ground, through ledges but not through rock. On the keyboard, your Jump key is also up: press it together with Dash.

**Jump and walls:** Tap **Jump** for a short hop, hold it to go higher or jump again in the air. Push against a steep wall while you fall and you hold on to it, sliding down slowly for as long as you push. Let go to drop. **Jump** takes you up and away from the wall, and then you can hold on again, or go straight on up between two walls by pressing **Jump** at each of them. A dash goes away from it too, unless you point up or down. Beside a wall you aren't holding on to, **Jump** is your second jump as always. Hold toward it and press **Jump + Dash** for a diagonal escape, even from the floor.

**Sudden death:** At 19 seconds, 15 in a duel or 7 after the first one is out, the music stops and a clock starts to tick, and three seconds later its bell strikes for **sudden death**: every lost sword flies home, and the walls close in to a ring that throws you back in. The long silence is for the first time in a match and for whenever somebody could win it; otherwise the clock taps along to the music, and the band only ducks for the last tick and the bell. The ring holds for 12 seconds before it closes for good.

**Want to live longer?** Switch on **First Cut Disarms** under **Settings → Rules**. Then your sword is your armor: the first cut only knocks it out of your hand, with a clank, and the next one is the end. One you've only just caught holds once, so nobody loses theirs twice in a row. From sudden death on one cut is enough even so. The score shouts it, and a small skull beside everyone's number stays to say so.

**Three ways to stop people from hammering on Slash** are waiting for you to try them out. Add one to the address:

- [`?swing=combo`](https://ofekw.github.io/bro-fu/?swing=combo): three presses are one, two, BIG. The third slash gets further and wider, and after it your sword is out for a second. Wait a little in between and you start again at one. A fourth press in a row puts it out early.
- [`?swing=beam`](https://ofekw.github.io/bro-fu/?swing=beam): every slash into nothing makes your sword shorter, until it goes out. Leave it alone and it grows back. A hit or a clash brings all of it back at once.
- [`?swing=steady`](https://ofekw.github.io/bro-fu/?swing=steady): slash in a steady rhythm and nothing happens. Press again before you can see whether you've hit, and your sword goes out.

While a sword is out it can't cut anybody, stop anything or be thrown. It's back a second after you've last pressed **Slash**, so let go of the button. The whole table hears it: your sword goes out like a candle, two notes down, and lights up again with two notes up. Slash in between and it only clicks, like an empty lighter.

**Whoever holds their sword stands in its light.** It has their color, and you can see it from the other end of the canyon. If it's gone, so is their sword, or its beam is out for a moment. A lost sword lies in the same light, wherever it has ended up.

**Read the stone over a head.** Its color, shape and number belong to one fighter for the whole match. A white fist beside it means that their sword is gone. A big skull shows where somebody went down: the number on it says who, and the stone that points at it says who did it. If you're out, **Slash** or **Throw** makes the sword that your partner has lost flash and whisper, twice at the most.

Computer players are TRY-HARD unless you make them CHILLER, for a first go, or CRACKED, for whoever wants to suffer: three faces in the lobby do that.

## Three games

All three are on **Pick a Game**:

- **Last Man Standing** is the usual one: the last side standing wins the round, and seven rounds win. **Match Length** in Settings makes it four or ten. If you're three rounds behind the leader, you start every round with a shield until you've caught up, and so does your partner. The first hit bursts it, whatever it is, and for half a second after that nothing can hurt you. In teams you can bring your partner back: stand where they went down for a second, and they're up again. You can slash, block and throw meanwhile, and if you have to step away, what you've done so far still counts. The round is over once you're both down, and behind the closing walls nobody can be reached any more.
- **Deathmatch** brings you back two seconds after a knockout, or one if it's a duel. There's no sudden death. The most knockouts in seven maps of 30 seconds win.
- **Golden Sword:** one golden sword is stuck in the rock, and anybody can take it. All the others are light, and this one is metal: solid gold, with a crown to guard the hand and rays turning slowly round it. Whoever has it is king and wears a crown on their number. You leave your own standing in its place, where it dims, fight with the golden one and score two points a second for as long as it's in your hand. Throw it, get cut or get knocked down, and it's nobody's again: run for your own, or grab the gold once more. If it's left alone for nine seconds, it moves somewhere else. It rings like all the other swords at once: up when somebody takes it, down when it's free again. It's also the cork on the music: while nobody has it, the band sounds as if they were stuck in the rock below, and whoever pulls it out lets them out. The most points in three maps of 30 seconds win.

## Power-ups

The white sign on a dark disc is a prize, and it shows what that does to a sword. Touch it, and from then on yours is like that, until the match is over. The same sign beside your number says that you've got it. You carry up to three, and a fourth pushes out your oldest. All of them work together, so a piercing one that bounces goes through a wall and then turns to whoever is behind it. To read what they do and which button they work with, pause and choose a fighter.

- **DOUBLE** has a beam at both ends. It hits in front of you and behind you, and spins when you throw it.
- **TWIN** gives you a second sword. Throw one and you still have the other.
- **GIANT** gets much further, but swings slowly.
- **SPLIT** turns one throw into three: the two short beams fly off beside your sword. They cut somebody, and then they're gone.
- **HOOK** takes you along: hold **Throw**, and instead of coming to you it pulls you to where it is, straight through the rock. Only blue rock holds you up. Whoever you run into on the way is out, but a slash at you gets you. Let go, jump or dash, and you fly on without it. After a tap it comes to you like any other.
- **BOUNCE** bounces three times, off rock and off people. It turns towards somebody it can see, or back to you.
- **PIERCE** reaches a little further and flies through walls, people and other swords in the air. Only blue rock stops it, or a slash.
- **BLAST** blows up a moment after it sticks. The ring shows how far that reaches. Tap **Throw** again to set it off in mid-air. Get to it in time or call it back, and it goes out. Your own only throws you through the air.

With **First Cut Disarms** on, a sword that's knocked out of a hand just drops and hurts nobody, whatever is on it. Only one with BLAST still blows up a little later, and gives you just enough time to run.

You race for them: the first comes up right after GO, where whoever has the fewest gets to it a little sooner, and the second comes later. Partners share: whichever of you touches it, you both have it. Nothing new comes up once somebody is out, but what's there already stays until somebody takes it. About one in four is a square card with a toy canyon on it instead: it's not for your sword, it [turns the canyon](#the-canyon-moves).

## The canyon moves

**It turns.** About once a round the canyon turns with everyone in it, and it stays like that until somebody turns it back or the round is over. **SWING** brings its far side round to face you. **ROLL** tips it over, so floors become walls and tunnels become shafts. **FLIP** turns it right onto its head: its roof is the floor then, and you still stand the right way up. You get a second's warning, then everyone hangs still while the rock turns. The middle of the map stays put, so stand there to keep your footing. If you'd end up inside rock, you're moved or a hole opens around you. Everybody at the controls sees a ring in their own color where they'll come down. In that second the whole picture already leans the way the canyon is about to go: it opens like a door, tips over to one side, or its top goes back. A white arrow at the bottom edge says the same, or one up and one down if it's about to go onto its head, and makes way if somebody comes down there. There's nothing to read.

**It falls onto its back, and you fight in 2.5D.** In about one round out of four that happens in the middle of the fight, and you look down on it. **Tilt World** under **Settings → Rules** says how often, from never to always. When it hits the ground, everybody is thrown into the air, does a stunt of their own and comes down in full view, out of each other's reach. There it lies until somebody stands it up again or the round is over. Some rounds start with it lying there. What was rock is now high ground, what was air is now low ground, and every hole is a hollow with a ramp down into it. The most dug-up places go deep. Falling into one of these pits doesn't hurt, but it takes you about a second to climb out, and down there you can be hit and can't hit anybody. The bottom lights up just as you reach it: press **A** or **Space** while it does and you spring straight back out, onto somebody's head if one's in reach. You only get one try at it, so hammering doesn't help. When you only have your fists, punch somebody into one. To get across yourself, dash or hop. Run in all directions with the left stick or **WASD**, up the slopes too, and hop over a sword with **A** or **Space**. A hop towards somebody ends on their head, and so do they. A thin ring shows where you'll come down, and it's full when you do. As soon as you'd get somebody it's a thick one round their feet, with four wedges pointing at it. If you see that round your own feet, dash away or slash at whoever is coming. One thrown from high ground flies faster, and one from below sticks in the cliff. The river is only for show. [Here it falls in every round](https://ofekw.github.io/bro-fu/?fall=1): that's `?fall=1` at the end of the address. With `?tilt=1` it [lies there from the start](https://ofekw.github.io/bro-fu/?tilt=1), and with `?tilt=0` it never falls. Its hills have three looks until one of them is picked: `?hills=today`, `?hills=soft` and `?hills=wave`. Put an `&` between two of these, as in `?fall=1&hills=soft`.

**You can turn it, too.** The toy canyon on a square card does what the big one is about to do: it swings round, rolls over, turns right onto its head or falls onto its back, and an arrow round it points that way. For its head there are two. Touch the card, and a second later the canyon does that with everybody in it. The number beside the arrow says who did it. From then on it stays that way until somebody gets the next card, which turns it back. So a canyon on its back stands up again, and 2.5D is 2D again in the middle of a fight. After a turn it takes at least eight seconds until the next card has done its work. In a round in which somebody has turned it, the canyon doesn't turn by itself any more. [Here every prize is a card](https://ofekw.github.io/bro-fu/?turns=1): that's `?turns=1` at the end of the address. With [`?perk=flip`](https://ofekw.github.io/bro-fu/?perk=flip) every one turns it onto its head, and `?perk=swing`, `?perk=roll` and `?perk=tilt` do the same for the others.

**It breaks.** Every slash and every throw leaves a hole. Cut a piece clean off and a line in your color pulses all round it. It shakes for about half a second, then it comes down on the stripes that show where it will land. Whoever is underneath gets squashed and loses their sword. Stand on it and you ride it down. Floating islands and most cave roofs have nothing under them to begin with, so the first hit cracks them and the second brings them down. The violet band is tougher, and blue rock never breaks.

**It's never the same.** Each round grows a new canyon from a six-digit seed, in one of six shapes: **The Mesa**, **The Cut**, **The Arch**, **Pillars**, **Sky Isles** or **The Cavern**. Each has a tall, straight wall or two to hold on to and jump off, and once the canyon has rolled over they're floors. The same shape never comes up twice in a row, and about three maps in ten are at night, lit by the neon that runs through their rock. Swords light up whatever is near them.

## Getting everybody in

**Setup:** Click **PLAY** or press **Enter / pad Start**. The big glowing button takes you through **Pick a Game** and **Fighters** into the match. **Esc / pad Back** steps back without losing your choices.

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

The Windows preset is `%APPDATA%\BroFuNightShift\house-rules.cfg`. If the game can't read it, you can still change modes and play with defaults. Only saving in Settings replaces the rejected file. If saving fails, your draft stays open for retry or cancel. Controls are kept apart beside it, in `sword-controls.cfg`. While a match is paused only **Sound** and **Controls** open, so nothing you save there can change the rules of the match. A damaged controls entry is dropped on its own, an action left with nothing bound takes its defaults, and the game says so; an unreadable controls file loads the defaults without touching your other settings.

**Rules** starts with what changes the most. **Tilt World** says how often the canyon falls onto its back by itself, so that you fight in 2.5D: never, sometimes (default), in every round or always, from the start of each round. **Restless Canyon** lets it turn by itself. **First Cut Disarms** is off, so one cut is the end, sword or no sword. Switched on, the first one only takes your sword. **Match Length** says how many rounds win a match of Last Man Standing: four, seven (default) or ten. **Comeback Shield** says how many rounds behind the leader you have to be to start with a shield: two, three (default) or four. It can be off, too. **Revive** says how many seconds you have to stand on your partner to bring them back in teams: one (default), two or three. Switched off, whoever is out stays out. Below that you set how long you're out, how long a map with a clock takes, the feel of a dash (Glide slides on a little after it, Classic stops dead) and whether it goes any way or only sideways.

**Power-ups** has a switch for each of the eight that go on your sword and, below them, for each card that turns the canyon. Every row says what it does and shows it. Only the ones that are on come up. The first row switches all of them.

**Terrain** starts with **Map Size**. **Wide** (default) is 1,136 x 640 world pixels, with room for four. **Compact** is 768 x 432 and draws fighters half as big again. Both keep the whole map on screen. **Dynamic Camera**, on by default, slides the picture sideways after the fight, even past the edge where the map wraps round. While the canyon lies on its back, it goes up and down as well if one or two people are at the controls. If you're the only one there, it never loses you. It also jolts the picture when a BLAST goes off, a lot of rock lands or the canyon comes down on its back. Turn it off and the picture never moves. **Time of Day** keeps most maps in daylight, or pins them all to day or night.

The page also turns each kind of toy on or off: lifts, glass bridges, launch pads and doors. They're all on by default, but no map gets more than one kind, so there's less to keep track of. The map seed picks from the kinds left on that fit, and about one map in six has none. Leave just one kind on, and it's on every map with room for it. Turning one off never moves the rock. Glass sheds shards from both ends. The full white edge holds until the gold strip runs out, then the pane drops away and later returns. The down arrow on a purple door means **Drop**, even upside down. It sends you to the other door; move clear before reusing. Only fighters go through, not flying swords. **Falling Rock**, on by default, brings down any rock that's cut loose, floating islands and cave roofs included. Turn it off and it all stays up. **Still Scenery** freezes the background and stops the jolts, but not the lift.

**Sound** sets how loud **Music** and **Effects** are, each from off to 10. You hear the change as you make it. **Rumble** sets how hard controllers shake, and yours shakes as you change it. A controller shakes only for its own player: hardest when you go down, less when you lose your sword or knock someone out, and lightly for each slash. In a browser, rumble needs Chrome, Edge or Safari. Firefox has none.

**The band plays the fight.** While you wait for GO! it sounds as if it were behind a door, and at GO! the door flies open. The song doesn't start over with every round, it plays on. When the picture stands still for a kill, the music stutters for exactly as long and drops back in on the beat. The tune hits every GO! with its first note, whether it's its turn or not. The rest of it comes and goes, but it stays for the last seconds and the last two standing, and then everybody in the band joins in. Whoever wins gets it as a fanfare. The music comes in four versions until one of them is picked: [`?music=ac`](https://ofekw.github.io/bro-fu/?music=ac), which you also get without asking, [`?music=a`](https://ofekw.github.io/bro-fu/?music=a), [`?music=b`](https://ofekw.github.io/bro-fu/?music=b) and [`?music=c`](https://ofekw.github.io/bro-fu/?music=c).

**Launch pads:** Tap **Jump** on the yellow chevrons and keep your hands off the stick. The pad throws you the way they lean, onto level ground across the map, in any gravity. Steer whenever you like to take over, and you still have your air jump.

**Controls** rebinds Move Left, Move Right, Jump, Drop, Slash, Dash and Throw. Each player, P1 to P4, keeps their own layout with three slots per action for keyboard and mouse and three for a gamepad, used by whatever device sits in that seat. The editor opens on your own seat. Opening it before you join borrows an empty seat, which stays yours if you save new buttons. It never takes over a CPU; join with **F / pad A** for that. In the lobby, **Left / Right** or a click on the arrows beside the player's number shows another player. A team shuffle carries each layout with its player and saves at once. Press **Space / pad Y** to enter edit mode, pick a slot with the arrows or D-pad, then press **Enter / A** and the new key, mouse button, pad button or trigger. Each press fills one slot, so give an action a second input by binding its next slot. **Esc / pad Back** (View, Create or minus on other pads) cancels a capture and leaves the slot as it was; every other button except Start and Guide, B included, can be bound. With the mouse, click a slot, then press a key, click the same slot for the left button or use any other mouse button; click anywhere else to back out. An input drives one action at a time, so binding it again moves it. Binding a fixed menu key or button warns you about its menu job, such as G also leaving in menus. A mouse wheel bound to Jump gives only a short hop, because a wheel notch presses and releases at once. Key names follow your keyboard layout on Windows. In the browser they show the physical positions on a US QWERTY keyboard. **R / X**, Backspace or right-click clears a slot. **Esc / B** leaves edit mode and **pad Start** saves straight from it. **R / X twice** outside edit mode restores the default controls for the player shown, without touching other players or pages. **Sticks**, the row at the bottom, swaps the two: click it, or press **Space / pad Y** on it, and the right stick moves while the left one aims. Once more puts them back. Menu commands stay put so a rebind can't lock you out: A/D, D-pad and the left stick select, F and pad A/X join, G and pad B leave, and Esc, Enter, F11, M, Start, Back and Guide can't be bound.

## Reproducible playtests

From the repository root in PowerShell, point `$godot` at the Godot 4.8 console executable. These runs load `game\main.tscn`, send ordinary viewport input events and advance the same 60 Hz game tick as the release. The driver does not supply replacement combat, scores or CPU logic. No editor or asset import is needed. Each headless process can run independently without desktop focus. Give concurrent processes separate `--log-file` paths if saving engine logs.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=cpu,cpu,cpu,cpu
& $godot --headless --path . --script .\tests\drive.gd -- --seed=424242 --seats=person,person,cpu,cpu --detail
& $godot --headless --path . --script .\tests\drive.gd -- --seed=2 --seats=person,cpu --kits=HOOK+BLAST,GIANT --seconds=38
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --seats=cpu,cpu,cpu --rules=tilt:1
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=pay --seats=cpu,cpu,cpu
```

Use two to four comma-separated seats. `cpu` uses the shipping CPU, including objective play, and plays as well as the rule `skill` says. `late` is the same CPU with hands 0.2 seconds behind its eyes. `person` has those hands too, but it's used to them: it aims for where everyone will be by then, and times its slashes for it, a little off now and then, like people do. Both of them always think like CRACKED, and CHILLER goes easy on them, as it does on people. `pilot` is the CPU at a person's controls, for whatever the screen only shows to people, and so that the camera follows it. `guest` is `person` at a person's controls: take that one to see what people see. `idle` stands still. The default simulates separate pads. `--mixed` uses keyboard and mouse for P1 unless that seat is a CPU.

Runs ignore local settings. Override `game\rules.gd` options with `--rules=tilt:1,skill:2`. `solo:true` gives each of four players a side of their own, and `respawn:2` brings people back after two seconds and `seconds:15` ends a map after fifteen, in the modes with a clock. `disarms:true` plays the game where the first cut only takes your sword, like `?onecut=0` at the end of the address, and with `arc:false` swords fly straight the way they used to, like `?throw=flat`. `skill:0`, `1` or `2` makes computer players CHILLER, TRY-HARD or CRACKED. TRY-HARD is the default, and CRACKED is how they played before there were levels. `tilt:0` stops the canyon from falling onto its back, and no card does it either. With `tilt:1` it always lies on it. `restless:false` keeps it from turning by itself, and with `all_turns:true` every prize turns it. `swing:1`, `swing:2` and `swing:3` are `?swing=combo`, `?swing=beam` and `?swing=steady`, and `flip:1` and `flip:2` are `?flip=up` and `?flip=over`. The `perks` bit mask says which power-ups can come up, in the order above and then TILT, ROLL, SWING and FLIP, and `--kits=HOOK+BLAST,,GIANT` gives some to P1 and P3 right away. On the page, `?perk=hook` brings up nothing else, and `?perk=hook&perk=bounce` those two.

For precise inputs, `tape` changes its held buttons at each `--moves=frame:seat:buttons` entry. Frames and seats start at 1. `L R J F D S B` mean left, right, jump, slash, dash, drop and throw; an empty button field releases everything. `--aim=frame:seat:x:y` sets an absolute 1280 by 720 mouse position for mixed P1, or right-stick components from -1 to 1 for a pad, which only aim a throw. --steer=frame:seat:x:y pushes a pad's left stick, to run and to slash that way. Positive Y points down. Example: slash diagonally across the arena with P1 and straight up with P2 on the first playable tick.

```powershell
& $godot --headless --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=tape,tape,idle,idle --mixed --aim=69:1:942:266 --steer=69:2:0:-1 --moves=69:1:F,69:2:F,70:1:,70:2: --seconds=3 --detail
```

To compare how two versions feel, give both the same presses. `--record=FILE` writes down what everyone does on each tick, and `--replay=FILE` does it again, on this version or on another one with its own `--path`. Give it the same seed, seats and rules. Both play alike until the first press that leads to something else, and that's the moment to look at. For pictures of it, add `--drive=--replay=FILE` to `tools\capture.py`.

Output is a stream of JSON lines after Godot's startup banner. `frame` is absolute; `in_map` starts at GO. Without `--detail` it only tells who was knocked out, who won each round and what the points are. With it, there's a line for everything that happens, every step of a fight and every jump: `slash`, `touch` (it gets to somebody, who can still slash back: `kills` says whether it's their end if they don't), `disarm` (a sword is knocked out of a hand), `throw`, `stick` (it stays in the rock), `recall` (it flies back to its owner), `fetch`, `parry` (a flying one is sent back), `clash` (two blades or two fists meet), `snuff` (someone's sword goes out because of too many slashes) and `relight` (it's back), `absorb` (a dash goes through one), `knock` (a punch), `stomp` (a jump on a head), `boop` (falling rock comes down on someone), `prize` (a power-up comes up), `perk` (someone gets it), `sudden` (sudden death starts), `boing` (a wall throws someone back, or they bounce off a partner's head), `tumble` (someone falls into a pit), `kip` (they spring straight out of it again) and `pit` (a sword that blows up opens one). An `omen` warns that the canyon is about to turn, and after the `world`, `turned` marks the moment the rock stops and play goes on. So it does when the canyon has fallen onto its back; the `bang` before that is it hitting the ground. `teeth` comes a second before the `spikes` do, and `crack` is a landing on a pane that drops with `glass`. A `split` is an island or a cave roof cracking, and the next hit brings it down. A piece of rock is `loose` while it shakes; then it's a `fall`, a `crash` when it lands, a `grind` for each tick it wears away and a `crumble` as the last of it goes. `how` says what did the damage: a `slash`, a flying `sword`, the `blast` of one that blows up, a `stomp`, or the `walls`, which are nobody's. In the mode with the golden sword, `pay`, `point` includes running totals, and `carry` and `drop` say who has it. `summary` reports scores, counters and whether the series finished within `--seconds` (default 300, max 900). A timed sample isn't a match win. `--stats` adds a line of totals for `tools\measure.py`. `--set=stage_night:1` changes a variable on `Main` before the game starts, here to make it night. Re-run the same inputs with graphics and an absolute path to a JPEG or PNG for a real viewport capture. Omit `--frame` to capture the first KO. Headless mode has no framebuffer.

`python tools\tale.py LOG` tells such a log in plain words, a line for everything that happens, for testers who can't watch the match. Numbers after it pick rounds, as in `LOG 1 3`.

```powershell
& $godot --audio-driver Dummy --path . --script .\tests\drive.gd -- --seed=108 --mode=slayer --seats=cpu,cpu,cpu,cpu --frame=230 "--capture=$PWD\action.jpg"
```

To see how much the sword power-ups are worth, let four computer players fight thousands of rounds with random ones. It lists how often each set of three wins, where an average one wins a quarter, and how long a round takes. The same seeds play the same rounds.

```powershell
$env:GODOT = $godot
python tools\odds.py C:\shots\odds
python tools\odds.py C:\shots\lead --carry=0,0,0,3
python tools\odds.py C:\shots\one --only=GIANT+TWIN+HOOK --rounds=1000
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
python tools\capture.py C:\shots\tour --seed=108,204 --light=day,night --camera=follow,still --at=go:1+30,busy,ko:1+4,4.5s
```

`--at` takes ticks (`240`), times (`4.5s`) and events from the driver: `ko` is the first KO, `ko:3` the third, `ko:last-30` half a second before the last, `jump:1@2` P2's first jump, and `busy` the moment with the most swords in the air. `--rev` captures another commit without touching your checkout. `--like` repeats another set's match, moments and layout with a new look or new rules. `--help` lists the rest.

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

To check readability before asking a judge, score how far each fighter and each sword nobody holds stands out in a set's stills:

```powershell
python tools\standout.py C:\shots\before C:\shots\after --sheet=C:\shots\cuts.jpg
```

A score counts the other places in the picture that catch the eye at least as much, so lower is better. It picked the same winner as the blind judges in all five comparisons it was checked against. It also names the pictures where someone is hardest to find, and `--sheet` saves cut-outs of every fighter, easiest first.

Before you change what anything looks like, find out whether four people on a couch can still follow the fight. The couch test finds the busiest moments of two dozen matches, draws them from your working tree and from the version of `main` you started from, and ends with PASSES or DOES NOT PASS:

```powershell
python tools\clutter.py gate C:\shots\gate
```

It gives you the eyes of each player in turn: sharp on their own fighter, and more and more blurred away from there. FOUND is how many of the others, and of the swords that lie about, somebody still finds that way. In the same moments, that comes within 3 points of what four blind judges find. LOUD is how much of whatever catches the eye belongs to the fight. `gate.jpg` shows where your version did worst, next to the old one. Add `--rules=tilt:1` for Tilt World. If your change makes the fights themselves go differently, it says so, and then only big differences count. It needs numpy and Pillow, and it draws for a quarter of an hour, so it's best run on GitHub.

To find out more, use its parts. `draw OUT` makes one set, `--like=OLD` the same moments as in another, and `show OLD NEW` compares them. `--each` leaves one thing after another out of the picture, to see what hides people the most, and `--hide=score,sun` tries out a picture without some of them. `pack` turns the pictures into questions for a judge, such as who knocked out whom, and `mark` marks the answers.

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

`run` plays 30 matches of four CPU players without drawing them, which takes about a minute. On a computer with nothing else to do, `--jobs=4` plays four at a time. `show` puts batches side by side: the pace, how long people sit out, what causes KOs, how crowded it gets and how close matches are. Brackets show where a repeat with other seeds would land nine times out of ten, and a star marks a clear difference from the first column. `--by=mode` or `--by=players` splits a batch, and `--events` counts everything the game announces, so a new mechanic shows up by itself. To see how often quicker reactions win, pit `cpu` against `late`: `--seats=cpu,late --seats=late,cpu`. `person` is closer to a real one, so it tells how hard a level is: `--seats=person,cpu --seats=cpu,person --rules=skill:0`. CPU players aren't people, so trust the differences more than the figures.

`python tools\tweak.py sword.REST=0.4 fighter.TREAD=420.0` puts other numbers into `game\sword.gd` and `game\fighter.gd`, to measure one version after another in a single job. `habits.late=[18,9,0]` changes a line of the table in `game\habits.gd` that says how CHILLER, TRY-HARD and CRACKED fight, and `drive.TIMING=0.12` makes a `person` worse at timing a slash. `git checkout -- game tests` takes them back, along with everything else you haven't committed there.

## Build and check

### GitHub Pages

Set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**. Check the site's visibility before publishing: Pages can be public even when the repository is private. Every push to `main` runs **Publish web game**. To republish, run that workflow manually on `main`.

The game with guns that this one grew out of stays [at `/guns/`](https://ofekw.github.io/bro-fu/guns/) the way it was on its last day, and `?guns=1` leads there. The workflow exports it once from the tag `gun-game` and then keeps it in a cache. Both games are at one address, so `.github/guns.js` gives the old one a store of its own in the browser. Neither can overwrite the other's settings and controls.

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
foreach ($suite in 'ground','terrain','outline','rockfall','routes','turn','tilt','slopes','bindings','controls','movement','arenas','series','swords','throws','perks','crew','sound','game') {
    & $godot --headless --path . --script ".\tests\$suite.gd"
    if ($LASTEXITCODE) { throw "$suite failed" }
}
# The HUD suite reads the picture and needs a display.
& $godot --audio-driver Dummy --path . --script .\tests\hud.gd
if ($LASTEXITCODE) { throw "HUD failed" }
```
