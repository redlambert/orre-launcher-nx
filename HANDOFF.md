# orre-launcher-nx: SD card extras from one command (v6)

Fork: redlambert/orre-launcher-nx, made against main 95c92c7 (Dec 19 2026: upstream f93d4da plus the Pokémon models setting, v3)

## Goal
Make the Switch SD card's extras (later generations with the 3DS models from the PC launcher, story and team data, heroes' models, walks, language packs) on his Windows PC with one command that updates his local copy of the repo from GitHub and runs from it, output as one zip in Downloads for the SD card

## What changed
- `switch-port/make-sd-extras.ps1` (new): run as `irm https://raw.githubusercontent.com/redlambert/orre-launcher-nx/main/switch-port/make-sd-extras.ps1 | iex`
  1. installs Node.js LTS with winget if missing
  2. his local copy is D:\orre-launcher-nx-main ($env:ORRE_REPO overrides); downloads main as a zip and writes every file over the local copy with robocopy /E (files not in main, like switch-port\work, are kept), plus the pinned game's host/colo.h and host/packcries.c (the file size limit and Mega cries check that ./setup.sh fetch would give)
  3. finds the PC launcher's data folder: %APPDATA%\colosseum-launcher or \Colosseum Launcher, else a Colosseum-Launcher-Portable folder under D:\orre-launcher
  4. finds the discs from every .iso/.gcm path in its preferences.json, else switch\orre-launcher\colosseum and \pokemon-xd on the SD card, checked by disc ID (GC6E01 revision 0, GXXE01); $env:ORRE_COLOSSEUM_ISO / $env:ORRE_XD_ISO override
  5. passes --models, --walks, --story, --online from that data folder
  6. runs sd-extras.js into %TEMP%, then zips switch\... into Downloads\orre-sd-extras_<mmmdd_hhmm>.zip with a progress bar and time left, then removes the temporary folder
- `switch-port/sd-extras.js`: progress bar with time left for the later generations (the long part); the whole job is listed first so the bar knows its total; model files weigh 25 of a plain file's 2 (a guess the time left corrects as it goes)
- `switch-port/README.md`: the command, in "Generation 7 with the 3DS models and Mega Evolution"

## User's setup (Dec 19 2026)
- Local copy of orre-launcher-nx: D:\orre-launcher-nx-main (Dec 19 2026: not up to date until this script runs); PC Orre Launcher installed at D:\orre-launcher\Colosseum Launcher
- Wants commands that update the local repo, not a temporary download
- Dec 10 2026 his Colosseum disc was on the SD card: D:\switch\orre-launcher\colosseum\Pokemon Colosseum (USA).iso
- Made the 3DS models in the PC launcher with Claude's help in an earlier chat; the script reads them from the PC launcher's data folder (usum-models\models)
- Wants the later-gen Pokémon and 3DS models from his PC launcher on the Switch

## Not verified
- make-sd-extras.ps1 not run or parsed anywhere (no PowerShell in Claude's workspace; installing one there was blocked)
- sd-extras.js generations loop and progress bar run in Claude's workspace with stubbed disc tables (no disc): files named and counted right, including the -3ds, -3ds4, -3ds567 files and mega-evolution.bin
- Whether git.softwareauralabs.com serves /raw/commit/<sha>/host/colo.h (Gitea-style); if not, the script says so and sd-extras.js makes the files with no size limit, as it does without work/
- Where the installed PC launcher at D:\orre-launcher keeps its data (installed: %APPDATA%; portable: next to the exe)
