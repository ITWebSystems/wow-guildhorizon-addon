-- Fortschrittszaehler fuer den Gildenruhm. NUR aktiv, solange der Charakter in einer Gilde ist (ns.Active()).
-- Zaehler liegen je Charakter (GUID) in GuildHorizonDB.progress und gehen NICHT in den Snapshot (Datenvertrag v1);
-- der Transport zum Server kommt mit dem Datenvertrag v2. Alle Zaehler wachsen nur (monoton).
-- Gezaehlt wird erst ab ns.ACH_MIN_LEVEL (Testphase: 1; zum Final-Release 60, dazu ns.PROGRESS_EPOCH erhoehen = Reset).
-- UNVERIFIED im Forever-Client: CombatLogGetCurrentEventInfo/PARTY_KILL, hooksecurefunc auf DepositGuildBankMoney und
-- GuildInvite, PLAYER_MONEY/PLAYER_LEVEL_UP. Fehlt etwas, zaehlt nur die betroffene Metrik nicht (kein Absturz).
local _, ns = ...

local P = {}
ns.Progress = P

ns.ACH_MIN_LEVEL = 1
ns.PROGRESS_EPOCH = 1
P.INVITE_TTL = 3 * 86400
P.INVITED_MAX = 500
P.PENDING_MAX = 50
P.DEPOSIT_WAIT = 10

local function S() return ns.state end

local function key(name)
  if type(name) ~= "string" then return nil end
  local k = string.lower(name)
  k = string.gsub(k, "[%-%s]+", " ")
  k = string.gsub(k, "^%s+", "")
  k = string.gsub(k, "%s+$", "")
  if k == "" then return nil end
  return k
end
P.key = key

function P.Init()
  local d = GuildHorizonDB
  if type(d) ~= "table" then return end
  if d.progress_epoch ~= ns.PROGRESS_EPOCH then
    d.progress, d.ach_local, d.pending_invites = {}, {}, {}
    d.progress_epoch = ns.PROGRESS_EPOCH
  end
  if type(d.progress) ~= "table" then d.progress = {} end
  if type(d.ach_local) ~= "table" then d.ach_local = {} end
  if type(d.pending_invites) ~= "table" then d.pending_invites = {} end
end

local function myGuid()
  local ok, v = ns.call("UnitGUID", "player")
  return ok and ns.guid(v) or nil
end

local function myLevel()
  local ok, v = ns.call("UnitLevel", "player")
  return ok and ns.int_in(v, 1, 100) or nil
end

-- Datensatz des aktuellen Charakters (wird angelegt). nil ohne GUID.
function P.Rec(guid)
  local d = GuildHorizonDB
  if type(d) ~= "table" or type(d.progress) ~= "table" then return nil end
  guid = guid or myGuid()
  if not guid then return nil end
  local r = d.progress[guid]
  if type(r) ~= "table" then
    r = { level = 0, kills = 0, gold_earned = 0, gold_max = 0, gold_now = 0, bank_deposit = 0, invites = 0, invited = {}, since = ns.now() }
    d.progress[guid] = r
  end
  return r
end

function P.Eligible()
  if not ns.Active() then return false end
  local lvl = myLevel()
  return lvl ~= nil and lvl >= ns.ACH_MIN_LEVEL
end

-- Stammdaten (Name, Klasse, Level, Gold) auffrischen; zaehlt nichts.
function P.Touch()
  if not ns.Active() then return end
  local r = P.Rec()
  if not r then return end
  local okc, _, token = ns.call("UnitClass", "player")
  if okc then r.class = ns.class_token(token) or r.class end
  local lvl = myLevel()
  if lvl and lvl > (r.level or 0) then r.level = lvl end
  local fn = S().fullName
  if fn and fn.guid == myGuid() then r.name = fn.name end
  local okm, money = ns.call("GetMoney")
  if okm and type(money) == "number" and money >= 0 then
    r.gold_now = math.floor(money)
    if P.Eligible() and r.gold_now > (r.gold_max or 0) then r.gold_max = r.gold_now end
  end
end

-- ---------------------------------------------------------------- Metriken ueber alle Charaktere dieses Accounts
function P.Metrics()
  local m = { kills = 0, gold_earned = 0, gold_max = 0, bank_deposit = 0, invites = 0, classes = 0, class_set = {}, guild_size = 0 }
  local d = GuildHorizonDB
  if type(d) == "table" and type(d.guild_size) == "number" then m.guild_size = d.guild_size end
  if type(d) == "table" and type(d.progress) == "table" then
    for _, r in pairs(d.progress) do
      if type(r) == "table" then
        m.kills = m.kills + (r.kills or 0)
        m.gold_earned = m.gold_earned + (r.gold_earned or 0)
        m.bank_deposit = m.bank_deposit + (r.bank_deposit or 0)
        m.invites = m.invites + (r.invites or 0)
        if (r.gold_max or 0) > m.gold_max then m.gold_max = r.gold_max end
        if r.class and (r.level or 0) >= ns.CLASS_LEVEL_GOAL then m.class_set[r.class] = true end
      end
    end
  end
  m.classes = ns.count(m.class_set)
  return m
end

function P.Points()
  local d = GuildHorizonDB
  local sum, n = 0, 0
  if type(d) == "table" and type(d.ach_local) == "table" then
    for id in pairs(d.ach_local) do
      local a = ns.ACH_BY_ID[id]
      if a then sum, n = sum + a.points, n + 1 end
    end
  end
  return sum, n
end

function P.FormatValue(a, v)
  if a.unit == "gold" then return tostring(math.floor((v or 0) / 10000)) end
  return tostring(math.floor(v or 0))
end

-- Prueft den Katalog gegen die Zaehler; neu erreichte Erfolge werden vermerkt und gemeldet.
function P.Evaluate(silent)
  local d = GuildHorizonDB
  if type(d) ~= "table" or type(d.ach_local) ~= "table" then return end
  local m = P.Metrics()
  for _, a in ipairs(ns.ACHIEVEMENTS) do
    if not d.ach_local[a.id] and (m[a.metric] or 0) >= a.goal then
      d.ach_local[a.id] = ns.now()
      if not silent and not (d.settings and d.settings.notify == false) then
        local t = ns.TIERS[a.tier]
        ns.say("Erfolg freigeschaltet: " .. a.title .. " (" .. (t and t.name or "?") .. ", " .. a.points .. " Punkte, vorläufig)")
      end
    end
  end
end

-- ---------------------------------------------------------------- Ereignisse
function P.OnMoney()
  if not ns.Active() then return end
  local ok, money = ns.call("GetMoney")
  if not ok or type(money) ~= "number" or money < 0 then return end
  money = math.floor(money)
  local st = S()
  local delta = st.lastMoney and (money - st.lastMoney) or 0
  st.lastMoney = money
  local r = P.Rec()
  if not r then return end
  r.gold_now = money
  if not P.Eligible() then return end
  if delta > 0 then r.gold_earned = (r.gold_earned or 0) + delta end
  if money > (r.gold_max or 0) then r.gold_max = money end
  local pend = st.pendingDeposit
  if pend then
    if ns.now() - pend.at > P.DEPOSIT_WAIT then
      st.pendingDeposit = nil
    elseif delta < 0 and -delta >= pend.amount then
      r.bank_deposit = (r.bank_deposit or 0) + pend.amount
      st.pendingDeposit = nil
    end
  end
  P.Evaluate()
end

function P.OnLevel(level)
  if not ns.Active() then return end
  local r = P.Rec()
  if not r then return end
  local lvl = ns.int_in(level, 1, 100) or myLevel()
  if lvl and lvl > (r.level or 0) then r.level = lvl end
  P.Touch()
  P.Evaluate()
end

-- Monster/Gegner zaehlen NUR, wenn der Kill Ruf oder Ehre gibt: PARTY_KILL des Spielers + eine Ruf-/Ehre-Meldung
-- im Abstand von hoechstens REWARD_WINDOW Sekunden (egal welche zuerst kommt). Die Kampflog-Argumente kommen je nach
-- Client als Event-Argumente oder ueber CombatLogGetCurrentEventInfo (im Forever-Client fehlt Letzteres, siehe 0.4.1).
-- Faellt die Ruf-/Ehre-Registrierung aus, zaehlen alle Kills (S.rewardFallback).
P.REWARD_WINDOW = 3

function P.CountKill()
  local st = S()
  if not P.Eligible() then return end
  local r = P.Rec()
  if not r then return end
  r.kills = (r.kills or 0) + 1
  st.diag.counted = st.diag.counted + 1
  P.Evaluate()
end

function P.OnCombat(...)
  local st = S()
  local d = st.diag
  d.combat = d.combat + 1
  local ts, sub, a3, a4, a5, a6, a7, a8
  if (...) ~= nil then                -- Argumente kamen mit dem Event (Zeitstempel an erster Stelle)
    ts, sub, a3, a4, a5, a6, a7, a8 = ...
  elseif st.combatFn then
    ts, sub, a3, a4, a5, a6, a7, a8 = st.combatFn()
  end
  if sub ~= "PARTY_KILL" then return end
  -- Layout mit hideCaster (boolean an 3. Stelle): Quelle = 4., Ziel = 8.; altes Layout: Quelle = 3., Ziel = 6.
  local src, dest
  if type(a3) == "boolean" then src, dest = a4, a8 else src, dest = a3, a6 end
  if src ~= st.guid or type(dest) ~= "string" then return end
  if string.sub(dest, 1, 9) ~= "Creature-" and string.sub(dest, 1, 7) ~= "Player-" then return end
  d.kills = d.kills + 1
  if st.rewardFallback then return P.CountKill() end
  local now = ns.clock()
  if st.lastReward and now - st.lastReward <= P.REWARD_WINDOW then
    st.lastReward = nil
    P.CountKill()
  else
    st.pendingKill = now
  end
end

-- Ruf- oder Ehre-Meldung: gehoert zu einem gerade erledigten Gegner (oder wartet auf dessen Kill).
function P.OnReward()
  local st = S()
  st.diag.rewards = st.diag.rewards + 1
  local now = ns.clock()
  if st.pendingKill and now - st.pendingKill <= P.REWARD_WINDOW then
    st.pendingKill = nil
    P.CountKill()
  else
    st.lastReward = now
  end
end

function P.OnDeposit(amount)
  if not ns.Active() or type(amount) ~= "number" or amount <= 0 then return end
  S().pendingDeposit = { amount = math.floor(amount), at = ns.now() }
end

function P.OnInvite(name)
  if not ns.Active() then return end
  local k = key(name)
  local d = GuildHorizonDB
  if not k or type(d) ~= "table" then return end
  local st = S()
  if st.rosterKeys and st.rosterKeys[k] then return end     -- ist bereits Mitglied
  local pend = d.pending_invites
  local now, n = ns.now(), 0
  for pk, p in pairs(pend) do
    if now - (p.at or 0) > P.INVITE_TTL then pend[pk] = nil else n = n + 1 end
  end
  if n >= P.PENDING_MAX then return end
  local guid = myGuid()
  if guid then pend[k] = { at = now, guid = guid } end
end

-- Neu im Roster aufgetauchte, zuvor eingeladene Namen -> Aufnahme zaehlt fuer den Einladenden (einmal je Name).
function P.OnRoster(entries)
  entries = entries or {}
  local st = S()
  local keys = {}
  for _, e in ipairs(entries or {}) do
    local k = key(e.name)
    if k then keys[k] = true end
  end
  st.rosterKeys = keys
  local d = GuildHorizonDB
  if type(d) == "table" and #entries > 0 then d.guild_size = #entries end
  if type(d) ~= "table" or type(d.pending_invites) ~= "table" then return end
  local changed = false
  for pk, p in pairs(d.pending_invites) do
    if keys[pk] then
      d.pending_invites[pk] = nil
      local r = P.Rec(p.guid)
      if r and (r.level or 0) >= 0 and not r.invited[pk] and ns.count(r.invited) < P.INVITED_MAX then
        -- Mindeststufe des Einladenden gilt zum Zeitpunkt der Einladung (hier nicht neu geprueft)
        r.invited[pk] = ns.now()
        r.invites = ns.count(r.invited)
        changed = true
      end
    end
  end
  if changed then P.Evaluate() end
end

-- ---------------------------------------------------------------- Start / Haken
function P.InstallHooks()
  local st = S()
  if st.hooks then return end
  st.hooks = { deposit = false, invite = false }
  local hs = ns.api("hooksecurefunc")
  if type(hs) ~= "function" then return end
  if type(ns.api("DepositGuildBankMoney")) == "function" then
    st.hooks.deposit = pcall(hs, "DepositGuildBankMoney", function(amount) pcall(P.OnDeposit, amount) end)
  end
  if type(ns.api("GuildInvite")) == "function" then
    st.hooks.invite = pcall(hs, "GuildInvite", function(name) pcall(P.OnInvite, name) end)
  elseif type(ns.api("C_GuildInfo.Invite")) == "function" then
    st.hooks.invite = pcall(hs, ns.api("C_GuildInfo"), "Invite", function(name) pcall(P.OnInvite, name) end)
  end
end

function P.Start()
  local st = S()
  st.guid = myGuid()
  local fn = ns.api("CombatLogGetCurrentEventInfo")
  st.combatFn = type(fn) == "function" and fn or nil
  st.diag = st.diag or { combat = 0, kills = 0, rewards = 0, counted = 0 }
  local ok, money = ns.call("GetMoney")
  if ok and type(money) == "number" then st.lastMoney = math.floor(money) end   -- Ausgangswert, zaehlt nichts
  P.InstallHooks()
  P.Touch()
  P.Evaluate(true)
end
