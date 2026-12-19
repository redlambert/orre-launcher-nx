# orre-launcher-nx: Pokémon models setting on the Switch (v3)

Fork: redlambert/orre-launcher-nx, made against upstream Gabantax/orre-launcher-nx f93d4da (Dec 18 2026, "hotfix multiplayer"). Upload only after the fork is synced with upstream. v1 was made against the old code and must not be uploaded

## Goal
An on/off for the 3DS Pokémon models in the Switch launcher, like the PC launcher's Pokémon models rows, that also covers every setting that brings in Pokémon needing those models (randomizer, More Shadow Pokémon, online co-op and battles)

## What changed
- `switch-port/launcher/switch.json`: two new rows on the Later generations tab, group "Pokémon models", each 3DS / Substitute doll
  - Generation 4 Pokémon: greyed out unless Generation 4 Pokémon is on (enabledWhen)
  - Generation 5 to 7 Pokémon: greyed out unless Generation 5 and 6 or Generation 7 Pokémon is on (enabledWhen on Generation 5 and 6, plus a special case in launcher.c dep_on for Generation 7)
- `switch-port/launcher/gen.js`: Switch-only rows can have `feature` (left out for a game without that launcher feature)
- `switch-port/launcher/src/host/launcher.c`
  - `generations_file` picks `<name>-3ds.bin`, `-3ds4.bin` or `-3ds567.bin` from the rows, falls back to the plain file (logged) when that file isn't on the SD card
  - `COLO_MEGA_EFFECT` (mega-evolution.bin) is passed only when the file played has the models (a -3ds file, or the old plain rules7-pokemon4-pokemon6-pokemon7.bin from before these rows)
  - writes `COLO_SWITCH_MODELS4` and `COLO_SWITCH_MODELS_LATER` to launcher.env
  - `dep_on` and `change_row`: the Generation 5 to 7 row's two-parent case and its message
- `switch-port/launcher/src/host/net/swonline.c`: a co-op guest started again with the host's Generation 4 uses that file's `-3ds` copy when the player's Generation 4 row is 3DS (`coop_models_file`); only made with `--only rules4-pokemon4.bin --models`
- `switch-port/sd-extras.js`: with `--models`, the `--only` combination is made without models (plus its -relearner copy) and with each models choice: `-3ds`, `-3ds4`, `-3ds567`
- `switch-port/README.md`: step 5 under Generation 7 with the 3DS models

## How the other settings are covered
Every later-generation Pokémon the game has comes from the one generations file the launcher passes (COLO_POKEMON_PACKS): the randomizer's later generations and online battles read it, and More Shadow Pokémon turns trainers' existing team members into Shadow Pokémon (per the PC launcher's story-edits.js runTeams notes), so it follows whatever species that file gives. Co-op guests switch files in the game (swonline.c), handled separately above.

## User's setup (Dec 19 2026)
- Later generations: battle rules on; Generation 4, 5 and 6, 7 Pokémon rows off; randomizer off; More Shadow Pokémon on
- With that, the game plays a rules-only file with no Pokémon models, and sd-extras.js doesn't need running again

## Not verified
- Not built: gen.js needs the pinned PC port (git.softwareauralabs.com, unreachable from Claude's workspace); only node --check on the JS
- Not run on a console
- The game code that picks More Shadow Pokémon's trainers and slots wasn't readable

## Not done
- The PC's "The game's own Pokémon" row and the Battle Revolution choices: sd-extras.js makes neither
- No changelog.json line: upstream's Switch commits don't add one either

v3 has the same code as v2, packed so the zip's contents upload straight to the repo root.
