// Patterns that are not written out in a sequence: a binding site, the states
// behind a series, and which letters of related proteins belong together.

import { BioLang } from "biolang";
import { fixed } from "../lib/format.mjs";

const bl = await BioLang.create();

// A site is known from six examples; where else does it look like that?
const sites = ["TATAAT", "TATGAT", "TACAAT", "TATACT", "GATAAT", "TAAAAT"];
const profile = bl.pwm(sites);
for (const hit of bl.pwmScan("GCTATAATGCGTACGATAATCCTACTATAGTT", profile, 2.0)) {
  console.log(`site at ${hit.pos + 1} score ${fixed(hit.score, 4)}`);
}

// A casino changes between a fair die and a loaded one (Durbin et al. 1998).
const die = (other, six) => ({ 1: other, 2: other, 3: other, 4: other, 5: other, 6: six });
const casino = {
  states: ["fair", "loaded"],
  symbols: ["1", "2", "3", "4", "5", "6"],
  initial: { fair: 0.5, loaded: 0.5 },
  transition: { fair: { fair: 0.95, loaded: 0.05 }, loaded: { fair: 0.1, loaded: 0.9 } },
  emission: { fair: die(1 / 6, 1 / 6), loaded: die(0.1, 0.5) },
};
const rolls = "315116246446644245311321631164152133625144543631656626566666"
  + "651166453132651245636664631636663162326455236266666625151631";
console.log(`rolls ${rolls}`);
console.log(`state ${bl.viterbi(rolls, casino).map((state) => state[0].toUpperCase()).join("")}`);

// The same dice learnt from the rolls, in five rounds.
const { emission, transition } = bl.hmmBaumWelch(rolls, casino, 5);
console.log(`a six from the loaded die ${fixed(emission.loaded[6], 4)}, from the fair one ${fixed(emission.fair[6], 4)}`);
console.log(`stays loaded ${fixed(transition.loaded.loaded, 4)}, stays fair ${fixed(transition.fair.fair, 4)}`);

// The first 30 letters of haemoglobin alpha in four versions, two of them a letter short.
const family = ["MVLSPADKTNVKAAWGKVGAHAGEYGAEAL", "MVLSGEDKSNIKAAWGKIGGHGAEYGAEAL",
  "MVLSAADKTNVKAAWSKVGGHAGEYGEAL", "MVLSANDKSNVKAAWGKVGNHAGEYGEAL"];
for (const row of bl.msa(family).sequences) console.log(String(row));
