# redlambert/orre-launcher-nx: handoff

## Why this fork
- Upstream's (Gabantax/orre-launcher-nx) Switch release goes to a black screen on Alec's Switch: both games, from the
  Orre Launcher, title mode, handheld. Each game's log ends at `[sms_gx] GL thread running`: no shader screen, no
  first frame. Upstream has no Switch build on GitHub Actions, so this fork adds one to change and build the port itself
- Alec uploads changes through GitHub's web uploader; Actions builds; he unzips the SD card artifact onto the SD card

## Build 1 (this zip)
- `.github/workflows/switch.yml`: runs `switch-port/setup.sh all` (Colosseum), then `COLO_GAME=xd ./setup.sh all`
  (XD, then the Orre Launcher), in podman on ubuntu-24.04. Mesa is cached between runs. Artifacts:
  `orre-launcher-sd-N` (switch/orre-launcher/ with the 3 NROs, bindings.txt, shader-keys-seed.bin; no settings.txt,
  so his own stay) and `elf-files-N` (all .elf under both builds' build/ folders). Untested: the first run is its test
- `switch-port/port/src/host/horizon.c` and `switch-port/port-xd/src/host/horizon.c` (identical): a startup watchdog.
  If the game's first retrace wait (patch 37's hook, colo_profile_game_thread) hasn't come 20, 60 and 180 s after
  colo_horizon_init, a core 2 thread pauses every known thread (the start's own, every threadCreate, the GL/GX
  threads by name) 20 times over a second and logs its commonest pc plus the lr and frame chain:
  `startup watchdog: ...` then `  <thread>: same place X of Y looks (Z places): game:<addr> < host:+<off> < ...`.
  game: addresses are in build/link/game.elf; host: offsets are from colo_profile_anchor in the game's own .elf.
  Off with COLO_STARTUP_WATCHDOG=0 in settings.txt. Stopped in colo_horizon_release. Logs `first frame N s after
  the start` once the game gets there
- Upstream had no commits to switch-port/ since its 2026-12-08 "init release" when this fork started (2026-12-10)

## Next
- Symbolize the watchdog lines with the elf-files artifact (llvm-symbolizer / addr2line on game.elf and the host
  .elf, host offset + the anchor's address from `nm`), then build the fix
