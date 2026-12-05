# Guild Vendetta

A WoW: Forever addon. Nobody can run the game in CI, and in-game checks are rare and partial, so the tests are the only evidence a change works. A change without a test that proves it is unfinished.

## Every feature and bugfix ships with a scenario

A **scenario** is a fight (or login, sync, removal...) simulated end to end in `tests/scenarios_test.lua`: fresh guildmates on one guild channel, driven only by what the game hands the addon (events, unit API, death recap, chat and addon messages), with assertions on what **every** guildmate ends up with: event log, guild chat lines, the view (list, Revengers, Honor ranking).

1. **Write the scenario first**, before touching `addon/`. Drive the subject of the test only through game signals and the helpers in the scenario file (`fight`, `dies`, `ganked`, `rest`, `run`); call `ns.*` only to read results. A scenario that builds events by hand tests nothing the game does.
2. **See it red.** A bugfix's scenario reproduces the report and fails on the release the reporter ran: `luajit tests/scenarios_test.lua vX.Y.Z`. A feature's scenario fails because the feature is missing.
3. **Make it green**, then run all three suites: `core_test`, `smoke_test`, `scenarios_test`.
4. **Mutate.** Revert the line(s) that carry the change; at least one scenario must go red. If none does, the scenario is too weak: tighten it until the mutant is caught.
5. **Both branches of every unknown.** When the change depends on game behaviour nobody has observed on Forever (a message that may never fire, secret values, the order or second two signals arrive in), the scenario runs each way, as the honor-message variants do.

Sync or wire-format changes also extend the mixed-version block in `smoke_test.lua`, which runs the last release from its git tag next to the working tree.

## Harness gotchas

- Wait for quiet, never for a fixed number of ticks: fixed budgets broke twice when one more event made a catch-up longer.
- Fire due timers only (`runTimers(true)`); firing every timer sends 4-6 minute heartbeats early and leaks traffic into the next check.
- Clearing timers after login drops the pending view rebuild, and the view never updates.
- Simulate real timing: signals that arrive a second apart in-game must arrive a second apart in the test, or duplicate credits collapse into one event id and hide the bug.

## Pull requests

The PR body lists the scenarios added or changed, the release they were red on, and the mutant that turned them red (`.github/pull_request_template.md`).
