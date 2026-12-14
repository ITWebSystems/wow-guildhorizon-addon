-- Berufe: eigene gelernte Rezepte lesen, in der Gilde teilen (Opt-out) und durchsuchen ("/ghs NAME" oder Reiter "Berufe").
-- Eigene Umsetzung ohne fremde Rezepttabellen: Es zaehlen nur Rezept-IDs, die der Client selbst als "gelernt" meldet
-- (C_TradeSkillUI bzw. die alte Handwerks-API). Namen kommen aus dem Client (gemerkter Name beim Lesen, sonst Zauber-API).
-- Austausch ueber Addon-Nachrichten im Gildenkanal (Praefix GHPRO), nur Rezept-IDs und Stufen, nie Namen von Rezepten:
--   P1|Beruf|Stufe|Max|Anzahl|Teil|Teile|id,id,...    (ein Beruf in mehreren Teilen < 255 Byte)
--   PREQ                                              bittet alle anderen, ihre Berufe zu senden
-- Alles im Forever-Client UNVERIFIED (docs/api-compatibility.md): Ereignisnamen, Rueckgabeformen, Addon-Nachrichten.
local _, ns = ...
local P = {}
ns.Professions = P

P.PREFIX = "GHPRO"
P.EVENT_LIST = { "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE" }
P.ISEVENT = {}
for _, ev in ipairs(P.EVENT_LIST) do P.ISEVENT[ev] = true end

P.MAX_IDS = 700            -- Rezepte je Beruf
P.MAX_PROFS = 8            -- Berufe je Charakter
P.MAX_MEMBERS = 80         -- Charaktere mit gespeicherten Berufen (eigene Zweitcharaktere mitgezaehlt)
P.CHUNK = 190              -- Bytes Rezept-IDs je Nachricht
P.SEND_GAP = 1.0           -- s zwischen zwei Nachrichten
P.HELLO_DELAY = 25         -- s nach Aktivierung: eigene Berufe senden und Liste anfragen
P.REQ_MIN = 120            -- s zwischen zwei Anfragen
P.REPLY_MIN = 120          -- s zwischen zwei Antworten auf Anfragen
P.SCAN_DELAY = 0.8         -- s nach einem Ereignis lesen (die Liste laedt noch)

local state = { registered = false, queue = {}, buf = {}, lastReq = -1000, lastReply = -1000, nextSend = 0, sent = 0, received = 0, scans = 0 }
P.diag = state

local function db() return GuildHorizonDB end

function P.SyncOn()
  local s = db() and db().settings
  return not (s and s.sync == false)
end

-- "Berufe mit der Gilde teilen": Standard an (Rezepte sind oeffentlich, die Blizzard-API zeigt sie ohnehin)
function P.ShareOn()
  local s = db() and db().settings
  return not (s and s.share_professions == false)
end

local function store()
  local d = db()
  if type(d) ~= "table" then return nil end
  if type(d.profs) ~= "table" then d.profs = {} end
  return d.profs
end

local function names()
  local d = db()
  if type(d) ~= "table" then return {} end
  if type(d.recipe_names) ~= "table" then d.recipe_names = {} end
  return d.recipe_names
end

-- ---------------------------------------------------------------- Namen
local UP = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü" }
function P.Fold(s)
  s = string.lower(tostring(s or ""))
  s = string.gsub(s, "[\195][\132\150\156]", function(c) return UP[c] end)
  s = string.gsub(s, "ä", "ae"); s = string.gsub(s, "ö", "oe"); s = string.gsub(s, "ü", "ue"); s = string.gsub(s, "ß", "ss")
  return s
end

function P.RecipeName(id)
  local n = names()[id]
  if type(n) == "string" and n ~= "" then return n end
  local ok, v = ns.call("C_Spell.GetSpellName", id)
  if ok and type(v) == "string" and v ~= "" then return v end
  ok, v = ns.call("GetSpellInfo", id)
  if ok and type(v) == "string" and v ~= "" then return v end
  return nil
end

-- ---------------------------------------------------------------- eigene Berufe lesen
local function idsString(set)
  local list = {}
  for id in pairs(set) do list[#list + 1] = id end
  table.sort(list)
  if #list > P.MAX_IDS then for i = #list, P.MAX_IDS + 1, -1 do list[i] = nil end end
  return table.concat(list, ","), #list
end

-- Beruf speichern; true wenn sich etwas geaendert hat
function P.Commit(who, prof, rank, max, set)
  local all = store()
  if not all or type(who) ~= "string" or type(prof) ~= "string" or prof == "" then return false end
  local ids, n = idsString(set)
  if n == 0 then return false end
  if not all[who] then
    if ns.count(all) >= P.MAX_MEMBERS then return false end
    all[who] = {}
  end
  local cur = all[who][prof]
  if not cur and ns.count(all[who]) >= P.MAX_PROFS then return false end
  local changed = not cur or cur.ids ~= ids or cur.rank ~= rank or cur.max ~= max
  all[who][prof] = { rank = rank, max = max, ids = ids, n = n, at = ns.now() }
  return changed
end

local function link2id(link)
  if type(link) ~= "string" then return nil end
  local id = string.match(link, "|H[%a]+:(%d+)") or string.match(link, "enchant:(%d+)") or string.match(link, "spell:(%d+)")
  return ns.int_in(tonumber(id), 1, 2147483647)
end

-- Berufsname: das Berufsfenster meldet auf Forever oft nur die Beruf-ID (professionID), nicht den Namen.
-- Englische Namen nur als letzter Notnagel (Skill-Linien-IDs sind in allen Clients gleich).
local EN = { [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [182] = "Herbalism", [185] = "Cooking",
             [186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing", [393] = "Skinning", [755] = "Jewelcrafting", [773] = "Inscription" }
local function profName(info)
  local n = info.professionName or info.parentProfessionName
  if type(n) == "string" and n ~= "" then return ns.str(n, 24) end
  for _, id in ipairs({ info.parentProfessionID or 0, info.professionID or 0 }) do
    if id > 0 then
      local ok, pi = ns.call("C_TradeSkillUI.GetProfessionInfoBySkillLineID", id)
      if ok and type(pi) == "table" and type(pi.professionName) == "string" and pi.professionName ~= "" then return ns.str(pi.professionName, 24) end
      if EN[id] then return EN[id] end
    end
  end
  return nil
end

-- weitere Wege zum Berufsnamen: Skill-Linie des Rezepts, Wurzel-Kategorie des Rezepts, Fenstertitel
local function keys(t)
  local k = {}
  if type(t) == "table" then for key, v in pairs(t) do if type(v) ~= "table" and type(v) ~= "function" then k[#k + 1] = tostring(key) .. "=" .. tostring(v) end end end
  table.sort(k)
  return table.concat(k, ","), nil
end

local function nameFallback(rid, ri)
  local ok, line = ns.call("C_TradeSkillUI.GetTradeSkillLineForRecipe", rid)
  if ok and type(line) == "number" and line > 0 then
    local okp, pi = ns.call("C_TradeSkillUI.GetProfessionInfoBySkillLineID", line)
    if okp and type(pi) == "table" and type(pi.professionName) == "string" and pi.professionName ~= "" then return ns.str(pi.professionName, 24), "Skill-Linie" end
    local okn, nm = ns.call("C_TradeSkillUI.GetTradeSkillDisplayName", line)
    if okn and type(nm) == "string" and nm ~= "" then return ns.str(nm, 24), "Anzeigename" end
    if EN[line] then return EN[line], "englisch" end
  end
  local cat = type(ri) == "table" and ri.categoryID
  for _ = 1, 6 do
    if not cat or cat == 0 then break end
    local okc, ci = ns.call("C_TradeSkillUI.GetCategoryInfo", cat)
    if not (okc and type(ci) == "table") then break end
    if not ci.parentCategoryID or ci.parentCategoryID == 0 then
      if type(ci.name) == "string" and ci.name ~= "" then return ns.str(ci.name, 24), "Kategorie" end
      break
    end
    cat = ci.parentCategoryID
  end
  for _, n in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
    local f = ns.api(n)
    if type(f) == "table" then
      local t = f.TitleContainer and f.TitleContainer.TitleText or f.TitleText
      if type(t) == "table" and type(t.GetText) == "function" then
        local okt, txt = pcall(t.GetText, t)
        if okt and type(txt) == "string" and txt ~= "" then return ns.str(txt, 24), "Titel" end
      end
    end
  end
  return nil
end

local function trace(msg)
  state.trace = msg
end

-- moderne Oberflaeche (C_TradeSkillUI): Name, Stufe, Rezeptliste
local function readModern()
  if type(ns.api("C_TradeSkillUI.GetAllRecipeIDs")) ~= "function" and type(ns.api("C_TradeSkillUI.GetFilteredRecipeIDs")) ~= "function" then
    trace("C_TradeSkillUI fehlt"); return nil
  end
  local okd, changing = ns.call("C_TradeSkillUI.IsDataSourceChanging")
  if okd and changing then trace("Datenquelle wechselt"); state.scanAt = ns.now() + 1; return nil end
  local okc, ids = ns.call("C_TradeSkillUI.GetAllRecipeIDs")
  if not (okc and type(ids) == "table") then
    okc, ids = ns.call("C_TradeSkillUI.GetFilteredRecipeIDs")
  end
  if not (okc and type(ids) == "table") or #ids == 0 then trace("Rezeptliste leer"); return nil end
  for _, fn in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting", "IsTradeSkillGuildMember" }) do
    local ok, v = ns.call("C_TradeSkillUI." .. fn)
    if ok and v then trace("fremder Beruf (" .. fn .. ")"); return nil, "fremd" end   -- nur der eigene Beruf
  end
  local ok, info = ns.call("C_TradeSkillUI.GetChildProfessionInfo")
  if not (ok and type(info) == "table") or (info.professionID == 0 and not info.professionName) then ok, info = ns.call("C_TradeSkillUI.GetBaseProfessionInfo") end
  if not (ok and type(info) == "table") then trace("keine Berufsinfo"); return nil end
  local prof = profName(info)
  local set, nm = {}, names()
  local cnt, firstId, firstInfo = 0, nil, nil
  for _, id in ipairs(ids) do
    local oki, ri = ns.call("C_TradeSkillUI.GetRecipeInfo", id)
    if oki and type(ri) == "table" and ri.learned then
      local rid = ns.int_in(tonumber(id), 1, 2147483647)
      if rid then
        set[rid] = true
        if not firstId then firstId, firstInfo = rid, ri end
        if type(ri.name) == "string" and ri.name ~= "" and ns.count(nm) < 6000 then nm[rid] = ns.str(ri.name, 64) end
        cnt = cnt + 1
      end
    end
  end
  local via = "Info"
  if not prof and firstId then prof, via = nameFallback(firstId, firstInfo) end
  if not prof then trace("kein Berufsname; Info{" .. keys(info) .. "} Rezept{" .. keys(firstInfo) .. "}"); return nil end
  state.nameVia = via
  trace(prof .. ": " .. #ids .. " Rezepte, " .. cnt .. " gelernt")
  return { prof = prof, rank = ns.int_in(tonumber(info.skillLevel), 0, 1000) or 0, max = ns.int_in(tonumber(info.maxSkillLevel), 0, 1000) or 0, set = set }
end

-- alte Handwerks-API (GetNumTradeSkills / GetNumCrafts), falls vorhanden
local function readLegacy()
  local set, nm, prof, rank, max = {}, names(), nil, 0, 0
  local ok, name, r, m = ns.call("GetTradeSkillLine")
  if ok and type(name) == "string" and name ~= "" and name ~= "UNKNOWN" then
    prof, rank, max = ns.str(name, 24), tonumber(r) or 0, tonumber(m) or 0
    local okn, n = ns.call("GetNumTradeSkills")
    if okn and type(n) == "number" then
      for i = 1, math.min(n, 1000) do
        local oki, rn, kind = ns.call("GetTradeSkillInfo", i)
        if oki and kind ~= "header" then
          local okl, link = ns.call("GetTradeSkillRecipeLink", i)
          local id = okl and link2id(link)
          if id then set[id] = true; if type(rn) == "string" and rn ~= "" then nm[id] = ns.str(rn, 64) end end
        end
      end
    end
  else
    ok, name, r, m = ns.call("GetCraftDisplaySkillLine")
    if ok and type(name) == "string" and name ~= "" then
      prof, rank, max = ns.str(name, 24), tonumber(r) or 0, tonumber(m) or 0
      local okn, n = ns.call("GetNumCrafts")
      if okn and type(n) == "number" then
        for i = 1, math.min(n, 1000) do
          local oki, rn, _, kind = ns.call("GetCraftInfo", i)
          if oki and kind ~= "header" then
            local okl, link = ns.call("GetCraftItemLink", i)
            local id = okl and link2id(link)
            if id then set[id] = true; if type(rn) == "string" and rn ~= "" then nm[id] = ns.str(rn, 64) end end
          end
        end
      end
    end
  end
  if not prof or next(set) == nil then return nil end
  return { prof = prof, rank = ns.int_in(rank, 0, 1000) or 0, max = ns.int_in(max, 0, 1000) or 0, set = set }
end

-- Offenes Berufsfenster lesen. Rueckgabe: Beruf-Name oder nil
function P.Scan()
  local me = ns.MyName()
  if not me then return nil end
  state.scans = state.scans + 1
  local r = readModern()
  if not r then r = readLegacy() end
  if not r then return nil end
  local changed = P.Commit(me, r.prof, r.rank, r.max, r.set)
  state.lastProf = r.prof
  if changed then P.QueueOwn(r.prof) end
  return r.prof, changed
end

-- ---------------------------------------------------------------- Senden
local function senderFn()
  local f = ns.api("C_ChatInfo.SendAddonMessage")
  if type(f) == "function" then return f end
  f = ns.api("SendAddonMessage")
  if type(f) == "function" then return f end
  return nil
end

function P.Register()
  if state.registered then return true end
  local reg = ns.api("C_ChatInfo.RegisterAddonMessagePrefix") or ns.api("RegisterAddonMessagePrefix")
  if type(reg) == "function" then state.registered = pcall(reg, P.PREFIX) and true or false end
  return state.registered
end

local function canSend() return ns.Active() and P.SyncOn() and P.ShareOn() end

-- Nachrichten fuer einen eigenen Beruf in die Warteschlange (ersetzt noch nicht gesendete des gleichen Berufs)
function P.QueueOwn(prof)
  if not canSend() then return false end
  local me = ns.MyName()
  local all = store()
  local e = me and all and all[me] and all[me][prof]
  if not e then return false end
  for i = #state.queue, 1, -1 do if state.queue[i].prof == prof then table.remove(state.queue, i) end end
  local parts, cur = {}, {}
  local len = 0
  for id in string.gmatch(e.ids, "%d+") do
    if len + #id + 1 > P.CHUNK and #cur > 0 then parts[#parts + 1] = table.concat(cur, ","); cur, len = {}, 0 end
    cur[#cur + 1] = id; len = len + #id + 1
  end
  if #cur > 0 then parts[#parts + 1] = table.concat(cur, ",") end
  local safe = string.gsub(prof, "[|,]", "")
  for i, ids in ipairs(parts) do
    state.queue[#state.queue + 1] = { prof = prof, msg = string.format("P1|%s|%d|%d|%d|%d|%d|%s", safe, e.rank or 0, e.max or 0, e.n or 0, i, #parts, ids) }
  end
  return #parts
end

function P.QueueAllOwn()
  local me, all = ns.MyName(), store()
  if not (me and all and all[me]) then return end
  for prof in pairs(all[me]) do P.QueueOwn(prof) end
end

local function send(msg)
  local fn = senderFn()
  if not fn then return false end
  P.Register()
  local ok = pcall(fn, P.PREFIX, msg, "GUILD")
  if ok then state.sent = state.sent + 1 end
  return ok
end

function P.Request()
  local now = ns.now()
  if now - state.lastReq < P.REQ_MIN or not (ns.Active() and P.SyncOn()) then return false end
  state.lastReq = now
  return send("PREQ")
end

-- ---------------------------------------------------------------- Empfangen
local function plainName(sender)
  if type(sender) ~= "string" then return nil end
  return ns.str(string.match(sender, "^([^%-]+)") or sender, 48)
end

-- CHAT_MSG_ADDON: prefix, text, channel, sender
function P.OnAddon(prefix, msg, channel, sender)
  if prefix ~= P.PREFIX or type(msg) ~= "string" or not P.SyncOn() or channel ~= "GUILD" then return end
  local name = plainName(sender)
  if not name or name == ns.MyName() then return end
  if msg == "PREQ" then
    local now = ns.now()
    if now - state.lastReply >= P.REPLY_MIN and canSend() then state.lastReply = now; P.QueueAllOwn() end
    return
  end
  local prof, rank, max, n, i, tot, ids = string.match(msg, "^P1|([^|]+)|(%d+)|(%d+)|(%d+)|(%d+)|(%d+)|([%d,]*)$")
  if not prof then return end
  prof = ns.str(prof, 24)
  rank, max = ns.int_in(tonumber(rank), 0, 1000), ns.int_in(tonumber(max), 0, 1000)
  n, i, tot = ns.int_in(tonumber(n), 0, P.MAX_IDS), ns.int_in(tonumber(i), 1, 20), ns.int_in(tonumber(tot), 1, 20)
  if not (prof and rank and max and n and i and tot and i <= tot) then return end
  local key = name .. "|" .. prof
  local b = state.buf[key]
  if i == 1 or not b or b.tot ~= tot then
    if ns.count(state.buf) > 200 then state.buf = {} end
    b = { tot = tot, parts = {}, got = 0 }
    state.buf[key] = b
  end
  if not b.parts[i] then b.parts[i] = ids; b.got = b.got + 1 end
  if b.got < b.tot then return end
  state.buf[key] = nil
  local set = {}
  for p = 1, b.tot do
    for id in string.gmatch(b.parts[p] or "", "%d+") do
      local v = ns.int_in(tonumber(id), 1, 2147483647)
      if v and ns.count(set) < P.MAX_IDS then set[v] = true end
    end
  end
  state.received = state.received + 1
  P.Commit(name, prof, rank, max, set)
end

-- ---------------------------------------------------------------- Suche
local function onlineSet()
  local out = {}
  local roster = ns.state and ns.state.roster and ns.state.roster.entries or {}
  for _, r in ipairs(roster) do if r.name and r.observed_online then out[r.name] = true end end
  return out
end

-- Alle Eintraege: { who, prof, rank, max, ids, me, online }
function P.All()
  local out, all, me, on = {}, store() or {}, ns.MyName(), onlineSet()
  for who, profs in pairs(all) do
    for prof, e in pairs(profs) do
      out[#out + 1] = { who = who, prof = prof, rank = e.rank or 0, max = e.max or 0, ids = e.ids or "", n = e.n or 0, at = e.at, me = (who == me), online = (who == me) or on[who] or nil }
    end
  end
  return out
end

local function byWho(a, b)
  if (a.online and 1 or 0) ~= (b.online and 1 or 0) then return a.online end
  if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) > (b.rank or 0) end
  return a.who < b.who
end

-- Berufsname -> Mitglieder dieses Berufs; sonst Rezept-Suche. Rueckgabe: { kind = "prof"|"recipe", rows = ... }
function P.Search(query, limit)
  limit = limit or 12
  local q = P.Fold(query)
  q = string.gsub(q, "^%s+", ""); q = string.gsub(q, "%s+$", "")
  if #q < 2 then return { kind = "none", rows = {} } end
  local entries = P.All()
  -- 1) ganzer Berufsname?
  local profRows = {}
  for _, e in ipairs(entries) do if P.Fold(e.prof) == q then profRows[#profRows + 1] = e end end
  if #profRows > 0 then
    table.sort(profRows, byWho)
    return { kind = "prof", prof = profRows[1].prof, rows = profRows }
  end
  -- 2) Rezeptname enthaelt den Suchtext
  local byId, order = {}, {}
  for _, e in ipairs(entries) do
    for sid in string.gmatch(e.ids, "%d+") do
      local id = tonumber(sid)
      local rec = byId[id]
      if rec == nil then
        local nm = P.RecipeName(id)
        rec = (nm and string.find(P.Fold(nm), q, 1, true)) and { id = id, name = nm, who = {} } or false
        byId[id] = rec
        if rec then order[#order + 1] = rec end
      end
      if rec then rec.who[#rec.who + 1] = e end
    end
  end
  table.sort(order, function(a, b) return P.Fold(a.name) < P.Fold(b.name) end)
  for _, rec in ipairs(order) do table.sort(rec.who, byWho) end
  local total = #order
  while #order > limit do table.remove(order) end
  return { kind = "recipe", rows = order, total = total }
end

-- Chat-Ausgabe fuer "/ghs NAME"
function P.Say(query)
  if not ns.Active() then return ns.say("Keine Gilde – das Addon ruht.") end
  local res = P.Search(query)
  if res.kind == "none" then return ns.say("Benutzung: /ghs NAME – Rezept oder Beruf, z. B. /ghs kreuzfahrer oder /ghs alchemie") end
  if #res.rows == 0 then
    local n = ns.count(store() or {})
    return ns.say("Kein Treffer für „" .. tostring(query) .. "“. " .. (n <= 1 and "Noch keine Berufe anderer Mitglieder gehört – öffne einmal deine Berufsfenster, Gildenmitglieder mit GuildHorizon senden ihre." or ("Durchsucht: " .. n .. " Charaktere.")))
  end
  local function nameList(list, max)
    local parts = {}
    for i, e in ipairs(list) do
      if i > max then parts[#parts + 1] = "+" .. (#list - max) .. " weitere"; break end
      parts[#parts + 1] = e.who .. (e.online and "" or "*") .. (e.rank and e.rank > 0 and (" (" .. e.rank .. ")") or "")
    end
    return table.concat(parts, ", ")
  end
  if res.kind == "prof" then
    ns.say(res.prof .. ": " .. #res.rows .. " Mitglieder – " .. nameList(res.rows, 12))
  else
    for _, rec in ipairs(res.rows) do
      ns.say(rec.name .. ": " .. nameList(rec.who, 8))
    end
    if res.total > #res.rows then ns.say("… " .. (res.total - #res.rows) .. " weitere Rezepte, Suche verfeinern oder den Reiter „Berufe“ nutzen.") end
  end
  ns.say("(* = nicht online; Zahl = Berufsstufe; Stand der zuletzt gehörten Daten)")
end

-- ---------------------------------------------------------------- Ablauf
function P.OnEvent(event)
  state.events = state.events or {}
  state.events[event] = (state.events[event] or 0) + 1
  if event == "TRADE_SKILL_CLOSE" then return end
  state.scanAt = ns.now() + P.SCAN_DELAY
end

-- Fallback ohne Ereignisse: ist ein Berufsfenster offen, alle 4 s lesen (Aenderungen werden nur bei Bedarf gesendet)
local function windowOpen()
  for _, n in ipairs({ "ProfessionsFrame", "TradeSkillFrame", "CraftFrame" }) do
    local f = ns.api(n)
    if type(f) == "table" and type(f.IsShown) == "function" then
      local ok, v = pcall(f.IsShown, f)
      if ok and v then return n end
    end
  end
  local ok, v = ns.call("C_TradeSkillUI.IsTradeSkillReady")
  if ok and v then return "Ready" end
  return nil
end

function P.Tick(now)
  if now - (state.pollAt or 0) >= 4 then
    state.pollAt = now
    local w = windowOpen()
    state.window = w
    if w and not state.scanAt then state.scanAt = now; state.polled = (state.polled or 0) + 1 end
  end
  if state.scanAt and now >= state.scanAt then
    state.scanAt = nil
    pcall(P.Scan)
  end
  if not ns.Active() then return end
  if state.helloAt and now >= state.helloAt then
    state.helloAt = nil
    P.QueueAllOwn()
    P.Request()
  end
  if #state.queue > 0 and now >= state.nextSend and canSend() then
    state.nextSend = now + P.SEND_GAP
    local item = table.remove(state.queue, 1)
    send(item.msg)
  end
end

function P.OnActivate()
  state.helloAt = ns.now() + P.HELLO_DELAY
  P.Register()
end

-- /gh berufdebug: was hat das Addon gesehen?
function P.Debug()
  local out = {}
  local ev = {}
  for k, v in pairs(state.events or {}) do ev[#ev + 1] = k .. "=" .. v end
  table.sort(ev)
  out[#out + 1] = "Ereignisse: " .. (#ev > 0 and table.concat(ev, ", ") or "keine – Berufsfenster einmal öffnen")
  out[#out + 1] = "Lesevorgänge: " .. state.scans .. ", letzter Befund: " .. tostring(state.trace or "-") .. ", letzter Beruf: " .. tostring(state.lastProf or "-")
  out[#out + 1] = "C_TradeSkillUI: " .. tostring(type(ns.api("C_TradeSkillUI.GetAllRecipeIDs")) == "function") .. ", GetNumTradeSkills: " .. tostring(type(ns.api("GetNumTradeSkills")) == "function")
  local reg = {}
  for _, e in ipairs(P.EVENT_LIST) do reg[#reg + 1] = e .. "=" .. tostring(ns.state and ns.state.events and ns.state.events[e]) end
  out[#out + 1] = "Registrierung: " .. table.concat(reg, " ")
  out[#out + 1] = "Fenster offen: " .. tostring(state.window or "nein") .. ", Abfragen: " .. tostring(state.polled or 0)
  out[#out + 1] = "gesendet " .. state.sent .. ", empfangen " .. state.received .. ", Charaktere gespeichert: " .. ns.count(store() or {})
  return out
end
