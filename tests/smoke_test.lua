-- Run: luajit tests/smoke_test.lua   (from the repo root; needs LuaJIT for setfenv + bit)
-- Two/three "clients" with a stubbed WoW API: death -> live sync -> removal -> login catch-up -> alert.
local H = dofile("tests/harness.lua")
local client = H.client

local A, B = client("Thrall", "Durotan"), client("Jaina", "Proudmoore")
for _, c in ipairs({ A, B }) do
  c.fire("ADDON_LOADED", "GuildVendetta")
  c.fire("PLAYER_LOGIN")
  c.runTimers()
end
assert(A.ns.guildKey == "Horde Hunters-Mirage", tostring(A.ns.guildKey))

-- A dies; the death recap lists two hostile players, a mob, and A itself (fall damage)
local HOSTILE_PLAYER = 0x40 + 0x400 + 0x100
A.env.C_DeathRecap = {
  GetRecapEvents = function() return {
    { timestamp = 1763700990, sourceGUID = "Player-2-G", sourceName = "Gankston Doe", sourceFlags = HOSTILE_PLAYER },
    { timestamp = 1763700995, sourceGUID = "Player-2-S", sourceName = "Stabbz Roe", sourceFlags = HOSTILE_PLAYER },
    { timestamp = 1763700992, sourceGUID = "Creature-0-1", sourceName = "Raptor", sourceFlags = 0xa48 },
    { timestamp = 1763700993, sourceGUID = "Player-1-Thrall", sourceName = "Thrall Durotan", sourceFlags = 0x511 },
    { timestamp = 1763700991, sourceGUID = "Player-2-G", sourceName = "Gankston Doe", sourceFlags = HOSTILE_PLAYER },
  } end,
  HasRecapEvents = function() return false end,
}
A.fire("PLAYER_DEAD")
A.runTimers() -- recap is read 1s after death
A.runTimers() -- view rebuild
local n = 0
for id, e in pairs(A.ns.events) do n = n + 1; print("A event", id, #e.en, e.en[1].n, e.en[1].kb) end
assert(n == 1)
assert(#A.ns.view.rows == 2, #A.ns.view.rows)

-- deliver A's live broadcast to B
A.env.__tick()
assert(#H.wire >= 1, "nothing sent")
for _, m in ipairs(H.wire) do print("wire", m[1], m[3], m[2]) end
for _, m in ipairs(H.wire) do if m[4] ~= "Jaina-Proudmoore" then B.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end end
H.wire = {}
B.runTimers()
assert(#B.ns.view.rows == 2, "B did not get the kill")
assert(B.ns.view.byKey["Player-2-S"].name == "Stabbz Roe", "two-part names not kept")

-- B removes Gankston; A gets it; Stabbz stays
B.ns.Remove("Player-2-G")
B.env.__tick()
for _, m in ipairs(H.wire) do A.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
H.wire = {}
A.runTimers()
assert(#A.ns.view.rows == 1 and A.ns.view.rows[1].name == "Stabbz Roe", "removal not applied")

-- a second death that reuses the same (stale) recap is not recorded twice
A.fire("PLAYER_DEAD"); A.runTimers(); A.runTimers()
local an = 0
for _ in pairs(A.ns.events) do an = an + 1 end
assert(an == 2, "stale recap recorded again: " .. an)

-- a big kill (many attackers) spans several chunks and is reassembled
local big = { k = "K", t = 1763701100, vic = "Jaina-Mirage", vlvl = 40, vclass = "MAGE", zone = "Ashenvale", sub = "",
  en = {} }
for i = 1, 20 do big.en[i] = { n = "Raider" .. i .. "-Mirage", g = "Player-9-" .. i, c = "WARRIOR", r = "Human", l = 60, kb = i == 1 } end
big.id = B.ns.KillId(big.vic, big.t)
B.ns.AddEvent(big); B.ns.Broadcast(big)
for _ = 1, 10 do B.env.__tick() end
assert(#H.wire > 1, "expected multiple chunks, got " .. #H.wire)
for _, m in ipairs(H.wire) do A.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
H.wire = {}
A.runTimers()
assert(A.ns.events[big.id] and #A.ns.events[big.id].en == 20, "chunked kill not reassembled")

-- the victim announced the death in visible guild H.chat
assert(H.chat[1] == "GUILD: Thrall Durotan was killed by Stabbz Roe, Gankston Doe", H.chat[1])

-- vendetta via honorable-kill message (first name only) on B; A learns of it and the score becomes 1-1
B.fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Stabbz dies (Honorable Kill: Private). You gain 12 Honor.")
B.runTimers(); B.env.__tick(); B.env.__tick() -- one message per tick: the VENDETTA, then the PVP KILL
for _, m in ipairs(H.wire) do A.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
H.wire = {}
A.runTimers(); B.runTimers(); B.runTimers()
local st = A.ns.view.byKey["Player-2-S"]
assert(st.count == 1 and st.ours == 1, "score " .. st.count .. "-" .. st.ours)
assert(H.chat[#H.chat] == "GUILD: Jaina Proudmoore vendetta killed Stabbz Roe", H.chat[#H.chat])
-- the same honorable kill is also a PVP KILL credit, keyed by the listed enemy's GUID
local vendettaKill
for _, e in pairs(A.ns.events) do
  if e.k == "P" and e.en == "Player-2-S" and e.by == "Jaina Proudmoore" then vendettaKill = e end
end
assert(vendettaKill and vendettaKill.n == "Stabbz Roe", "P event for the vendetta kill")

-- fallback on A: Stabbz targeted in combat, then seen dead -> A is credited for the same kill (still 1-1), and gets a PVP KILL
A.env.UnitExists = function() return true end
A.env.UnitGUID = function(u) if u == "player" then return "Player-1-Thrall" end return "Player-2-S" end
A.env.UnitAffectingCombat = function() return true end
A.env.UnitIsPlayer = function() return true end
A.env.UnitName = function(u) if u == "player" then return "Thrall", "Durotan" end return "Stabbz", "Roe" end
A.fire("PLAYER_TARGET_CHANGED")
A.env.UnitIsDead = function() return true end
A.fire("UNIT_HEALTH", "target")
A.runTimers(); A.runTimers()
st = A.ns.view.byKey["Player-2-S"]
assert(st.ours == 1 and #st.vendettas[1].by == 2, "fallback credit: ours=" .. st.ours)

-- honorable kill on an enemy who isn't listed: B saw them as a nameplate, so the kill gets GUID and class
local function deliver(from, to)
  for _ = 1, 3 do from.env.__tick() end
  for _, m in ipairs(H.wire) do to.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
  H.wire = {}
end
local function settle() -- only timers that are due: announcements (1-3s) and view rebuilds, not heartbeats
  for _ = 1, 2 do
    H.now = H.now + 4
    A.runTimers(true); B.runTimers(true)
  end
end
local function pvpKill(c, enemy, by)
  for _, e in pairs(c.ns.events) do
    if e.k == "P" and e.en == enemy and e.by == by then return e end
  end
end
B.env.UnitExists = function() return true end
B.env.UnitIsPlayer = function() return true end
B.env.UnitGUID = function(u) if u == "player" then return "Player-1-Jaina" end return "Player-3-O" end
B.env.UnitName = function(u) if u == "player" then return "Jaina", "Proudmoore" end return "Orgrim", "Doomhammer" end
B.env.UnitClass = function(u) if u == "player" then return "Mage", "MAGE" end return "Warlock", "WARLOCK" end
B.env.UnitLevel = function() return 40 end
B.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
local before = #H.chat
B.fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Orgrim dies (Honorable Kill: Private). You gain 9 Honor.")
deliver(B, A)
settle()
local pk = pvpKill(A, "Player-3-O", "Jaina Proudmoore")
assert(pk and pk.n == "Orgrim Doomhammer" and pk.c == "WARLOCK", "P event synced with GUID and class")
assert(#H.chat == before + 1 and H.chat[#H.chat] == "GUILD: Jaina Proudmoore killed Orgrim Doomhammer", H.chat[#H.chat])
assert(not A.ns.view.byKey["Player-3-O"], "a kill of ours doesn't list the enemy")

-- a group kill: both get the honorable kill; one message names both, and nobody posts twice
before = #H.chat
A.fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Rexxar dies (Honorable Kill: Private). You gain 9 Honor.")
B.fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Rexxar dies (Honorable Kill: Private). You gain 9 Honor.")
deliver(A, B); deliver(B, A)
settle()
assert(#H.chat == before + 1 and H.chat[#H.chat] == "GUILD: Jaina Proudmoore, Thrall Durotan killed Rexxar", H.chat[#H.chat])

-- ranking: kills / revenge / deaths over the last 14 days
local rank = {}
for _, r in ipairs(A.ns.view.ranking) do rank[r.name] = r end
local j, t = rank["Jaina Proudmoore"], rank["Thrall Durotan"]
assert(j.kills == 3 and j.revenge == 1 and j.deaths == 0, "Jaina " .. j.kills .. "/" .. j.revenge .. "/" .. j.deaths)
assert(t.kills == 2 and t.revenge == 1 and t.deaths >= 1, "Thrall " .. t.kills .. "/" .. t.revenge .. "/" .. t.deaths)
assert(A.ns.view.ranking[1].name == "Jaina Proudmoore" and j.lastEnemy, "ranked by kills")
assert(A.ns.view.revengers[1] and #A.ns.view.revengers == 2)
A.env.UnitIsDead = function() return false end
A.env.UnitExists = function() return false end
A.env.__tick()

-- catch-up: a new client C logs in with an empty log; its login heartbeat starts the exchange (B/H/I/E)
local C = client("Rexxar", "Misha")
C.fire("ADDON_LOADED", "GuildVendetta"); C.fire("PLAYER_LOGIN"); C.runTimers()
C.env.__tick() -- sends its login heartbeat
local function pump() -- until the channel has been quiet for 10 s, so nothing leaks into the next check
  local quiet = 0
  for _ = 1, 600 do
    local msgs = H.wire; H.wire = {}
    quiet = #msgs == 0 and quiet + 1 or 0
    if quiet >= 20 then return end
    for _, m in ipairs(msgs) do
      for _, c in ipairs({ A, B, C }) do
        if c.ns.Name(m[4]) ~= c.ns.Name(c.env.UnitName("player")) then c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
      end
    end
    for _, c in ipairs({ A, B, C }) do c.runTimers(true); c.env.__tick() end
    H.now = H.now + 0.5
  end
  error("catch-up never went quiet")
end
pump()
local cn = 0
for _ in pairs(C.ns.events) do cn = cn + 1 end
C.runTimers()
assert(cn == 10, "C has " .. cn .. " events") -- 5 kills/vendettas + 5 PVP KILLs
assert(#C.ns.view.rows == 21)

-- heartbeat: B silently lost an event (e.g. a live message missed during a loading screen).
-- Heartbeats no longer match B's; the digest / id-set exchange heals B.
-- A and C hold identical logs, so between them they send at most one answer of each kind.
local lostId = big.id
B.ns.events[lostId] = nil
B.runTimers()
H.wire = {}
A.ns.Heartbeat()
local sent = {}
local tapped = pump
pump = function()
  for _ = 1, 50 do
    local msgs = H.wire; H.wire = {}
    for _, m in ipairs(msgs) do
      sent[#sent + 1] = m[4] .. ":" .. m[2]:sub(1, 1)
      for _, c in ipairs({ A, B, C }) do
        if c.ns.Name(m[4]) ~= c.ns.Name(c.env.UnitName("player")) then c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
      end
    end
    for _, c in ipairs({ A, B, C }) do c.runTimers(true); c.env.__tick() end
    H.now = H.now + 0.5
  end
end
A.env.__tick()
pump()
pump = tapped
assert(B.ns.events[lostId], "heartbeat did not heal B")
local digests = 0
for _, k in ipairs(sent) do
  if k == "Thrall-Durotan:H" or k == "Rexxar-Misha:H" then digests = digests + 1 end
end
assert(digests <= 1, "identical logs answered twice: " .. table.concat(sent, " "))

-- alert on seeing a listed enemy via nameplate (after the 5 min cooldown from the targeting above)
H.now = H.now + 301
A.env.UnitExists = function() return true end
A.env.UnitIsPlayer = function() return true end
A.env.UnitName = function(u) if u == "player" then return "Thrall", "Durotan" end return "Stabbz", "Roe" end
A.env.UnitGUID = function() return "Player-2-S" end
A.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
print("A alert:", A.printed[#A.printed])
assert(A.printed[#A.printed]:find("VENDETTA"))
-- Scale: a newcomer catching up on 20 events gets each event once, however many in-sync guildies
-- are online, and still gets everything when the first guildies in the answer order are AFK.
local function newcomer(peers, seed, afk)
  math.randomseed(seed)
  H.wire, H.now = {}, 5000
  local all = {}
  for i = 1, peers do all[i] = client("Peer" .. i, "Guild") end
  for _, c in ipairs(all) do c.fire("ADDON_LOADED", "GuildVendetta"); c.fire("PLAYER_LOGIN"); c.clearTimers() end
  for i = 1, 20 do
    local e = { k = "K", t = 1763700000 + H.now - i * 12000, vic = "Victim" .. i .. " Guild", vlvl = 30, vclass = "MAGE",
      zone = "Ashenvale", sub = "", en = { { n = "Ganker Bad", g = "Player-1-G", c = "ROGUE", r = "Orc", l = 40, kb = true } } }
    e.id = all[1].ns.KillId(e.vic, e.t)
    for _, c in ipairs(all) do c.ns.events[e.id] = e end
  end
  local function run(steps, muted, count)
    for _ = 1, steps do
      local msgs = H.wire; H.wire = {}
      for _, m in ipairs(msgs) do
        if not muted[m[4]] then
          if count and m[2]:sub(1, 1) == "E" then count.E = count.E + 1 end
          for _, c in ipairs(all) do
            if c.ns.Name(m[4]) ~= c.ns.Name(c.env.UnitName("player")) then c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
          end
        end
      end
      for _, c in ipairs(all) do c.runTimers(true); c.env.__tick() end
      H.now = H.now + 0.5
    end
  end
  for _, c in ipairs(all) do -- one heartbeat round so everyone knows who's online, as in-game
    c.env.C_Timer.After = function(d, fn) if d < 200 then c.env.__timers(d, fn) end end
    c.ns.Heartbeat(); c.env.__tick()
  end
  run(20, {})
  H.now = H.now + 400
  local new = client("Newbie", "Guild")
  new.fire("ADDON_LOADED", "GuildVendetta"); new.fire("PLAYER_LOGIN"); new.clearTimers()
  new.env.C_Timer.After = function(d, fn) if d < 200 then new.env.__timers(d, fn) end end
  table.insert(all, new)
  local muted, count = {}, { E = 0 }
  for i = 1, afk do muted["Peer" .. i .. "-Guild"] = true end
  new.ns.Heartbeat(); new.env.__tick() -- the login heartbeat
  run(120, muted, count)
  local got = 0
  for _ in pairs(new.ns.events) do got = got + 1 end
  return count.E, got
end
for _, case in ipairs({ { 5, 0 }, { 15, 0 }, { 10, 5 } }) do
  for seed = 1, 3 do
    local sent, got = newcomer(case[1], seed, case[2])
    assert(got == 20 and sent == 20, string.format("%d peers (%d afk): %d sent, %d received", case[1], case[2], sent, got))
  end
end

-- Revengers are class-colored: roster class wins, else the class saved on their kills (Thrall died above)
A.env.GetNumGuildMembers = function() return 2 end
A.env.GetGuildRosterInfo = function(i)
  if i == 1 then return "Jaina-Proudmoore", "", 0, 60, "Mage", "", "", "", true, 0, "MAGE" end
  return "Thrall-Durotan", "", 0, 52, "Warrior", "", "", "", false, 0, "WARRIOR"
end
local classes = A.ns.GuildieClasses()
assert(classes["Jaina Proudmoore"] == "MAGE" and classes["Thrall Durotan"] == "WARRIOR", "roster classes")
A.env.GetNumGuildMembers = function() return 0 end
assert(A.ns.GuildieClasses()["Thrall Durotan"] == "WARRIOR", "class from kills")
A.fire("GUILD_ROSTER_UPDATE")

-- Mixed versions: a 0.3.1 guildie and two 0.4 guildies share KILL/REMOVE/VENDETTA both ways, while
-- PVP KILLs (which 0.3.1 drops) sync only between the 0.4 clients, and nothing is resent afterwards.
do
  H.wire, H.now = {}, 9000
  local old, n1, n2 = client("Old", "Timer", "v0.3.1"), client("New", "One"), client("New", "Two")
  local all = { old, n1, n2 }
  for _, c in ipairs(all) do
    c.fire("ADDON_LOADED", "GuildVendetta"); c.fire("PLAYER_LOGIN"); c.clearTimers()
    c.env.C_Timer.After = function(d, fn) if d < 200 then c.env.__timers(d, fn) end end -- no 4-min heartbeats
  end
  local t = 1763700000 + H.now
  local G = { n = "Ganker Bad", g = "Player-1-G", c = "ROGUE", r = "Orc", l = 40, kb = true }
  local k = { k = "K", t = t - 100, vic = "New One", vlvl = 30, vclass = "MAGE", zone = "Ashenvale", sub = "", en = { G } }
  k.id = n1.ns.KillId(k.vic, k.t)
  local v = { k = "V", t = t - 50, en = "Player-1-G", n = "Ganker Bad", c = "ROGUE", by = "Old Timer", zone = "Ashenvale" }
  v.id = old.ns.VendettaId(v.en, v.by, v.t)
  local p = { k = "P", t = t - 40, en = "Player-2-X", n = "Someone Else", c = "MAGE", by = "New One", zone = "Ashenvale" }
  p.id = n1.ns.PvpKillId(p.en, p.by, p.t)
  n1.ns.events[k.id], n1.ns.events[p.id], old.ns.events[v.id] = k, p, v
  local sent = {}
  local function run(steps)
    for _ = 1, steps do
      local msgs = H.wire; H.wire = {}
      for _, m in ipairs(msgs) do
        sent[#sent + 1] = m[2]:sub(1, 1) .. (m[2]:find("~", 1, true) and m[2]:sub(6, 6) or "")
        for _, c in ipairs(all) do
          if c.ns.Name(m[4]) ~= c.ns.Name(c.env.UnitName("player")) then c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
        end
      end
      for _, c in ipairs(all) do c.runTimers(true); c.env.__tick() end
      H.now = H.now + 0.5
    end
  end
  local function heartbeats() -- one at a time, as in-game (each is jittered over 4-6 min)
    for _, c in ipairs(all) do
      c.ns.Heartbeat()
      run(60)
    end
  end
  heartbeats(); heartbeats() -- the first round also tells everyone who's online
  for _, c in ipairs(all) do
    assert(c.ns.events[k.id] and c.ns.events[v.id], "core log reached every version")
  end
  assert(n2.ns.events[p.id] and not old.ns.events[p.id], "PVP KILLs reach 0.4 only")
  local count = { EK = 0, EV = 0, EP = 0 }
  for _, x in ipairs(sent) do count[x] = (count[x] or 0) + 1 end
  assert(count.EK == 1 and count.EV == 1 and count.EP == 1,
    string.format("each event once: KILL %d, VENDETTA %d, PVP KILL %d", count.EK, count.EV, count.EP))
  sent = {}
  heartbeats() -- in sync: a heartbeat round is only heartbeats
  for _, x in ipairs(sent) do assert(x == "B" or x == "b", "in-sync heartbeat round sent " .. table.concat(sent, " ")) end
  assert(#sent == 5, "3 core + 2 kill heartbeats, got " .. table.concat(sent, " "))
end

print("smoke: ok")
