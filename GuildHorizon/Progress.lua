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
P.SET_MAX = 400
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
    r = { level = 0, kills = 0, gold_earned = 0, gold_max = 0, gold_now = 0, bank_deposit = 0, invites = 0, invited = {}, since = ns.now(),
          honor = 0, days = {}, zones = {} }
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
  P.ScanSkills()
  if P.Eligible() then
    r.days = r.days or {}
    local day = math.floor(ns.now() / 86400)
    if not r.days[day] and ns.count(r.days) < P.SET_MAX then r.days[day] = true end
    P.OnZone()
  end
end

-- Berufe: Namen (deutsch/englisch, kleingeschrieben) der Haupt- und Nebenberufe. Andere Sprachen werden nicht erkannt.
P.PRIMARY = {}
for _, n in ipairs({ "alchemie", "alchemy", "schmiedekunst", "blacksmithing", "verzauberkunst", "enchanting", "ingenieurskunst", "engineering",
                     "kräuterkunde", "herbalism", "lederverarbeitung", "leatherworking", "bergbau", "mining", "kürschnerei", "skinning",
                     "schneiderei", "tailoring", "juwelenschleifen", "jewelcrafting", "inschriftenkunde", "inscription" }) do P.PRIMARY[n] = true end
P.SECONDARY = {}
for _, n in ipairs({ "angeln", "fishing", "kochkunst", "cooking", "erste hilfe", "first aid", "archäologie", "archaeology" }) do P.SECONDARY[n] = true end

-- Berufsstufen des aktuellen Charakters lesen. Der Forever-Client hat das Berufe-Fenster der neueren Clients (Praxistest:
-- "Bergbau 259/300"): GetProfessions() liefert Indizes (2 Hauptberufe, dann Archaeologie, Angeln, Kochkunst, Erste Hilfe),
-- GetProfessionInfo(index) Name und Stufe. Fallback: GetNumSkillLines/GetSkillLineInfo (aeltere Clients; zugeklappte
-- Ueberschriften koennen Eintraege verbergen). UNVERIFIED im Detail.
function P.ScanSkills()
  if not ns.Active() then return end
  local r = P.Rec()
  if not r then return end
  local found, kinds = {}, {}
  local ok, a, b, c, d, e, f = ns.call("GetProfessions")
  if ok and (a or b or c or d or e or f) then
    for slot, idx in ipairs({ a or false, b or false, c or false, d or false, e or false, f or false }) do
      if idx then
        local oki, name, _, rank = ns.call("GetProfessionInfo", idx)
        if oki and type(name) == "string" and type(rank) == "number" then
          local nm = ns.trunc(name, 40)
          found[nm] = math.floor(rank)
          kinds[nm] = slot <= 2 and "p" or "s"
        end
      end
    end
  else
    local okn, n = ns.call("GetNumSkillLines")
    if okn and type(n) == "number" then
      for i = 1, math.min(n, 80) do
        local oks, name, header, _, rank = ns.call("GetSkillLineInfo", i)
        if oks and type(name) == "string" and not header and type(rank) == "number" then
          local low = string.lower(name)
          if P.PRIMARY[low] or P.SECONDARY[low] then
            local nm = ns.trunc(name, 40)
            found[nm] = math.floor(rank); kinds[nm] = P.PRIMARY[low] and "p" or "s"
          end
        end
      end
    end
  end
  if next(found) == nil then return end
  r.skills = type(r.skills) == "table" and r.skills or {}
  r.skill_kind = type(r.skill_kind) == "table" and r.skill_kind or {}
  local changed = false
  for name, rank in pairs(found) do
    r.skill_kind[name] = kinds[name]
    if (r.skills[name] or 0) < rank then r.skills[name] = rank; changed = true end   -- nur Zunahmen (Verlernen aendert nichts)
  end
  if changed then P.Evaluate() end
end

function P.OnSkills()
  local st = S()
  local now = ns.clock()
  if st.lastSkillScan and now - st.lastSkillScan < 5 then return end
  st.lastSkillScan = now
  P.ScanSkills()
end

-- Besuchte Zonen (Namen, je Charakter, begrenzt)
function P.OnZone()
  if not P.Eligible() then return end
  local r = P.Rec()
  if not r then return end
  local ok, z = ns.call("GetRealZoneText")
  if not ok or type(z) ~= "string" or z == "" then ok, z = ns.call("GetZoneText") end
  if not ok or type(z) ~= "string" or z == "" then return end
  z = ns.trunc(z, 64)
  r.zones = r.zones or {}
  if not r.zones[z] and ns.count(r.zones) < P.SET_MAX then
    r.zones[z] = true
    P.Evaluate()
  end
end

-- ---------------------------------------------------------------- Metriken ueber alle Charaktere dieses Accounts
function P.Metrics()
  local m = { xp = 0, kills = 0, gold_earned = 0, gold_max = 0, bank_deposit = 0, invites = 0, classes = 0, class_set = {}, guild_size = 0,
              max_level = 0, days_active = 0, zones = 0, honor = 0, prof_max = 0, prof_sec = 0, prof_n = 0, prof_masters = 0, class_lv = {}, classes_45 = 0, classes_60 = 0 }
  local daySet, zoneSet, masterSet = {}, {}, {}
  local d = GuildHorizonDB
  if type(d) == "table" and type(d.guild_size) == "number" then m.guild_size = d.guild_size end
  if type(d) == "table" and type(d.progress) == "table" then
    for _, r in pairs(d.progress) do
      if type(r) == "table" then
        m.kills = m.kills + (r.kills or 0)
        m.xp = m.xp + (r.xp or 0)
        m.gold_earned = m.gold_earned + (r.gold_earned or 0)
        m.bank_deposit = m.bank_deposit + (r.bank_deposit or 0)
        m.invites = m.invites + (r.invites or 0)
        m.honor = m.honor + (r.honor or 0)
        if (r.level or 0) > m.max_level then m.max_level = r.level end
        for d in pairs(r.days or {}) do daySet[d] = true end
        for z in pairs(r.zones or {}) do zoneSet[z] = true end
        if (r.gold_max or 0) > m.gold_max then m.gold_max = r.gold_max end
        if type(r.skills) == "table" then
          local n = 0
          for name, rank in pairs(r.skills) do
            if type(rank) == "number" then
              local low = string.lower(tostring(name))
              local kind = type(r.skill_kind) == "table" and r.skill_kind[name] or (P.PRIMARY[low] and "p" or (P.SECONDARY[low] and "s" or nil))
              if kind == "p" then
                if rank >= 1 then n = n + 1 end
                if rank > m.prof_max then m.prof_max = rank end
                if rank >= 300 then masterSet[low] = true end
              elseif kind == "s" and rank > m.prof_sec then m.prof_sec = rank end
            end
          end
          if n > m.prof_n then m.prof_n = n end
        end
        if r.class and (r.level or 0) > (m.class_lv[r.class] or 0) then m.class_lv[r.class] = r.level end
        if r.class and (r.level or 0) >= ns.CLASS_LEVEL_GOAL then m.class_set[r.class] = true end
      end
    end
  end
  m.classes = ns.count(m.class_set)
  for tok, lv in pairs(m.class_lv) do
    m["cls_" .. tok] = lv
    if lv >= 45 then m.classes_45 = m.classes_45 + 1 end
    if lv >= 60 then m.classes_60 = m.classes_60 + 1 end
  end
  m.prof_masters = ns.count(masterSet)
  m.days_active, m.zones = ns.count(daySet), ns.count(zoneSet)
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
      if not silent and ns.Hud then pcall(ns.Hud.Banner, a) end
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

-- Gegner zaehlen. Im Forever-Client kommt COMBAT_LOG_EVENT_UNFILTERED nicht an (Praxistest: 0 Ereignisse, auch
-- CombatLogGetCurrentEventInfo fehlt). Darum werden Kills zusaetzlich (und vor allem) aus den Chat-Zeilen gelesen, z. B.
-- "Euer Charakter besiegt Salzsteinkristallhaut." Welches Chat-Ereignis die Zeile liefert, ist unverified: es werden
-- mehrere Kandidaten registriert und der Text geprueft; die Diagnose (Info-Reiter, /gh log) zeigt, woher sie kommt.
-- Standard: Ein Kill zaehlt nur, wenn innerhalb REWARD_WINDOW Sekunden (vor oder nach dem Kill) eine Ruf- oder Ehre-Meldung
-- kommt (Einstellung kills_need_reward). Fehlen beide Events oder ist die Einstellung aus, zaehlt jeder Kill.
P.REWARD_WINDOW = 3
P.DEDUP_WINDOW = 0.3
P.KILL_PATTERNS = {
  "^Euer Charakter besiegt (.+)%.$",
  "^Ihr habt (.+) getötet[%.!]?$",
  "^You have slain (.+)[%.!]$",
  "^Your character defeats (.+)%.$",
}

local function fromGlobalString(g)
  if type(g) ~= "string" or not string.find(g, "%%s") then return nil end
  local pat = string.gsub(g, "([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
  pat = string.gsub(pat, "%%%%s", "(.+)")
  return "^" .. pat .. "$"
end

function P.KillName(text)
  if type(text) ~= "string" then return nil end
  text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
  text = string.gsub(text, "|r", "")
  text = string.gsub(text, "^%s*%[%d+:%d+[:%d]*%]%s*", "")   -- Zeitstempel eines Chat-Addons
  for _, pat in ipairs(P.KILL_PATTERNS) do
    local n = string.match(text, pat)
    if n then return n end
  end
  local g = P.globalPatterns
  if not g then
    g = {}
    for _, key in ipairs({ "SELFKILLOTHER", "PARTYKILLOTHER" }) do
      local gp = fromGlobalString(ns.api(key))
      if gp then g[#g + 1] = gp end
    end
    P.globalPatterns = g
  end
  for _, pat in ipairs(g) do
    local n = string.match(text, pat)
    if n then return n end
  end
  return nil
end

-- "X stirbt, Ihr erhaltet N Erfahrung." (Standard-Zeile fuer Kills mit Erfahrung): zugleich Kill-Beleg und Belohnung. Kritter und
-- graue Gegner geben keine Erfahrung und zaehlen damit (bei Standard-Einstellung) nicht. Wortlaut unverified.
P.XP_PATTERNS = { "^(.+) stirbt, Ihr erhaltet %d+ Erfahrung", "^(.+) dies, you gain %d+ experience" }
local function clean(text)
  text = string.gsub(text, "|c%x%x%x%x%x%x%x%x", "")
  text = string.gsub(text, "|r", "")
  text = string.gsub(text, "^%s*%[%d+:%d+[:%d]*%]%s*", "")
  return text
end
function P.XpName(text)
  if type(text) ~= "string" or not (string.find(text, "Erfahrung", 1, true) or string.find(text, "experience", 1, true)) then return nil end
  text = clean(text)
  for _, pat in ipairs(P.XP_PATTERNS) do
    local n = string.match(text, pat)
    if n then return n end
  end
  local g = P.xpGlobal
  if g == nil then
    g = {}
    local gs = ns.api("COMBATLOG_XPGAIN_FIRSTPERSON")
    if type(gs) == "string" then
      local pat = string.gsub(gs, "([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
      pat = string.gsub(pat, "%%%%s", "(.+)"); pat = string.gsub(pat, "%%%%d", "%%d+")
      g[1] = "^" .. pat
    end
    P.xpGlobal = g
  end
  for _, pat in ipairs(g) do
    local n = string.match(text, pat)
    if n then return n end
  end
  return nil
end

-- Zeilen mit Erfahrung, die KEIN Gegner-Kill sind (Entdeckung, Quest): zaehlen nicht
P.XP_NONKILL = { "entdeckt", "discovered", "Quest", "Aufgabe", "abgeschlossen", "completed" }

-- Erfahrungs-Zeile (CHAT_MSG_COMBAT_XP_GAIN bzw. dieselbe Zeile im Chatfenster). Genuegt "<Zahl> Erfahrung": der Gegnername
-- wird nur zur Doppelerkennung genutzt, nicht mehr vorausgesetzt (Wortlaut-Varianten, Gruppen-/Ruhebonus).
function P.XpLine(text)
  if type(text) ~= "string" then return false end
  local clean_text = clean(text)
  local xp = string.match(clean_text, "(%d+)%s+[Ee]rfahrung") or string.match(clean_text, "(%d+)%s+[Ee]xperience")
  if not xp then return false end
  for _, w in ipairs(P.XP_NONKILL) do
    if string.find(clean_text, w, 1, true) then return false end
  end
  local st = S()
  local now = ns.clock()
  -- dieselbe Zeile ueber zwei Wege (Ereignis + Chatfenster) im selben Augenblick
  if st.lastXp and st.lastXp.text == clean_text and now - st.lastXp.at < 0.25 then return true end
  st.lastXp = { text = clean_text, at = now }
  local name = P.XpName(clean_text)
  st.diag.xp = (st.diag.xp or 0) + 1
  if not name then st.diag.xpUnnamed = (st.diag.xpUnnamed or 0) + 1 end
  if P.Eligible() then
    local r = P.Rec()
    if r then r.xp = (r.xp or 0) + (tonumber(xp) or 0) end   -- Erfahrung aus Gegnern, je Charakter
  end
  P.KillSeen("xp", name)
  P.OnReward("xp")
  return true
end

function P.NeedReward()
  local set = GuildHorizonDB and GuildHorizonDB.settings
  return not (set and set.kills_need_reward == false) and not S().rewardFallback
end

function P.CountKill()
  local st = S()
  if not P.Eligible() then return end
  local r = P.Rec()
  if not r then return end
  r.kills = (r.kills or 0) + 1
  st.diag.counted = st.diag.counted + 1
  P.Evaluate()
  local set = GuildHorizonDB and GuildHorizonDB.settings
  if set and set.kill_chat == true then
    ns.say("Gegner: " .. r.kills .. "  ·  Erfahrung: " .. (r.xp or 0))
  end
end

-- Ein eigener Kill wurde erkannt (aus dem Kampflog oder aus einer Chat-Zeile).
function P.KillSeen(source, name)
  local st = S()
  local now = ns.clock()
  -- gleicher Name ueber einen anderen Weg innerhalb weniger Sekunden = derselbe Kill
  if name and st.lastKillName == name and st.lastKillSrc ~= source and st.lastKillAt and now - st.lastKillAt < 3 then return end
  st.lastKillName = name or st.lastKillName
  -- derselbe Kill kann ueber Kampflog UND Chat gemeldet werden: nur wenn die Quelle wechselt, gilt das Fenster
  if st.lastKillAt and st.lastKillSrc ~= source and now - st.lastKillAt < P.DEDUP_WINDOW then return end
  st.lastKillAt, st.lastKillSrc = now, source
  st.diag.kills = st.diag.kills + 1
  if not P.NeedReward() then return P.CountKill() end
  if st.lastReward and now - st.lastReward <= P.REWARD_WINDOW then
    st.lastReward = nil
    P.CountKill()
  else
    st.pendingKill = now
  end
end

-- Kampflog-Weg (andere Clients): PARTY_KILL des Spielers. Argumente je Client als Event-Argumente oder per Funktion.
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
  P.KillSeen("combat")
end

-- Chat-Weg: Kandidaten-Ereignisse; Text auf eine Kill-Meldung pruefen (Fehler, z. B. geschuetzter Text, werden verschluckt).
P.LOG_MAX = 60
function P.OnChat(event, text)
  local st = S()
  local d = st.diag
  d.chat[event] = (d.chat[event] or 0) + 1
  if st.logChat and st.logCount < P.LOG_MAX then
    st.logCount = st.logCount + 1
    local okp, shown = pcall(tostring, text)
    ns.say("[" .. event .. "] " .. (okp and shown or "?"))
    if st.logCount == P.LOG_MAX then ns.say("Protokoll beendet (" .. P.LOG_MAX .. " Zeilen). Neu starten mit /gh log.") end
  end
  pcall(P.XpLine, text)
  local ok, name = pcall(P.KillName, text)
  if ok and name then
    d.killMsg = d.killMsg + 1
    d.killEvent = event
    d.lastKill = name
    P.KillSeen("chat", name)
  end
end

-- Dritter Weg: fertig formatierte Zeilen der Chatfenster (der Kampflog-Reiter erzeugt "Euer Charakter besiegt X." selbst aus dem
-- Kampflog, es gibt dafuer kein Chat-Ereignis). Kein Protokollieren hier (ns.say loest AddMessage aus -> Endlosschleife).
function P.OnLine(text)
  local st = S()
  if st.inLine or not ns.Active() or type(text) ~= "string" then return end
  st.inLine = true
  pcall(function()
    local d = st.diag
    d.lines = (d.lines or 0) + 1
    if st.logChat and st.logCount < P.LOG_MAX and (string.find(text, "besiegt", 1, true) or string.find(text, "stirbt", 1, true)
        or string.find(text, "Erfahrung", 1, true) or string.find(text, "Ehre", 1, true) or string.find(text, "Ruf", 1, true)) then
      st.logCount = st.logCount + 1
      ns.say("[Zeile] " .. string.sub(text, 1, 160))
    end
    local name = P.KillName(text)
    if name then
      d.killMsg = d.killMsg + 1
      d.killEvent = d.killEvent or "AddMessage"
      d.lastKill = name
      d.viaLine = (d.viaLine or 0) + 1
      P.KillSeen("line", name)
    end
    P.XpLine(text)
  end)
  st.inLine = false
end

function P.ToggleLog(on)
  local st = S()
  if on == nil then on = not st.logChat end
  st.logChat, st.logCount = on and true or false, 0
  ns.say(on and ("Chat-Protokoll an: die nächsten " .. P.LOG_MAX .. " Kampf-/System-Zeilen erscheinen hier (Ereignisname + Text). Beende mit /gh log.")
          or "Chat-Protokoll aus.")
end

-- Ruf- oder Ehre-Meldung: gehoert zu einem gerade erledigten Gegner (oder wartet auf dessen Kill). Ehre zaehlt zusaetzlich
-- als ehrenhafter Sieg (PvP-Erfolge).
function P.OnReward(kind)
  local st = S()
  st.diag.rewards = st.diag.rewards + 1
  local now = ns.clock()
  if kind == "honor" and P.Eligible() then
    local r = P.Rec()
    if r then r.honor = (r.honor or 0) + 1; P.Evaluate() end
  end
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
  st.hooks = { deposit = false, invite = false, lines = 0 }
  local hs = ns.api("hooksecurefunc")
  if type(hs) ~= "function" then return end
  for i = 1, 10 do
    local cf = ns.api("ChatFrame" .. i)
    if type(cf) == "table" and type(cf.AddMessage) == "function" then
      if pcall(hs, cf, "AddMessage", function(_, text) P.OnLine(text) end) then st.hooks.lines = st.hooks.lines + 1 end
    end
  end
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
  st.diag = st.diag or {}
  for k, v in pairs({ combat = 0, kills = 0, rewards = 0, counted = 0, killMsg = 0, chat = {} }) do if st.diag[k] == nil then st.diag[k] = v end end
  local ok, money = ns.call("GetMoney")
  if ok and type(money) == "number" then st.lastMoney = math.floor(money) end   -- Ausgangswert, zaehlt nichts
  P.InstallHooks()
  if ns.Rolls then pcall(ns.Rolls.InstallHooks) end
  P.Touch()
  P.Evaluate(true)
end
