// The repository root: the first folder, walking up from the working
// directory, that holds both data/ and expected/. Samples pass it to
// BioLang.create({ cwd }) so data/... paths work from the root or from
// inside javascript/.
import { existsSync } from "node:fs";
import { dirname, join, resolve } from "node:path";

export function root() {
  let dir = resolve(process.cwd());
  for (;;) {
    if (existsSync(join(dir, "data")) && existsSync(join(dir, "expected"))) return dir;
    const parent = dirname(dir);
    if (parent === dir) throw new Error("run from inside the biolang-samples repository");
    dir = parent;
  }
}
