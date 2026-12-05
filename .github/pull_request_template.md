## What and why


## Proof (see CLAUDE.md, "Every feature and bugfix ships with a scenario")

- **Scenarios added or changed** (`tests/scenarios_test.lua`):
- **Red before:** failed on `vX.Y.Z` / on `main` with:
- **Mutant caught:** reverting ___ turns ___ red
- [ ] `luajit tests/core_test.lua`, `luajit tests/smoke_test.lua` and `luajit tests/scenarios_test.lua` pass
- [ ] Game behaviour nobody has seen on Forever is tested both ways
- [ ] Sync or wire-format change: mixed-version block in `smoke_test.lua` extended (or n/a)
- [ ] `VERSION` raised if `addon/` changed

## Tried in-game?

Not yet / yes: what was checked.
