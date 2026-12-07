-- Oeffentliche Schnittstelle fuer Zusatz-Addons (z. B. GuildHorizon_RaidCoverage): globale Tabelle GuildHorizonAPI.
-- Zusatz-Addons haengen per "## Dependencies: GuildHorizon" am Gildenaddon (Pflicht) und lesen nur ueber diese Funktionen:
-- Mitglieder/Klassen (ohne Notizen, ohne GUID), das Oberflaechen-Werkzeug (Farben, Flaechen, Knoepfe) und ein Modul-Register.
-- Aenderungen, die Zusatz-Addons brechen koennten, erhoehen API.version (aktuell 1).
local _, ns = ...

local API = { version = 1, modules = {} }
ns.API = API
local g = ns.env or _G
g.GuildHorizonAPI = API

function API.GetAddonVersion() return ns.VERSION end

-- Addon ruht ohne Gilde (dann gibt es keine Mitgliederdaten)
function API.IsActive() return ns.Active and ns.Active() and true or false end

function API.GetGuildName()
  local snap = type(GuildHorizonDB) == "table" and GuildHorizonDB.snapshot
  local n = snap and snap.source and snap.source.guild_name
  return type(n) == "string" and n or nil
end

function API.GetMyName() return ns.MyName() end

-- Gildenroster als Kopien: { name, class (Token, z. B. "DRUID"), level, rank, zone, observed_online, addon (nutzt GuildHorizon), me }
-- Offiziersnotizen, oeffentliche Notizen und GUIDs werden NICHT weitergegeben.
function API.GetRoster()
  local out = {}
  if not API.IsActive() then return out end
  local entries = ns.state and ns.state.roster and ns.state.roster.entries or {}
  local me = ns.MyName()
  local M = ns.Members
  local persisted = type(GuildHorizonDB) == "table" and type(GuildHorizonDB.members) == "table" and GuildHorizonDB.members or {}
  for _, r in ipairs(entries) do
    if r.name then
      out[#out + 1] = { name = r.name, class = r.class_token, level = r.level, rank = r.rank_name, zone = r.zone,
                        observed_online = r.observed_online, me = (r.name == me),
                        addon = (r.name == me) or (M and M.seen and M.seen[r.name] ~= nil) or persisted[r.name] ~= nil }
    end
  end
  return out
end

-- Roster beim Server anfordern (gedrosselt)
function API.RequestRoster() return ns.RequestRoster(false) end

-- Gegenstandsdaten des Clients { name, link, quality, icon } oder nil (Client kennt den Gegenstand noch nicht). Argument: Nummer oder Link.
function API.GetItemInfo(x)
  if not (ns.Rolls and ns.Rolls.ItemInfo) then return nil end
  local ok, info = pcall(ns.Rolls.ItemInfo, x)
  return ok and info or nil
end

-- Echter Blizzard-Tooltip des Gegenstands (GameTooltip:SetHyperlink "item:<id>"), danach optionale Zusatzzeilen { text, [r, g, b] }.
-- Gibt true zurueck, wenn der Tooltip gezeigt wurde; sonst false (der Aufrufer zeigt dann einen eigenen). UNVERIFIED im Forever-Client.
function API.ItemTooltip(owner, itemId, extra)
  local tip = ns.api("GameTooltip")
  local id = tonumber(itemId)
  if not (type(tip) == "table" and id) then return false end
  local shown = false
  pcall(function()
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    if type(tip.SetHyperlink) == "function" then shown = pcall(tip.SetHyperlink, tip, "item:" .. id) end
    if shown and type(tip.NumLines) == "function" then
      local okn, n = pcall(tip.NumLines, tip)
      if okn and n == 0 then shown = false end
    end
    if shown then
      for _, l in ipairs(extra or {}) do
        if type(l) == "table" then tip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1) else tip:AddLine(tostring(l)) end
      end
      tip:Show()
    end
  end)
  return shown
end

-- Shift-Klick auf einen Gegenstand: Link in die Chatzeile einfuegen (ChatEdit_InsertLink u. a.); true, wenn eingefuegt.
function API.InsertChatLink(link)
  if type(link) ~= "string" then return false end
  for _, path in ipairs({ "ChatEdit_InsertLink", "ChatFrameUtil.InsertLink", "ChatFrame_InsertLink" }) do
    local ok, res = ns.call(path, link)
    if ok and res ~= false then return true end
  end
  return false
end

-- Oberflaechen-Werkzeug (UI.create/surface/text/Button/card/COLORS/reg/CLASS_COLORS ...), nil falls noch nicht geladen
function API.GetUI() return ns.UI end

function API.Say(msg) ns.say(msg) end

-- Modul-Register: Zusatz-Addons melden sich nach dem Laden an. def = { name, version, open = function() end, toggle = function() end }
function API.RegisterModule(id, def)
  if type(id) ~= "string" or type(def) ~= "table" then return false end
  API.modules[id] = def
  return true
end

function API.GetModule(id) return API.modules[id] end

function API.OpenModule(id)
  local m = API.modules[id]
  if not (m and type(m.open) == "function") then return false end
  local ok, err = pcall(m.open)
  if not ok then ns.Fail("Modul " .. id, err) end
  return ok
end
