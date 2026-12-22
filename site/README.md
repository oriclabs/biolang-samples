# The samples site

A site to read this repository's projects: every file as it is in git, with its
code coloured, each sample in all its languages on one page, and a download for
each project with the data it needs.

```
npm install --prefix site
node site/build.mjs out/site      # then serve out/site
node --test site/test.mjs
```

The projects are listed in `GROUPS` in `build.mjs`; other folders are on GitHub
only. The rest is found: files come from git (a new file has to be added to
git before it shows), samples from `catalogue/`, outputs from `expected/`.
`design/` is the shared BioLang design, copied; do not edit it here.
