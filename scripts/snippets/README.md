# Code samples (private)

Drop your best script here, named after the project slug:

- `every-second-you-get-older.lua`
- `shiba-no-tsuri.cs`
- `cats-vs-dogs.cs`
- `long-neck-testing.lua`

Everything in this folder except this README is git-ignored, so the full script never goes to GitHub.
Run `node scripts/build.mjs` and the project page gets the start of the file, fading out: about 60% of a short script, less for long ones (73 lines shows 44, 113 shows 63, 400 shows 100).

To show the most interesting sections instead of the top, set `codeParts` on the project in
`scripts/content.mjs` to 1-based, inclusive line ranges, e.g. `codeParts: [[187, 241], [334, 372]]`.
Parts are joined with a `-- …` line and the page says "lines 187–241, 334–372 of 419".
Together they must fit the same line budget, or the build stops with an error.
If you edit a script, check its line numbers still point at the right code.
