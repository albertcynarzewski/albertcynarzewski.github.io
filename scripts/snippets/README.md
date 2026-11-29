# Code samples (private)

Drop your best script here, named after the project slug:

- `every-second-you-get-older.lua`
- `shiba-no-tsuri.cs`
- `cats-vs-dogs.cs`
- `long-neck-testing.lua`

Everything in this folder except this README is git-ignored, so the full script never goes to GitHub.
Run `node scripts/build.mjs` and the project page gets the start of the file, fading out: about 60% of a short script, less for long ones (73 lines shows 44, 113 shows 63, 400 shows 100).

To start somewhere other than the top, set `codeFrom` on the project in `scripts/content.mjs`
to the text of the line to begin at (e.g. `codeFrom: "-- Load data and open the save for this server."`).
The page then says "lines 187–288 of 419" instead of "first … lines".
