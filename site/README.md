# The samples site

A site to read this repository: every file as it is in git, with its code
coloured, and each sample in all its languages on one page.

```
npm install --prefix site
node site/build.mjs out/site      # then serve out/site
node --test site/test.mjs
```

Nothing is listed by hand. Files come from git (a new file has to be added to
git before it shows), samples from `catalogue/`, outputs from `expected/`.
`design/` is the shared BioLang design, copied; do not edit it here.
