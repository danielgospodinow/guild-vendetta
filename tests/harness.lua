-- Test harness: WoW "clients" with a stubbed API, loaded from the addon source (or a git tag),
-- talking over a shared fake GUILD channel. Used by smoke_test.lua and scenarios_test.lua.
local H = {
  wire = {},  -- addon messages "on the GUILD channel": { prefix, msg, channel, sender }
  chat = {},  -- visible guild chat lines
  now = 1000, -- test clock, seconds
}
local ROOT = "addon/GuildVendetta"
local FILES = { "Core.lua", "Capture.lua", "Sync.lua", "Alerts.lua", "UI.lua" }

local function mock()
  local m = {}
  return setmetatable(m, {
    __index = function(t, k) local f = mock(); rawset(t, k, f); return f end,
    __call = function() return mock() end,
  })
end

-- `version`: a git tag to load the addon from instead of ROOT, to test against older clients
function H.client(first, second, version)
  version = version or H.version
  local name = first
  local frames, timers, printed = {}, {}, {}
  local env = setmetatable({}, { __index = _G })
  env._G = env
  env.print = function(s) printed[#printed + 1] = s end
  env.bit = require("bit")
  env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
  env.tinsert = table.insert
  env.date = os.date
  env.time = function() return 1763700000 + H.now end
  env.GetServerTime = env.time
  env.GetTime = function() return H.now end
  env.COMBATLOG_OBJECT_REACTION_HOSTILE = 0x40
  env.COMBATLOG_OBJECT_TYPE_PLAYER = 0x400
  env.COMBATLOG_OBJECT_CONTROL_PLAYER = 0x100
  env.COMBATLOG_OBJECT_TYPE_PET = 0x1000
  env.COMBATLOG_OBJECT_TYPE_GUARDIAN = 0x2000
  env.RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff569" } }
  env.LOCALIZED_CLASS_NAMES_MALE = { ROGUE = "Rogue" }
  env.ChatTypeInfo = {}
  env.SOUNDKIT = {}
  env.StaticPopupDialogs = {}
  env.UISpecialFrames = {}
  env.SlashCmdList = {}
  env.Enum = { SendAddonMessageResult = { AddonMessageThrottle = 3, ChannelThrottle = 8 } }
  env.GetNormalizedRealmName = function() return "Mirage" end
  env.GetGuildInfo = function() return "Horde Hunters" end
  env.UnitName = function(u) if u == "player" then return first, second end end -- Forever: two names
  env.UnitGUID = function(u) if u == "player" then return "Player-1-" .. name end end
  env.UnitLevel = function() return 52 end
  env.UnitClass = function() return "Warrior", "WARRIOR" end
  env.IsInInstance = function() return false end
  env.GetRealZoneText = function() return "Stranglethorn Vale" end
  env.GetSubZoneText = function() return "Booty Bay" end
  env.GetPlayerInfoByGUID = function(g) return "Rogue", "ROGUE", "Undead", "Scourge", 2, nil, nil end
  env.Ambiguate = function(n) return (n:gsub("%-Mirage$", "")) end
  env.C_Map = { GetBestMapForUnit = function() return 1434 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.271, 0.773 end } end }
  env.__timers = function(d, fn) timers[#timers + 1] = { due = H.now + d, fn = fn } end
  env.C_Timer = {
    After = function(d, fn) timers[#timers + 1] = { due = H.now + d, fn = fn } end,
    NewTicker = function(_, fn) env.__tick = fn end,
  }
  env.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(p, msg, ch) H.wire[#H.wire + 1] = { p, msg, ch, first .. "-" .. second }; return 0 end,
    SendChatMessage = function(msg, ch) H.chat[#H.chat + 1] = ch .. ": " .. msg end,
  }
  env.COMBATLOG_HONORGAIN = "%s dies (Honorable Kill: %s). You gain %d Honor." -- WoW: Forever's text
  env.UnitCanAttack = function() return true end
  env.UnitIsDead = function() return false end
  env.UnitAffectingCombat = function() return false end
  env.UnitExists = function() return false end
  env.CreateFrame = function(_, fname)
    local fr = mock()
    local ev = {}
    fr.RegisterEvent = function(_, e) ev[e] = true end
    fr.SetScript = function(_, s, fn) if s == "OnEvent" then fr.onEvent = fn end end
    fr.IsShown = function() return false end
    frames[#frames + 1] = { f = fr, ev = ev }
    if fname then env[fname] = fr end
    return fr
  end
  for _, k in ipairs({ "UIParent", "Minimap", "RaidWarningFrame", "GameTooltip", "Settings", "ScrollUtil",
    "MinimalSliderWithSteppersMixin", "ScrollBoxConstants", "CreateScrollBoxListLinearView",
    "CreateDataProvider", "PlaySound", "RaidNotice_AddMessage", "hooksecurefunc", "GameTooltip_Hide",
    "PanelTemplates_SetTab", "PanelTemplates_SetNumTabs", "PanelTemplates_TabResize" }) do
    env[k] = mock()
  end
  env.Minimap.GetWidth = function() return 140 end
  local ns = {}
  for _, f in ipairs(FILES) do
    local chunk
    if version then
      local git = io.popen("git show " .. version .. ":addon/GuildVendetta/" .. f)
      chunk = assert(loadstring(git:read("*a"), f), "can't load " .. f .. " from " .. version .. " (fetch tags?)")
      git:close()
    else
      chunk = assert(loadfile(ROOT .. "/" .. f))
    end
    setfenv(chunk, env)
    chunk("GuildVendetta", ns)
  end
  local c = { ns = ns, env = env, printed = printed }
  function c.fire(e, ...)
    for _, fr in ipairs(frames) do
      if fr.ev[e] and fr.f.onEvent then fr.f.onEvent(fr.f, e, ...) end
    end
  end
  -- runTimers() fires every pending timer; runTimers(true) only those due by the test clock
  function c.clearTimers() timers = {} end
  function c.runTimers(dueOnly)
    local t = timers; timers = {}
    for _, x in ipairs(t) do
      if dueOnly and x.due > H.now then timers[#timers + 1] = x else x.fn() end
    end
  end
  return c
end
return H
