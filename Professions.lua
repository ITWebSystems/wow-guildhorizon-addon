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
  local cds = {}
  for _, id in ipairs(ids) do
    local oki, ri = ns.call("C_TradeSkillUI.GetRecipeInfo", id)
    if oki and type(ri) == "table" and ri.learned then
      local rid = ns.int_in(tonumber(id), 1, 2147483647)
      if rid then
        set[rid] = true
        if not firstId then firstId, firstInfo = rid, ri end
        P.Learn(rid, ri)
        local okc2, rem = ns.call("C_TradeSkillUI.GetRecipeCooldown", rid)
        if okc2 and type(rem) == "number" and rem > 0 and rem < 40 * 86400 then cds[rid] = math.floor(ns.now() + rem) end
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
  return { prof = prof, rank = ns.int_in(tonumber(info.skillLevel), 0, 1000) or 0, max = ns.int_in(tonumber(info.maxSkillLevel), 0, 1000) or 0, set = set, cds = cds }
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

-- Eigener Name: Der Client meldet kurz nach dem Login nur den Vornamen ("Kritisch" statt "Kritisch Karli"); der volle Name kommt erst
-- mit dem Roster. Bis dahin (max. ~2 min) nicht speichern, sonst entsteht ein zweiter Eintrag.
function P.Me()
  local n = ns.MyName()
  if n and ns.Active() and not (ns.state and ns.state.fullName) then
    state.nameWait = (state.nameWait or 0) + 1
    if state.nameWait < 40 then return nil end
  end
  return n
end

-- Eintraege unter einem Namensanfang ("Kritisch") in den vollen Namen ("Kritisch Karli") uebernehmen
function P.Heal(me)
  local all = store()
  if not (all and me) then return end
  for k, profs in pairs(all) do
    if k ~= me and #k < #me and string.sub(me, 1, #k + 1) == k .. " " then
      all[me] = all[me] or {}
      for prof, e in pairs(profs) do if not all[me][prof] then all[me][prof] = e end end
      all[k] = nil
    end
  end
end

-- Haupt- oder Nebenberuf (Nebenberufe: Angeln, Kochkunst, Erste Hilfe; deutsch/englisch)
local SECONDARY = { angeln = true, fishing = true, kochkunst = true, cooking = true, ["erste hilfe"] = true, ["first aid"] = true }
local GATHER = { kuerschnerei = true, skinning = true, bergbau = true, mining = true, kraeuterkunde = true, herbalism = true }
function P.IsSecondary(prof) return SECONDARY[P.Fold(prof)] == true end
function P.IsGathering(prof) return GATHER[P.Fold(prof)] == true end
-- klassenspezifisch (kein echter Beruf): Gifte des Schurken
local CLASSY = { gifte = true, poisons = true, gift = true, poison = true }
function P.IsClassSpecific(prof) return CLASSY[P.Fold(prof)] == true end
-- "main" | "gather" | "secondary" | "class"
function P.Kind(prof)
  if P.IsClassSpecific(prof) then return "class" end
  return P.IsSecondary(prof) and "secondary" or (P.IsGathering(prof) and "gather" or "main")
end

-- Offenes Berufsfenster lesen. Rueckgabe: Beruf-Name oder nil
function P.Scan()
  local me = P.Me()
  if not me then state.scanAt = ns.now() + 3; return nil end
  state.scans = state.scans + 1
  state.fetched = 0
  local r = readModern()
  if not r then r = readLegacy() end
  if not r then return nil end
  local changed = P.Commit(me, r.prof, r.rank, r.max, r.set)
  P.Heal(me)
  state.lastProf = r.prof
  if changed then P.QueueOwn(r.prof) end
  if r.cds and P.CommitCooldowns(me, r.set, r.cds) then P.QueueCooldowns() end
  return r.prof, changed
end

-- ---------------------------------------------------------------- Abklingzeiten (CD)
-- db.cooldowns[Charakter][Rezept-ID] = Ende (Unixzeit). Quelle: C_TradeSkillUI.GetRecipeCooldown (UNVERIFIED), eigene Berufsfenster;
-- Austausch ueber "C1|id:ende,id:ende" (nur laufende, hoechstens 14).
local function cdstore()
  local d = db()
  if type(d) ~= "table" then return nil end
  if type(d.cooldowns) ~= "table" then d.cooldowns = {} end
  return d.cooldowns
end

-- set = gelesene Rezepte dieses Berufs, cds = davon laufende; true bei Aenderung
function P.CommitCooldowns(who, set, cds)
  local all = cdstore()
  if not (all and who) then return false end
  local mine = all[who]
  local changed = false
  if not mine then
    if next(cds) == nil then return false end
    if ns.count(all) >= P.MAX_MEMBERS then return false end
    mine = {}; all[who] = mine
  end
  for rid in pairs(set) do
    local old, new = mine[rid], cds[rid]
    if new then
      if not old or math.abs(old - new) > 90 then mine[rid] = new; changed = true end   -- Messrauschen < 90 s ignorieren
    elseif old then mine[rid] = nil; changed = true end
  end
  if next(mine) == nil then all[who] = nil end
  return changed
end

function P.CooldownLeft(who, rid)
  local all = cdstore()
  local e = all and all[who] and all[who][rid]
  if not e then return nil end
  local left = e - ns.now()
  if left <= 0 then return nil end
  return left
end

function P.FormatLeft(sec)
  sec = math.floor(sec or 0)
  if sec >= 86400 then return math.floor(sec / 86400) .. " T " .. math.floor((sec % 86400) / 3600) .. " Std" end
  if sec >= 3600 then return math.floor(sec / 3600) .. " Std " .. math.floor((sec % 3600) / 60) .. " Min" end
  return math.max(1, math.floor(sec / 60)) .. " Min"
end

function P.QueueCooldowns()
  if not (ns.Active() and P.SyncOn() and P.ShareOn()) then return false end
  local me, all = P.Me(), cdstore()
  local mine = me and all and all[me]
  if not mine then return false end
  for i = #state.queue, 1, -1 do if state.queue[i].prof == "~cd" then table.remove(state.queue, i) end end
  local parts, now = {}, ns.now()
  for rid, ends in pairs(mine) do if ends > now and #parts < 14 then parts[#parts + 1] = rid .. ":" .. ends end end
  state.queue[#state.queue + 1] = { prof = "~cd", msg = "C1|" .. table.concat(parts, ",") }
  return true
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
  local me = P.Me()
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
  local me, all = P.Me(), store()
  if not (me and all and all[me]) then return end
  for prof in pairs(all[me]) do P.QueueOwn(prof) end
  P.QueueCooldowns()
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
  local cdl = string.match(msg, "^C1|([%d:,]*)$")
  if cdl then
    local all = cdstore()
    if not all then return end
    local now, mine = ns.now(), {}
    for rid, ends in string.gmatch(cdl, "(%d+):(%d+)") do
      rid, ends = ns.int_in(tonumber(rid), 1, 2147483647), tonumber(ends)
      if rid and ends and ends > now and ends < now + 40 * 86400 and ns.count(mine) < 14 then mine[rid] = ends end
    end
    if next(mine) then
      if not all[name] and ns.count(all) >= P.MAX_MEMBERS then return end
      all[name] = mine
    else all[name] = nil end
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


-- ---------------------------------------------------------------- Rezept-Details (Symbol, Materialien) – UNVERIFIED im Forever-Client
-- db.recipe_info[rezeptId] = { icon = Textur, r = "itemId:anzahl,..." } ("" = abgefragt, nichts geliefert); nur lokal, wird nicht gesendet.
local function recinfo()
  local d = db()
  if type(d) ~= "table" then return {} end
  if type(d.recipe_info) ~= "table" then d.recipe_info = {} end
  return d.recipe_info
end

local function fetchReagents(rid)
  local parts = {}
  local ok, sch = ns.call("C_TradeSkillUI.GetRecipeSchematic", rid, false)
  if ok and type(sch) == "table" and type(sch.reagentSlotSchematics) == "table" then
    for _, slot in ipairs(sch.reagentSlotSchematics) do
      local r1 = type(slot) == "table" and type(slot.reagents) == "table" and slot.reagents[1]
      local id = type(r1) == "table" and ns.int_in(tonumber(r1.itemID), 1, 2147483647)
      local q = type(slot) == "table" and ns.int_in(tonumber(slot.quantityRequired), 1, 9999)
      if id and q and #parts < 12 then parts[#parts + 1] = id .. ":" .. q end
    end
  end
  if #parts == 0 then
    local okn, n = ns.call("C_TradeSkillUI.GetRecipeNumReagents", rid)
    if okn and type(n) == "number" then
      for i = 1, math.min(n, 12) do
        local okl, link = ns.call("C_TradeSkillUI.GetRecipeReagentItemLink", rid, i)
        local id = okl and type(link) == "string" and ns.int_in(tonumber(string.match(link, "item:(%d+)")), 1, 2147483647)
        local okr, _, _, cnt = ns.call("C_TradeSkillUI.GetRecipeReagentInfo", rid, i)
        cnt = ns.int_in(tonumber(okr and cnt), 1, 9999)
        if id and cnt then parts[#parts + 1] = id .. ":" .. cnt end
      end
    end
  end
  return table.concat(parts, ",")
end

-- Beim Lesen eines eigenen Rezepts: Symbol merken, Materialien (hoechstens 40 je Lesevorgang) abfragen
function P.Learn(rid, ri)
  local all = recinfo()
  local e = all[rid]
  if not e then
    if ns.count(all) >= 3000 then return end
    e = {}; all[rid] = e
  end
  if e.icon == nil and ri and (type(ri.icon) == "number" or type(ri.icon) == "string") then e.icon = ri.icon end
  if e.cat == nil and ri then
    if ri.categoryID then e.cat = P.CategoryName(ri.categoryID) or nil end
    if not state.catDiag then
      local okc, ci = ns.call("C_TradeSkillUI.GetCategoryInfo", ri.categoryID or 0)
      state.catDiag = "Rezept{" .. keys(ri) .. "} Kategorie{" .. keys(okc and ci or nil) .. "}"
    end
  end
  if e.r == nil and (state.fetched or 0) < 40 then
    state.fetched = (state.fetched or 0) + 1
    e.r = fetchReagents(rid)
  end
end

-- Kategorie eines Rezepts wie im Berufsfenster ("Teile", "Lager aufschlagen" ...); UNVERIFIED: C_TradeSkillUI.GetCategoryInfo
function P.CategoryName(cid)
  if type(cid) ~= "number" or cid <= 0 then return nil end
  state.catNames = state.catNames or {}
  local c = state.catNames[cid]
  if c ~= nil then return c or nil end
  local ok, ci = ns.call("C_TradeSkillUI.GetCategoryInfo", cid)
  local n = ok and type(ci) == "table" and type(ci.name) == "string" and ci.name ~= "" and ns.str(ci.name, 32) or false
  state.catNames[cid] = n
  return n or nil
end

function P.CategoryOf(id)
  local all = recinfo()
  local e = all[id]
  if e and e.cat then return e.cat end
  state.catTried = state.catTried or {}
  if state.catTried[id] then return nil end
  state.catTried[id] = true
  local ok, ri = ns.call("C_TradeSkillUI.GetRecipeInfo", id)
  local n = ok and type(ri) == "table" and P.CategoryName(ri.categoryID)
  if n then
    if not e then
      if ns.count(all) >= 3000 then return n end
      e = {}; all[id] = e
    end
    e.cat = n
    return n
  end
  return nil
end

function P.RecipeIcon(id)
  local e = recinfo()[id]
  if e and e.icon then return e.icon end
  local ok, v = ns.call("C_Spell.GetSpellTexture", id)
  if ok and v then return v end
  ok, v = ns.call("GetSpellTexture", id)
  if ok and v then return v end
  return nil
end

-- Materialien eines Rezepts: { { id, n, name, icon } }; fragt den Client notfalls selbst (klappt evtl. auch fuer fremde Rezepte)
function P.Reagents(id)
  local all = recinfo()
  local e = all[id]
  if not e then e = {}; all[id] = e end
  if (e.r == nil or e.r == "") and not (state.tried and state.tried[id]) then
    state.tried = state.tried or {}
    state.tried[id] = true
    local r = fetchReagents(id)
    if r ~= "" or e.r == nil then e.r = r end
  end
  local out = {}
  for sid, sn in string.gmatch(e.r or "", "(%d+):(%d+)") do
    local iid = tonumber(sid)
    out[#out + 1] = { id = iid, n = tonumber(sn), name = P.ItemName(iid), icon = P.ItemIcon(iid) }
  end
  return out
end

function P.ItemName(id)
  local d = db()
  local cache = type(d) == "table" and (type(d.item_names) == "table" and d.item_names or (function() d.item_names = {}; return d.item_names end)()) or {}
  local ok, v = ns.call("C_Item.GetItemNameByID", id)
  if not (ok and type(v) == "string" and v ~= "") then ok, v = ns.call("GetItemInfo", id) end
  if ok and type(v) == "string" and v ~= "" then
    if cache[id] ~= v and ns.count(cache) < 2000 then cache[id] = ns.str(v, 64) end
    return v
  end
  return cache[id]
end

function P.ItemIcon(id)
  local ok, v = ns.call("C_Item.GetItemIconByID", id)
  if ok and v then return v end
  ok, v = ns.call("GetItemIcon", id)
  if ok and v then return v end
  return nil
end

-- Wo liegt der Gegenstand? Aus den gespeicherten Banken/Taschen aller Charaktere und der Gildenbank: { { who, n, guild } }
function P.Holdings(index, itemId)
  return index and index[itemId] or {}
end

function P.HoldingIndex()
  local idx = {}
  local B = ns.Bank
  local bank = B and B.DB and B.DB()
  if not bank then return idx end
  local function add(id, who, n, guild)
    local list = idx[id]
    if not list then list = {}; idx[id] = list end
    for _, h in ipairs(list) do if h.who == who then h.n = h.n + n; return end end
    list[#list + 1] = { who = who, n = n, guild = guild }
  end
  local function scan(containers, who, guild)
    for _, c in ipairs(containers or {}) do
      for _, it in ipairs(c.items or {}) do
        local id = type(it.l) == "string" and tonumber(string.match(it.l, "item:(%d+)"))
        if id then add(id, who, tonumber(it.n) or 1, guild) end
      end
    end
  end
  for key, c in pairs(bank.chars or {}) do
    if type(c) == "table" then scan(c.containers, c.name or key, false) end
  end
  local gk = B.GuildKey and B.GuildKey()
  local g = gk and bank.guilds and bank.guilds[gk]
  if g and g.tabs then for _, tb in pairs(g.tabs) do scan({ { items = tb.items } }, "Gildenbank", true) end end
  for _, list in pairs(idx) do table.sort(list, function(a, b) return a.n > b.n end) end
  return idx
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
  local full = ns.state and ns.state.fullName and ns.state.fullName.name
  if full then me = full end
  P.Heal(me)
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

-- Alle Rezepte eines Berufs, je Rezept einmal mit allen, die es koennen: { prof, members, rows = { { id, name, who } } }
function P.Browse(prof)
  local members, byId, order = {}, {}, {}
  for _, e in ipairs(P.All()) do
    if e.prof == prof then
      members[#members + 1] = e
      for sid in string.gmatch(e.ids, "%d+") do
        local id = tonumber(sid)
        local rec = byId[id]
        if rec == nil then
          local nm = P.RecipeName(id)
          rec = nm and { id = id, name = nm, who = {} } or false
          byId[id] = rec
          if rec then order[#order + 1] = rec end
        end
        if rec then rec.who[#rec.who + 1] = e end
      end
    end
  end
  table.sort(members, byWho)
  table.sort(order, function(a, b) return P.Fold(a.name) < P.Fold(b.name) end)
  for _, rec in ipairs(order) do table.sort(rec.who, byWho) end
  for _, rec in ipairs(order) do rec.cat = P.CategoryOf(rec.id) end
  return { prof = prof, members = members, rows = order }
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
  local nc, nr = 0, 0
  for _, e in pairs(recinfo()) do nr = nr + 1; if e.cat then nc = nc + 1 end end
  out[#out + 1] = "Rezept-Infos: " .. nr .. ", davon mit Kategorie: " .. nc .. "; " .. tostring(state.catDiag or "noch keine Kategorie-Abfrage")
  local ncd = 0
  for _, m in pairs(cdstore() or {}) do for _ in pairs(m) do ncd = ncd + 1 end end
  out[#out + 1] = "Abklingzeiten gespeichert: " .. ncd .. ", GetRecipeCooldown: " .. tostring(type(ns.api("C_TradeSkillUI.GetRecipeCooldown")) == "function")
  out[#out + 1] = "gesendet " .. state.sent .. ", empfangen " .. state.received .. ", Charaktere gespeichert: " .. ns.count(store() or {})
  return out
end
