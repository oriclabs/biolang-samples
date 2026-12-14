# Plain BioLang

Each sample as one BioLang script, run with the `bl` command.

## Install

Install `bl` 1.9.1 by following https://biolang.dev, or by downloading it from the
GitHub release. Check the installed version with:

```
bl --version
```

## Run

From the repository root, because the scripts read `data/` relative to it:

```
bl run bl/sequences/basics.bl
BL=bl ./run-all.sh --impl bl
```

Files a script writes (FASTA, SVG plots) go to `out/bl/<area>/`.

Each script prints exactly the reference output in `expected/`. The
exceptions are the samples marked as known mismatches in their catalogue
entries, where BioLang's answer is currently wrong. Those scripts still
use the natural BioLang code, and the catalogue says what differs.
