-- Run: luajit tests/scenarios_test.lua   (from the repo root)
-- Fight simulations: guildies get ganked, fight back and kill enemy players, reported the way the
-- WoW client reports them to addons: the death recap, target/nameplate health, and maybe the
-- honorable-kill chat message. The probe has never seen that message on Forever, so every scenario
-- runs both without it and with it. Each scenario starts a fresh guild and checks what every
-- guildie ends up with: the event log, guild chat, the Honor ranking.
-- `luajit tests/scenarios_test.lua v0.4.0` runs them against a release instead of the working tree.
local H = dofile("tests/harness.lua")
H.version = arg[1]

local HOSTILE_PLAYER = 0x40 + 0x400 + 0x100
local G             -- the guild of the running scenario
local registry, nextGuid = {}, 0

local function enemy(full, class, opts)
  nextGuid = nextGuid + 1
  local e = opts or {}
  e.full, e.class, e.guid = full, class or "ROGUE", "Player-9-" .. nextGuid
  e.first, e.second = full:match("^(%S+) (%S+)$")
  registry[e.guid] = e
  return e
end

-- Fresh clients for these guildies ("First Second"), on one GUILD channel.
local function guild(...)
  H.wire, H.chat, H.now = {}, {}, 1000
  G = {}
  for _, full in ipairs({ ... }) do
    local first, second = full:match("^(%S+) (%S+)$")
    local c = H.client(first, second)
    c.name, c.units, c.combat = full, {}, false -- units: unit id -> enemy
    local env = c.env
    local function unit(u) return c.units[u] end
    env.UnitExists = function(u) return u == "player" or unit(u) ~= nil end
    env.UnitIsPlayer = env.UnitExists
    env.UnitGUID = function(u) if u == "player" then return "Player-1-" .. first end return unit(u) and unit(u).guid end
    env.UnitName = function(u) if u == "player" then return first, second end if unit(u) then return unit(u).first, unit(u).second end end
    env.UnitClass = function(u) if u == "player" then return "Warrior", "WARRIOR" end if unit(u) then return unit(u).class, unit(u).class end end
    env.UnitCanAttack = function(_, u) return unit(u) ~= nil and not unit(u).friendly end
    env.UnitIsDead = function(u) return unit(u) ~= nil and unit(u).dead == true end
    env.UnitAffectingCombat = function() return c.combat end
    env.GetPlayerInfoByGUID = function(g)
      local e = registry[g]
      if e then return e.class, e.class, "Orc", "Orc", 2, e.first, e.second end
    end
    local after = env.C_Timer.After
    env.C_Timer.After = function(d, fn) if d < 200 then after(d, fn) end end -- no 4-6 min heartbeats
    c.fire("ADDON_LOADED", "GuildVendetta"); c.fire("PLAYER_LOGIN"); c.runTimers()
    assert(c.ns.guildKey, "no guild")
    G[#G + 1], G[first] = c, c
  end
  return G
end

-- Let `seconds` pass: messages reach every other guildie, timers fire, send queues drain.
local function run(seconds)
  for _ = 1, seconds * 2 do
    local msgs = H.wire; H.wire = {}
    for _, m in ipairs(msgs) do
      for _, c in ipairs(G) do
        if c.ns.Name(m[4]) ~= c.name then c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4]) end
      end
    end
    for _, c in ipairs(G) do c.runTimers(true); c.env.__tick() end
    H.now = H.now + 0.5
  end
end

-- `c` dies to these enemies; the death recap lists them, the first one dealt the killing blow.
local function ganked(c, ...)
  local list = { ... }
  c.env.C_DeathRecap = {
    GetRecapEvents = function()
      local evs = {}
      for i, e in ipairs(list) do
        evs[i] = { timestamp = 1763700000 + H.now - i, sourceGUID = e.guid, sourceName = e.full, sourceFlags = HOSTILE_PLAYER }
      end
      return evs
    end,
    HasRecapEvents = function() return false end,
  }
  c.fire("PLAYER_DEAD")
  run(5)
end

-- `c` targets `e` and enters combat.
local function fight(c, e)
  c.units.target = e
  c.fire("PLAYER_TARGET_CHANGED")
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")
  c.fire("UNIT_HEALTH", "target")
end

-- `e` dies. Every guildie with them as target or nameplate sees the health update; with `honor`,
-- the game also sends the honorable-kill message to the guildies who fought them.
local function dies(e, honor)
  e.dead = true
  for _, c in ipairs(G) do
    for u, x in pairs(c.units) do
      if x == e then c.fire("UNIT_HEALTH", u) end
    end
  end
  if honor then
    run(1) -- arrives a moment later: same kill, different second, must still count once
    for _, c in ipairs(G) do
      if c.combat and c.units.target == e then
        c.fire("CHAT_MSG_COMBAT_HONOR_GAIN", e.first .. " dies (Honorable Kill: Private). You gain 9 Honor.")
      end
    end
  end
end

-- Out of combat, target cleared, the enemy runs back from the graveyard; a few minutes pass.
local function rest(minutes)
  for _, c in ipairs(G) do c.combat, c.units = false, {} end
  run(60 * (minutes or 5))
  for _, e in pairs(registry) do e.dead = false end
end

local function events(c, kind, by, en)
  local n = 0
  for _, e in pairs(c.ns.events) do
    if e.k == kind and (not by or e.by == by) and (not en or e.en == en) then n = n + 1 end
  end
  return n
end

local function rank(c, name)
  for _, r in ipairs(c.ns.view.ranking) do
    if r.name == name then return r end
  end
  return { kills = 0, revenge = 0, deaths = 0 }
end

local function said(line)
  local n = 0
  for _, l in ipairs(H.chat) do
    if l == "GUILD: " .. line then n = n + 1 end
  end
  return n
end

local function expect(got, want, what)
  if got ~= want then error(string.format("%s: got %s, want %s", what, tostring(got), tostring(want)), 2) end
end

---------------------------------------------------------------------------------------------------

local scenarios = {}
local function scenario(name, fn, only) scenarios[#scenarios + 1] = { name = name, fn = fn, only = only } end

scenario("kill an enemy player: recorded, synced, announced, ranked", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim = enemy("Orgrim Doomhammer", "WARLOCK")
  fight(g.Jaina, orgrim)
  dies(orgrim, honor)
  rest()
  for _, c in ipairs(g) do
    expect(events(c, "P", "Jaina Proudmoore", orgrim.guid), 1, c.name .. " has the kill")
    expect(rank(c, "Jaina Proudmoore").kills, 1, c.name .. " ranks Jaina's kills")
  end
  local p = select(2, next(g.Thrall.ns.events))
  expect(p.n .. "/" .. p.c, "Orgrim Doomhammer/WARLOCK", "kill keeps full name and class")
  expect(said("Jaina Proudmoore killed Orgrim Doomhammer"), 1, "guild chat")
  expect(#H.chat, 1, "nothing else said")
  expect(g.Jaina.ns.view.byKey[orgrim.guid], nil, "our kill doesn't list the enemy")
end)

scenario("the report: ganked, then kill the ganker three times", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local gankston = enemy("Gankston Doe")
  ganked(g.Jaina, gankston)
  rest()
  for _ = 1, 3 do
    fight(g.Jaina, gankston)
    dies(gankston, honor)
    rest()
  end
  for _, c in ipairs(g) do
    expect(events(c, "K"), 1, c.name .. " deaths")
    expect(events(c, "V", "Jaina Proudmoore", gankston.guid), 3, c.name .. " vendettas")
    expect(events(c, "P", "Jaina Proudmoore", gankston.guid), 3, c.name .. " kills")
    local r = rank(c, "Jaina Proudmoore")
    expect(r.kills .. "/" .. r.revenge .. "/" .. r.deaths, "3/3/1", c.name .. " ranking kills/revenge/deaths")
    expect(c.ns.view.byKey[gankston.guid].ours, 3, c.name .. " vendetta score")
  end
  expect(said("Jaina Proudmoore was killed by Gankston Doe"), 1, "death message")
  expect(said("Jaina Proudmoore vendetta killed Gankston Doe"), 3, "vendetta messages")
  expect(#H.chat, 4, "one message per kill")
end)

scenario("a guildmate avenges you", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local gankston = enemy("Gankston Doe")
  ganked(g.Jaina, gankston)
  rest()
  fight(g.Thrall, gankston)
  dies(gankston, honor)
  rest()
  for _, c in ipairs(g) do
    expect(events(c, "V", "Thrall Durotan"), 1, c.name .. " vendetta")
    expect(events(c, "P", "Thrall Durotan"), 1, c.name .. " kill")
  end
  expect(said("Thrall Durotan vendetta killed Gankston Doe"), 1, "vendetta message")
end)

scenario("group kill: each killer credited, one message names both", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan", "Rexxar Misha")
  local orgrim = enemy("Orgrim Doomhammer")
  fight(g.Jaina, orgrim)
  fight(g.Thrall, orgrim)
  dies(orgrim, honor)
  rest()
  for _, c in ipairs(g) do
    expect(events(c, "P", "Jaina Proudmoore"), 1, c.name .. " Jaina's kill")
    expect(events(c, "P", "Thrall Durotan"), 1, c.name .. " Thrall's kill")
    expect(events(c, "P", "Rexxar Misha"), 0, c.name .. " Rexxar wasn't there")
  end
  expect(said("Jaina Proudmoore, Thrall Durotan killed Orgrim Doomhammer"), 1, "one message")
  expect(#H.chat, 1, "nobody posts twice")
end)

scenario("killing blow by a DoT after switching target (honor message only)", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim, other = enemy("Orgrim Doomhammer"), enemy("Other Guy")
  fight(g.Jaina, orgrim)
  g.Jaina.units.target = other
  g.Jaina.fire("PLAYER_TARGET_CHANGED")
  orgrim.dead = true
  g.Jaina.fire("CHAT_MSG_COMBAT_HONOR_GAIN", "Orgrim dies (Honorable Kill: Private). You gain 9 Honor.")
  rest()
  expect(events(g.Thrall, "P", "Jaina Proudmoore", orgrim.guid), 1, "kill from the honor message")
end, true)

scenario("a corpse we never fought isn't our kill", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim = enemy("Orgrim Doomhammer")
  g.Jaina.units.target = orgrim -- targeted, but never in combat
  g.Jaina.fire("PLAYER_TARGET_CHANGED")
  g.Jaina.units.nameplate1 = orgrim
  dies(orgrim, honor)
  rest()
  expect(events(g.Jaina, "P"), 0, "kills")
  expect(#H.chat, 0, "guild chat")
end, false)

scenario("fought them over a minute before they died: not ours", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim = enemy("Orgrim Doomhammer")
  fight(g.Jaina, orgrim)
  g.Jaina.combat, g.Jaina.units = false, {}
  run(70)
  orgrim.dead = true
  g.Jaina.units.target = orgrim
  g.Jaina.fire("PLAYER_TARGET_CHANGED")
  rest()
  expect(events(g.Jaina, "P"), 0, "kills")
end, false)

scenario("a friendly player dying next to us isn't a kill", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local friend = enemy("Friendly Fella", "MAGE", { friendly = true })
  fight(g.Jaina, friend)
  dies(friend, false)
  rest()
  expect(events(g.Jaina, "P"), 0, "kills")
end, false)

scenario("instances don't count", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim = enemy("Orgrim Doomhammer")
  g.Jaina.env.IsInInstance = function() return true end
  ganked(g.Jaina, orgrim)
  fight(g.Jaina, orgrim)
  dies(orgrim, honor)
  rest()
  expect(next(g.Jaina.ns.events), nil, "events")
  expect(#H.chat, 0, "guild chat")
end)

scenario("secret GUIDs: nothing recorded, no Lua error", function(honor)
  local g = guild("Jaina Proudmoore", "Thrall Durotan")
  local orgrim = enemy("Orgrim Doomhammer")
  local secret = function(v) return v == orgrim.guid end
  for _, c in ipairs(g) do c.env.issecretvalue = secret end
  fight(g.Jaina, orgrim)
  dies(orgrim, false)
  rest()
  expect(events(g.Jaina, "P"), 0, "kills")
end, false)

---------------------------------------------------------------------------------------------------

local failed = 0
for _, s in ipairs(scenarios) do
  for _, honor in ipairs({ false, true }) do
    if s.only == nil or s.only == honor then
      local ok, err = pcall(s.fn, honor)
      local label = s.name .. (honor and " [honor message]" or " [no honor message]")
      print((ok and "ok    " or "FAIL  ") .. label .. (ok and "" or "\n      " .. tostring(err)))
      if not ok then failed = failed + 1 end
    end
  end
end
if failed > 0 then
  print(failed .. " scenario(s) failed")
  os.exit(1)
end
print("scenarios: ok")
