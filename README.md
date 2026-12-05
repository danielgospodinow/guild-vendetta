# Guild Vendetta

A **World of Warcraft: Forever** addon that keeps a guild-shared **vendetta list**: every enemy player who has killed you or one of your guildmates in world PvP. When someone on the list comes near you, the addon flashes your screen red, shows a raid-warning style message, and plays a warning sound.

**Download:** [CurseForge](https://www.curseforge.com/wow/addons/guild-vendetta-forever) or [GitHub releases](https://github.com/danielgospodinow/guild-vendetta/releases/latest) · **How it syncs without a server:** [A WoW Addon's Distributed Log Problem](https://medium.com/@danielgospodinow/a-wow-addons-distributed-log-problem-aeabb3ee44f3) on Medium

## Features

- **Automatic kill tracking.** When a guildmate dies to enemy players, the kill is recorded the moment it happens.
- **Every contributor counts.** Every enemy player in the victim's **death recap** (Blizzard's "what killed you" summary) is listed, and the killing blow is marked. The design wanted everyone from the last 60 seconds, but WoW: Forever blocks the combat log for addons, so the recap is the only source (see [Known limitations](#known-limitations)).
- **Score.** Each enemy has a score: **their kills on us vs. our kills on them** (`3-1`). The list is sorted by their kills, so the worst offender is #1.
- **Vendettas.** When guildies take down a listed enemy, every guildie who helped gets credit. This is a *successful vendetta*.
- **Your kills count too.** Every enemy player a guildie kills in world PvP is recorded and shared, listed enemy or not.
- **Guild chat announcements.** Short messages in visible guild chat: guildie deaths (*"Todor Zhivkoff was killed by Yasashii Hinghtclaw"*), our kills (*"Thrall Durotan killed Gankston Doe"*) and successful vendettas (*"Thrall Durotan vendetta killed Yasashii Hinghtclaw"*). A group kill is one message naming everyone credited. Announcements can be turned off in settings.
- **Revengers leaderboard.** A second tab ranks guildies by how many vendettas they've struck.
- **Honor ranking.** A third tab ranks guildies by world PvP over the last 14 days: honorable kills, revenges (vendettas) and deaths to enemy players.
- **14-day memory.** Kills older than 14 days drop off the list. An enemy with no kills in the last 14 days disappears. The revengers leaderboard keeps every vendetta forever.
- **Proximity alerts.** You get a red screen flash, a raid-warning message and a sound when a listed enemy is seen nearby. Each part can be turned off. The same enemy alerts at most once every 5 minutes by default.
- **Shared across the guild, live.** Every guildmate running the addon sees the same list, and updates arrive within about a second.
- **Removal with the X button.** Any guild member can remove an enemy, and the removal applies to the whole guild.
- **Blizzard-native look.** The addon uses Blizzard's own frame templates and class-colored names, and its settings live in the standard *Options → AddOns* panel.
- **No server, no setup.** Every guild automatically has its own private list.

### World PvP only

The addon **only tracks world PvP**. Deaths in **battlegrounds, arenas, and duels are ignored**, as are deaths inside any other instance. Tracking those would bury the real grudges in noise.

### What each entry holds

| Field | Example |
|---|---|
| Enemy's full two-part name, class, race | Gankston Doe, Rogue, Undead |
| Enemy level at the time of the kill | `60`, or `??` when the game hides it (enemy far above your level) |
| Killing blow / contributor | ★ Gankston Doe, Stabbz Roe |
| Guildmate killed, and their level | Thrall Durotan (52) |
| Where | Stranglethorn Vale, Booty Bay outskirts (x, y) |
| When | server time of death |

## Install

The addon is for the **WoW: Forever** client (interface `16001`). Its folder must end up as `Interface/AddOns/GuildVendetta` inside the `_forever_` game folder:

| OS | AddOns folder |
|---|---|
| macOS | `/Applications/World of Warcraft/_forever_/Interface/AddOns` |
| Windows | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns` |

### Option 1: download a release (players)

The easiest way is the [CurseForge page](https://www.curseforge.com/wow/addons/guild-vendetta-forever): install it with the CurseForge app, which also keeps it updated. To install by hand:

1. Open the [latest release](https://github.com/danielgospodinow/guild-vendetta/releases/latest) and download `GuildVendetta-<version>.zip`.
2. Unzip it into your AddOns folder. The zip holds just the `GuildVendetta` folder, so you end up with `AddOns/GuildVendetta/GuildVendetta.toc`.
3. Restart the game, or `/reload` if it's running.

**To update:** delete the old `GuildVendetta` folder and unzip the new release. Your list is kept, because it's stored in the `WTF` folder, not in the addon folder.

### Option 2: symlink a clone (developers)

This links the AddOns folder to a git clone, so `git pull` (or your own edits) shows up in-game after a `/reload`.

1. Clone the repo, for example `git clone https://github.com/danielgospodinow/guild-vendetta.git`.
2. From the clone's folder, create the link.

   macOS:
   ```bash
   ln -s "$PWD/addon/GuildVendetta" "/Applications/World of Warcraft/_forever_/Interface/AddOns/GuildVendetta"
   ```
   Windows, in a Command Prompt run as administrator:
   ```bat
   mklink /D "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GuildVendetta" "%CD%\addon\GuildVendetta"
   ```
3. Restart the game, or `/reload` if it's running.

**To uninstall:** delete the link only (`rm` on macOS, `rmdir` on Windows). The clone stays untouched.

### If it doesn't show up

At character select, open **AddOns** and make sure *Guild Vendetta* is ticked. If it's listed as out of date, tick **Load out of date AddOns**.

## Using the addon

Open the window with `/gv` or the minimap button. It has three tabs:

- **Vendetta list:** every enemy on the list, ranked by how many guildmates they've killed. Each row shows the enemy's score (their kills on us vs. our kills on them, for example `3-1`), their last known level, every guildmate they've killed, and where and when they last struck. Click a row to see that enemy's full history: each kill with its place, coordinates and attackers, and each time a guildmate took them down. The `[x]` on a row removes that enemy for the whole guild, after a confirmation.

  <img src="docs/screenshots/vendetta-list.webp" width="700" alt="The Vendetta list tab: enemies with their score, level, victims, zone and time of the last kill">

- **Revengers:** guildmates ranked by how many listed enemies they've helped take down.

  <img src="docs/screenshots/revengers.webp" width="700" alt="The Revengers tab: guildmates ranked by successful vendettas">

- **Honor ranking:** guildmates ranked by world PvP over the last 14 days. Each row shows their honorable kills, revenges (vendetta credits) and deaths to enemy players, plus the last enemy they killed and when.

The footer shows when the list last synced and from whom. **Settings** (also under *Options → AddOns*) turns the screen flash, warning message, sound and guild chat announcements on or off, and sets how often the same enemy can trigger an alert.

### Commands

| Command | What it does |
|---|---|
| `/gv` or `/vendetta` | Open or close the window |
| `/gv test` | Preview the alert (flash, message, sound) |
| `/gv sync` | Ask online guildmates for anything you're missing |
| `/gv status` | Show the guild, entry counts, whether the last death recap was readable, and how many honorable-kill messages were read this session |

## How it works

For a longer walkthrough of the design, see [A WoW Addon's Distributed Log Problem](https://medium.com/@danielgospodinow/a-wow-addons-distributed-log-problem-aeabb3ee44f3) on Medium.

### No server: the guild is the database

WoW addons **cannot access the internet**, because in-game Lua has no HTTP. So the list lives **inside the game, on every guildmate's PC**:

- Each player's copy is saved in the addon's *SavedVariables* file. WoW writes it on logout and `/reload`.
- The copies are kept in sync with **hidden guild addon messages**.

```mermaid
flowchart LR
    subgraph A["Thrall's PC"]
        A1[GuildVendetta addon] --- A2[(SavedVariables)]
    end
    subgraph B["Jaina's PC"]
        B1[GuildVendetta addon] --- B2[(SavedVariables)]
    end
    subgraph C["Rexxar's PC"]
        C1[GuildVendetta addon] --- C2[(SavedVariables)]
    end
    A1 <-- "hidden GUILD addon messages" --> B1
    B1 <-- "hidden GUILD addon messages" --> C1
    A1 <-- "hidden GUILD addon messages" --> C1
```

### Hidden guild messages

WoW gives addons their own message channel, `C_ChatInfo.SendAddonMessage(prefix, text, "GUILD")`. These messages:

- are delivered to **every guildmate who is online** at that moment,
- are **never shown in chat**, and only addons listening on the same prefix (`GVND`) receive them,
- are **not stored by the game**. Anyone offline simply doesn't get them, so each addon keeps its own copy of the list.

Deadly Boss Mods, RCLootCouncil and other big addons sync data the same way.

Messages are limited to 255 bytes and are throttled by the client, so large transfers are split and paced.

### The list is an event log

Like a Kafka topic, the list is an append-only log of events. The difference is that the log is copied onto every guildmate's PC instead of living on a central broker. There are four event types:

| Event | Meaning |
|---|---|
| `KILL` | One guildmate death: victim, all enemy contributors (killing blow marked), levels, zone, coordinates, time |
| `REMOVE` | "Hide this enemy's kills (and vendettas) up to time T", with who removed them |
| `VENDETTA` | "Guildie X helped take down listed enemy Y", with time and zone. One per guildie who helped |
| `PVP KILL` | "Guildie X killed enemy player Y", listed or not, with time and zone. One per guildie credited |

The list you see is **computed** from the log:

- An enemy shows up if they have at least one `KILL` from the last 14 days that is newer than their latest `REMOVE`.
- **Their score** counts those kills. **Our score** counts our kills on them since the latest `REMOVE`. Credits from several guildies within 60 seconds count as one kill.
- **Revengers** counts every `VENDETTA` credit per guildie, all-time.
- **Honor ranking** counts, per guildie over the last 14 days, their `PVP KILL`s (kills), `VENDETTA` credits (revenge) and `KILL`s where they were the victim (deaths).

Kills, removals and PvP kills older than 14 days are deleted. Vendettas are kept forever. Events never change once written, and merging two copies is just a union, so receiving the same event twice is harmless.

### Live updates: the death hook

The game fires an event the instant you die (`PLAYER_DEAD`). A second later the addon reads your **death recap**, builds the `KILL` event from the enemy players in it, and **broadcasts it immediately**, so online guildmates have it within about a second.

```mermaid
sequenceDiagram
    participant G as Gankston (enemy)
    participant T as Thrall's addon
    participant O as Online guildmates' addons
    G->>T: damage, damage, killing blow
    Note over T: PLAYER_DEAD fires<br/>world PvP? not a duel/BG/arena?
    T->>T: read death recap, build KILL<br/>append to own log
    T-->>O: hidden GUILD message: KILL
    O->>O: append to log, refresh list
    Note over O: Gankston now on everyone's list
```

### Our kills and vendettas

The game won't let addons read the combat log, so the addon can't see who damaged an enemy. In world PvP, a guildie is credited with a kill when either:

- **they fought them:** they had the enemy player targeted in combat within the last 60 seconds, then saw them dead (as their target or a nameplate);
- **the game says so:** the honorable-kill message (*"X dies (Honorable Kill: Rank). You gain N Honor."*), sent to everyone who earned an honorable kill. It only carries a name, so the addon fills in the enemy's character ID and class from players it recently saw as a target, mouseover or nameplate. Forever hasn't been seen sending it to addons yet, so the first signal must work on its own.

For each kill (once, even if both signals fire) the guildie:

- appends a `PVP KILL` event and broadcasts it, for any enemy;
- also appends a `VENDETTA` event if the enemy is on the list at that moment.

**One announcement per kill.** A second or two after a kill, each credited guildie's addon checks who was credited first (by time, then by name, so every addon agrees). Only that guildie posts, naming everyone credited: *"Thrall Durotan, Jaina Proudmoore vendetta killed Gankston Doe"* if it was a vendetta, otherwise *"... killed ..."*.

### Removal (the X button)

Clicking `[X]` appends a `REMOVE` event and broadcasts it, the same way as a kill:

- The enemy disappears from **every online guildmate's list immediately**. Offline guildmates pick it up at their next sync.
- Anyone who killed **alongside** the removed enemy keeps their kills on the list.
- If the removed enemy **kills a guildmate again**, they come back. A removal only clears kills up to the moment of removal, and **their score starts over** at `1-0`. The revengers leaderboard keeps its counts.
- `REMOVE` events are kept forever, so an old copy of the list can't bring a removed enemy back.

### Catching up: one check for login, reload and every few minutes

Every addon regularly checks whether its log matches the guild's. It does this **8 seconds after login or `/reload`, then every 4–6 minutes**, by broadcasting a **heartbeat**: one hash of its whole log. A guildmate whose hash matches stays silent, which is what happens almost every time. When hashes differ, the logs are reconciled with whoever is online right now, and only the missing events are sent:

1. **Heartbeat:** "my log hashes to X".
2. **Digest:** a guildmate whose hash differs answers with a summary of its log, unit by unit: "N events, hash X". A unit is one of the last 15 days, or a 30-day block for anything older. Old blocks only hold vendettas, so the summary stays about two messages long however old the guild is.
3. **Id-sets:** the out-of-date side compares unit by unit. For every unit it lacks or disagrees on, it lists a short fingerprint of each event it holds there (an empty list means "send me all of it"), all in one message.
4. **Events:** the other side sends exactly the events whose fingerprints are missing. If the list shows events *it* lacks, it answers with its own id-sets, and the first side sends those.

Guildmates with identical logs would give identical answers, so they **take turns**. For each request, every addon puts the guildmates it has heard from in the same order. The first answers after half a second, and each later place waits 2 seconds more. Normally only the first one sends anything, however many guildmates are online. If the first is AFK, the next one covers it 2 seconds later. All messages are broadcasts: the others stay quiet because they see the answer go by.

```mermaid
sequenceDiagram
    participant Y as You (just logged in)
    participant P as Online guildmates
    Y-->>P: heartbeat: hash of my log
    Note over P: hashes differ. The first in turn order answers
    P-->>Y: digest: per unit, count + hash
    Y-->>P: id-sets for the units I lack or disagree on
    P-->>Y: exactly the events I'm missing
    Note over Y,P: if I hold events they lack, they send their id-sets and I send those
```

The catch: **a sync can only come from guildmates who are online.** If a kill happened while you were offline and everyone who has it is offline too, you get it the next time you're online together with any one of them. The heartbeat also heals live messages missed while online, for example during a loading screen, within a few minutes. The more of the guild runs the addon, the faster everything spreads.

**Want to see the actual messages?** [docs/sync-examples.md](docs/sync-examples.md) walks through live kills, vendettas, removals, a brand-new and a returning player logging in while four guildmates are online, `/reload`, heartbeats and multi-part messages, with real captured traffic decoded field by field.

### Proximity alerts

The game has no "scan the area" feature, so "nearby" means the enemy has been **seen by your client** in one of these ways:

- their nameplate appears,
- you target or mouse over them.

That's roughly nameplate range.

```mermaid
flowchart LR
    S["Nameplate / target / mouseover"] --> M{On the list?<br/>not removed}
    M -- no --> X[ignore]
    M -- yes --> C{Alerted in the<br/>last 5 min?}
    C -- yes --> X
    C -- no --> F["Red screen flash + raid-warning message + sound"]
```

## Sync protocol reference

The exact rules, for anyone changing or reviewing the sync code (`addon/GuildVendetta/Sync.lua` and the digest functions in `Core.lua`). [docs/sync-examples.md](docs/sync-examples.md) shows each rule in real captured traffic.

### Starting point: the simple protocol, and what this one optimizes

The simplest correct design is this: everyone sends heartbeats, and any player who sees a log hash different from their own **sends all of their events**. Everyone keeps whatever is new to them. That guarantees a synchronized log in a single step, because after one round every online player holds the union of everyone's events.

This protocol keeps that guarantee and the same starting point (a heartbeat with one log hash), and adds two optimizations to cut traffic:

| Simple protocol | This protocol | Effect |
|---|---|---|
| Every player whose hash differs answers | **Turn order:** players with the same answer are sorted the same way, and only the first sends it. The rest see it on the channel and stay quiet | One answer per version of the log, however many guildmates are online |
| Each answer is the whole log | **Precise sending:** compare per-unit summaries, then fingerprints inside the units that differ, then send only the missing events | Traffic matches what's missing, not the size of the log |

With a 300-event log, a player who missed 2 events costs the simple protocol hundreds of event messages: the whole log from the in-sync side, and the drifting player's own log back. This protocol needs 5 messages. When everyone is in sync, both cost a single heartbeat.

### Message framing

Every message is a hidden addon message: prefix `GVND`, channel `GUILD`, at most 255 bytes. It starts with a 5-character header, then the payload:

| Position | Meaning |
|---|---|
| 1 | Kind: `E`, `B`, `H` or `I` |
| 2–3 | Message number, base36, per sender (so the parts of one message can be matched) |
| 4 | This part, base36 (`1`…`z`) |
| 5 | Total parts, base36 |
| 6… | Up to 245 characters of payload |

A payload too long for one message is split into parts and reassembled by sender and message number. Incomplete messages are dropped after 60 seconds. A message needing more than 35 parts is never sent.

### Message kinds

| Kind | Payload | Example |
|---|---|---|
| `E` event | one event, see below | `K~1795289030~Todor Zhivkoff~32~PALADIN~…` |
| `B` heartbeat | the log hash, in decimal | `2163612622` |
| `H` digest | `unit:count:hash` for every unit, oldest first, joined by `;` | `m690:1:585697855;20777:1:2408568836;20778:3:2395705750` |
| `I` id-sets | `unit:hash:fp,fp,…` for each listed unit, joined by <code>&#124;</code>. Hash `0` and no fingerprints means "I have nothing here, send all of it" | <code>20778:1900282881:1hj0ek,lmywsf&#124;20777:0:</code> |
| `b` `h` `i` | the same as `B` `H` `I`, for the `PVP KILL` log (0.4+) | |

**Two logs, one channel.** `B`/`H`/`I` reconcile the core log: `KILL`, `REMOVE` and `VENDETTA`. `b`/`h`/`i` reconcile `PVP KILL`s as a second log with its own hash, digest and id-sets. Both send their events as `E`. Version 0.3.x only knows `B`/`H`/`I`, ignores `b`/`h`/`i` and drops `PVP KILL` events, so it keeps syncing the vendetta list with newer guildmates. A single log would never match on a 0.3.x client, which would be offered the same kills again on every heartbeat.

### Events on the wire

Fields are separated by `~`. Text fields have `~ ^ , |` and newlines stripped before sending.

| Event | Fields | Derived ID (never sent) |
|---|---|---|
| `KILL` | `K~time~victim~victimLevel~victimClass~zone~subzone~mapID~x~y~enemies`. Enemies are joined by `^`, each `name,class,race,level,killingBlow(1/0),characterID` | `K:<victim>:<time>` |
| `REMOVE` | `R~time~enemyKey~removedBy` | `R:<enemyKey>:<time>` |
| `VENDETTA` | `V~time~enemyKey~enemyName~enemyClass~creditedGuildie~zone` | `V:<enemyKey>:<creditedGuildie>:<time>` |
| `PVP KILL` | `P~time~enemyKey~enemyName~enemyClass~creditedGuildie~zone` | `P:<enemyKey>:<creditedGuildie>:<time>` |

`time` is server time in seconds. `enemyKey` is the enemy's character ID (GUID), or their name when the ID is unknown.

### Units, hashes and fingerprints

- **Hash:** `h = 5381`, then for each byte `h = (h × 33 + byte) mod 2^32` (djb2).
- **Unit:** an event from today or the 15 days before it (by server time) belongs to its day, written as days since 1970 (`20778`). Older events belong to a 30-day block, `m` + `floor(day / 30)` (`m690`).
- **Unit hash:** the hash of the unit's event IDs, sorted and joined by `;`.
- **Digest:** every unit as `unit:count:unitHash`, oldest first, joined by `;`.
- **Log hash** (sent in heartbeats): the hash of the digest.
- **Fingerprint:** `hash(eventID) mod 36^6`, written as 6 base36 characters (`lmywsf`).

### What a receiver does

Messages from your own character, or on any channel other than `GUILD`, are ignored. Everything else is handled like this:

| Arrives | The receiver… |
|---|---|
| `E` | adds the event if its ID is new, and notes that this event was just seen on the channel |
| `B` | does nothing if the hash equals its own log hash. Otherwise, at its turn, sends its digest (`H`), unless an identical digest went out since the heartbeat arrived |
| `H` | compares unit by unit. Units only it has: it sends their events. Units it lacks or disagrees on: it lists its fingerprints for all of them in one `I` (empty for units it lacks). Both happen at its turn |
| `I` | for each listed unit, sends its events whose fingerprints are missing from the list. If the list has fingerprints it doesn't have, it answers with its own `I` for those units. Both happen at its turn |

Each log has its own heartbeat (`B` and `b`); they're sent together. Login and `/reload` send them after 8 seconds. After that, each addon sends one every 4–6 minutes (random within that range), and skips it while it still has messages to send. `/gv sync` sends the digest directly.

### Taking turns

Every answer (`H`, `I`, and events sent in reply) waits for the sender's turn:

1. The addon lists every guildmate it has heard on the channel in the last 10 minutes, plus itself, minus the requester. For `b`/`h`/`i`, only guildmates heard sending `b`/`h`/`i`, so 0.3.x guildmates don't take a turn they'd never answer.
2. It scores each name as `hash(name .. "|" .. requester .. "|" .. request)`. The request is the message kind plus the hash of its payload, for example `B2088435702`. Every addon computes the same scores, so they agree on the order without talking.
3. Sorted by score, place 0 answers after 0.5 s, and place *n* after 0.5 + 2*n* s, plus 0–0.3 s of jitter.
4. An addon online for less than 6 minutes adds 4 s, because it may not have heard everyone yet.
5. When its turn comes, the addon skips any answer that is already on the channel:
   - a digest or id-set message identical to the one it would send, seen since the request arrived;
   - any event seen since the request arrived, checked event by event just before sending.

Each addon sends at most one message part every 0.4 s, and live events jump the queue.

### Validation and trust

- Received events are checked before use: payload length (≤ 4000 characters), a plausible time, the exact number of fields, and 1–40 enemies per kill. Anything malformed is dropped.
- IDs are computed by the receiver, never taken from the sender, so content and ID always match.
- Any guild member can add and remove entries. The protocol trusts guildmates and accepts nothing from outside the guild channel.

### Guarantees

- **Convergence:** whenever two players are online together, a heartbeat (at most 4–6 minutes later) detects any difference and the exchange closes it. Every log converges to the union of all events anyone has seen. Order of arrival never matters.
- **Cost:** in sync, one heartbeat per log. Out of sync, a digest, one or two id-set messages, and exactly the missing events. The cost doesn't grow with the number of guildmates online.
- **Loss:** an event is lost only if its client crashes in the moment between recording it and the broadcast reaching anyone. An event held only by offline players waits until one of them is online with someone else.

### Designs considered and not used

| Alternative | Why not |
|---|---|
| "Send me everything after time T" | Loses events: a kill recorded while you were syncing with someone else is older than your watermark and is never requested |
| Whispers (`WHISPER` channel) between two players | The others stay quiet because they *see* the answer. Whispered answers are invisible, so everyone would answer, and bystanders who lack the same events wouldn't get them |
| Random 1–5 s waits instead of turns | Two waits ending within ~0.5 s both send everything in lockstep. Measured: avg 63 and worst 140 messages to deliver 20 events with 20 online, against exactly 20 with turns |
| Full dump: on a mismatch, send the whole log | Every small drift costs the whole log (hundreds of events, minutes of channel time), sent once by the in-sync side and again by the drifting player |
| Send whole differing units, no id-sets | Simpler (no `I`), but re-sends whole days, or a whole month of vendettas when an old block differs |
| Send the digest at login instead of a heartbeat (sync v2) | Costs the whole digest on every `/reload`, even when nothing changed |
| One digest entry per day forever | Vendettas never expire, so the digest would grow by a day for every day with a vendetta; 30-day blocks keep it at ~2 parts |

## Known limitations

- **No combat log on WoW: Forever.** Forever blocks the combat log for addons, and trying to use it triggers *"blocked from an action only available to the Blizzard UI"*. Kills come from the **death recap** instead. The recap only covers the last few hits before death, so an enemy who hit you earlier in the fight may be missing.
- **Kill credit is approximate.** Without the combat log, "everyone who damaged them" comes from targeting in combat or the honorable-kill message (see [Our kills and vendettas](#our-kills-and-vendettas)). A guildie who helped without ever targeting the enemy isn't credited, and the targeting signal can't tell an honorable kill from one on a player far below your level. `/gv status` shows how many honorable-kill messages the addon has read this session.
- **An enemy you never saw may be split.** The honorable-kill message only names the enemy. If one guildie had them on screen and another didn't, their credits are filed under the character ID and the name respectively, so a group kill may be announced twice.
- **0.3.x guildmates don't see PvP kills.** They still share the vendetta list and Revengers with everyone, but kills and the Honor ranking need 0.4 or later.
- **Enemies are matched by character ID**, not by name. Names are shown in full everywhere, because Forever characters have two-part names (for example *Todor Zhivkoff*).
- **Only the victim's client can record the kill**, because only it has the death recap. Guildmates without the addon won't contribute kills.
- **Pet kills aren't credited to the owner**, because the recap doesn't say who owns a pet.
- **Level may be `??`** when the game hides the enemy's level.
- **Offline catch-up needs a guildmate online** who has the missing data (see above).

## Self-hosting

There is nothing to host. Each guild's list lives in its members' game clients and is shared only over that guild's channel. Nothing is ever sent outside the guild.

## Repo layout

```
addon/GuildVendetta/       # the WoW addon (plain Lua, no libraries)
  Core.lua                 #   event log, ranked view, wire encoding, sync digests
  Capture.lua              #   death hook + death recap -> KILL
  Sync.lua                 #   hidden guild messages: live events + login catch-up
  Alerts.lua               #   nameplate/target/mouseover detection, flash/message/sound
  UI.lua                   #   window, minimap button, settings panel, /gv
probe/GuildVendettaProbe/  # diagnostic addon for the live client (#1)
tests/                     # plain-Lua tests, no WoW needed
docs/                      # design docs
scripts/                   # release build and VERSION check, used by CI
.github/workflows/         # CI (tests, VERSION check) and releases
VERSION                    # the current version, MAJOR.MINOR.PATCH
```

## Development

### Probe addon (diagnostics)

`probe/GuildVendettaProbe` is a throwaway diagnostic addon for developers ([#1](https://github.com/danielgospodinow/guild-vendetta/issues/1)). It logs what the game lets addons read: the death recap, name lookups, enemy names and levels, and guild messages. Install it the same way as the addon (either option, using `probe/GuildVendettaProbe`), play a bit of world PvP, then `/reload`. Its log is saved to `WTF/Account/<account>/SavedVariables/GuildVendettaProbe.lua`. `/gvp ping` tests guild messages; guildmates running the probe answer with a pong.

### Tests

The tests run outside the game with [LuaJIT](https://luajit.org/) (`brew install luajit`):

```bash
luajit tests/core_test.lua
```

```bash
luajit tests/smoke_test.lua
```

```bash
luajit tests/scenarios_test.lua
```

`core_test` covers encoding, the ranked view, removal rules and sync digests. `smoke_test` loads the whole addon as three simulated guildmates with a stubbed WoW API (`tests/harness.lua`) and runs a death, live sync, a removal, login catch-up and an alert, plus a guildmate on an older release.

`scenarios_test` simulates fights the way the game reports them to addons: getting ganked, killing the ganker again and again, group kills, corpses you never fought, instances, secret values. Every scenario runs both with and without the honorable-kill message, and checks every guildmate's log, guild chat and Honor ranking. Pass a release tag to run them against that release instead (`luajit tests/scenarios_test.lua v0.4.0`).

**Every feature and bugfix comes with a scenario** that fails before the change and passes after it. The rules are in [CLAUDE.md](CLAUDE.md) (for people and coding agents alike), and the PR template asks for the proof.

### Versions and releases

The version lives in one place, the `VERSION` file (`MAJOR.MINOR.PATCH`). The addon's `.toc` says `## Version: dev`; release builds replace it with the real version.

- **Pull requests:** CI runs the tests and checks `VERSION`. A PR that changes anything under `addon/` must raise `VERSION` above `main`'s. Docs-only PRs don't need to.
- **Releases:** every push to `main` runs the release workflow. If `VERSION` hasn't been released yet, it runs the tests, builds `GuildVendetta-<version>.zip` (only the addon folder) and publishes it as release `v<version>`, with notes generated from the merged PRs. If that version already exists, it does nothing.
- **CurseForge:** after a release, the same workflow uploads that zip to CurseForge, marked for the WoW: Forever version in the TOC. It needs, in the repo's Actions settings:
  - the secret `CURSE_FORGE_API_KEY`: an [author API token](https://authors.curseforge.com/account/api-tokens);
  - the variable `CURSEFORGE_PROJECT_ID`: the number under **About Project** on the CurseForge page. Without it the upload is skipped.

  If only the upload fails, use **Re-run failed jobs**. To upload the current version by hand, run the **Release** workflow from the Actions tab; don't do that for a version CurseForge already has, or it may be listed twice.

To build the zip locally:

```bash
scripts/build-release.sh
```

## Contributing

Features and bugs are tracked in [GitHub Issues](https://github.com/danielgospodinow/guild-vendetta/issues).

## License

See [LICENSE](LICENSE).
