// Everything at once: the hero's trumpets and guitars over the chopped church and its bass.
import { CHORDS } from "../theme.mjs";
import { KNIFE } from "../sketches/grind.mjs";
import grind, { ENDING } from "./grind.mjs";
import hero, { strum } from "./hero.mjs";

/** The guitars hit what the knife leaves: whole chords on its loud cuts, and one muted string where it stutters. */
const guitars = CHORDS.flatMap(({ bass }, bar) => {
  const cuts = (KNIFE[bar] ?? ENDING).replaceAll("X", "S").replaceAll("t", "m").replaceAll(/[xb]/g, "."); // Its own m, the middle of a chord, stays a muted string as well.
  return strum(cuts, bar * 4, bar === 7 ? bass - 12 : bass, { 1: 50, 4: 52 }[bar] ?? bass, 0.75);
});

const { drums, dirt, pieces } = grind.parts, { march, trumpets, french, seconds, horns, twins, choir, shouts } = hero.parts;
const at = (part, level, changes) => ({ ...part, level, ...changes });

export default {
  ...grind, title: "Anthem", hall: { seconds: 2.3, size: 1.2, dark: 4900, low: 190, before: 0.019 }, echo: hero.echo,
  layers: { band: ["drums", "march", "dirt", "pieces", "guitars"], tune: ["trumpets", "french", "seconds", "horns"], close: ["twins", "choir", "shouts"] },
  parts: {
    drums, dirt, pieces, march: at(march, -25), guitars: at(hero.parts.guitars, -19, { notes: guitars }),
    trumpets: at(trumpets, -13.5), french: at(french, -17.5), seconds: at(seconds, -18.5), horns: at(horns, -18),
    twins: at(twins, -14), choir: at(choir, -15), shouts: at(shouts, -15),
  },
};
