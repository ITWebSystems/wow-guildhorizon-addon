-- Reiter "Mitglieder": wer aus der Gilde nutzt GuildHorizon, mit Stufe, Version, Ort/Koordinaten (nur wenn geteilt) und "zuletzt gehoert".
-- Daten: ns.Members (Addon-Nachrichten, UNVERIFIED im Forever-Client). Der Reiter ruht ohne Gilde (Hinweiskarte).
local _, ns = ...
local UI = ns.UI
if not UI then return end

local ROWS, RH = 10, 38
local SORTS = { { "online", "Online zuerst" }, { "level", "Nach Stufe" }, { "name", "Nach Name" }, { "recent", "Zuletzt gehört" } }
local st = { filter = "addon", page = 1, sort = "online" }
UI.members = st

function UI.MembersSub()
  if not (ns.Members and ns.Active()) then return "" end
  local _, c = ns.Members.Rows("addon")
  if c.total then return c.addon .. " von " .. c.total .. " mit Addon" end
  return c.addon .. " Nutzer"
end

function UI.BuildMembers(p, w)
  local C = UI.COLORS
  local text, card, rect, wrap = UI.text, UI.card, UI.rect, UI.wrap
  local M = {}
  w.members = M
  M.btns = {}
  for i, e in ipairs({ { "addon", "Mit Addon" }, { "all", "Alle Mitglieder" } }) do
    local b = UI.Button(p, e[2], 150, 28, false, function() st.filter, st.page = e[1], 1; UI.RefreshMembers() end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 158, 0)
    M.btns[e[1]] = b
  end
  M.sortBtn = UI.Button(p, "", 220, 28, false, function()
    for i, e in ipairs(SORTS) do
      if e[1] == st.sort then st.sort = SORTS[i % #SORTS + 1][1]; break end
    end
    st.page = 1; UI.RefreshMembers()
  end)
  M.sortBtn:SetPoint("TOPLEFT", p, "TOPLEFT", 330, 0)
  M.ask = UI.Button(p, "Liste aktualisieren", 170, 28, false, function() UI.MembersAsk(true) end)
  M.ask:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)

  local lc = card(p, 0, -40, UI.BODY_W, 516)
  M.count = text(lc, 14, "bone", "LEFT", "medium"); M.count:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -14); M.count:SetWidth(UI.BODY_W - 36)
  local cols = { { "Name", 18, 210, "LEFT" }, { "Stufe", 232, 44, "RIGHT" }, { "Addon", 292, 80, "LEFT" },
                 { "Ort und Koordinaten", 384, 250, "LEFT" }, { "Zuletzt", 640, 104, "RIGHT" } }
  for _, c in ipairs(cols) do
    local h = text(lc, 12, "muted", "LEFT", "display"); h:SetPoint("TOPLEFT", lc, "TOPLEFT", c[2], -44); h:SetWidth(c[3]); h:SetJustifyH(c[4]); h:SetText(c[1])
  end
  M.rows = {}
  for i = 1, ROWS do
    local y = -66 - (i - 1) * RH
    local r = {}
    r.bg = rect(lc, "BACKGROUND", C.panel2, 0.9); r.bg:SetPoint("TOPLEFT", lc, "TOPLEFT", 10, y + 4); r.bg:SetSize(UI.BODY_W - 20, RH - 4); r.bg:Hide()
    r.f = {}
    for k, c in ipairs(cols) do
      local fs = text(lc, 14, "text", c[4], k == 1 and "game" or "medium"); fs:SetPoint("TOPLEFT", lc, "TOPLEFT", c[2], y - 5); fs:SetWidth(c[3])
      r.f[k] = fs
    end
    M.rows[i] = r
  end
  M.empty = wrap(text(lc, 13, "muted", "CENTER"), UI.BODY_W - 80, 80); M.empty:SetPoint("TOPLEFT", lc, "TOPLEFT", 40, -200)
  M.prev = UI.Button(lc, "‹ Zurück", 110, 28, false, function() st.page = st.page - 1; UI.RefreshMembers() end)
  M.prev:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 44)
  M.next = UI.Button(lc, "Weiter ›", 110, 28, false, function() st.page = st.page + 1; UI.RefreshMembers() end)
  M.next:SetPoint("BOTTOMRIGHT", lc, "BOTTOMRIGHT", -18, 44)
  M.pageTxt = text(lc, 12, "muted", "CENTER"); M.pageTxt:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", (UI.BODY_W - 200) / 2, 50); M.pageTxt:SetWidth(200)
  M.note = wrap(text(lc, 12, "muted", "LEFT"), UI.BODY_W - 36, 36); M.note:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 8)
  UI.RefreshMembers()
end

function UI.MembersAsk(force)
  if not ns.Members then return end
  if force then ns.Members.diag.lastReq = -1000 end
  ns.Members.Request()
end

local STATUS = {   -- Hinweis unter der Liste
  ok = "Die Liste füllt sich, sobald andere GuildHorizon-Nutzer online sind oder du sie aktualisierst. Koordinaten erscheinen nur, wenn das Mitglied „Position mit Gilden-Addons teilen“ eingeschaltet hat; sie werden derzeit nur im Arbeitsspeicher gehalten.",
  off = "Gilden-Sync ist ausgeschaltet (Einstellungen): Es werden nur deine eigenen Daten gezeigt und nichts gesendet.",
  noapi = "Der Client bietet keine Addon-Nachrichten an (noch nicht geprüft): Es werden nur deine eigenen Daten gezeigt.",
}

function UI.RefreshMembers()
  local w = UI.w
  local M = w and w.members
  if not (M and ns.Members) then return end
  local mod = ns.Members
  local list, c = mod.Rows(st.filter, st.sort)
  for _, e in ipairs(SORTS) do if e[1] == st.sort then M.sortBtn.label:SetText("Sortierung: " .. e[2]) end end
  for k, b in pairs(M.btns) do b:SetActive(k == st.filter) end
  local pages = math.max(1, math.ceil(#list / ROWS))
  st.page = math.max(1, math.min(st.page, pages))
  local now = ns.now()
  for i = 1, ROWS do
    local e, r = list[(st.page - 1) * ROWS + i], M.rows[i]
    if e then
      r.f[1]:SetText(e.name .. (e.me and "  (du)" or ""))
      local cc = UI.CLASS_COLORS and e.class and UI.CLASS_COLORS[e.class]
      if cc then r.f[1]:SetTextColor(cc[1], cc[2], cc[3]) else r.f[1]:SetTextColor(UI.COLORS.text[1], UI.COLORS.text[2], UI.COLORS.text[3]) end
      r.f[2]:SetText(e.level and tostring(e.level) or "–")
      r.f[3]:SetText(e.addon and ("v" .. tostring(e.ver or "?")) or "–")
      local place
      if e.shared then
        local zone = mod.MapName(e.map) or e.zone or ("Karte " .. e.map)
        local xy = mod.FormatXY(e.x, e.y)
        place = zone .. (xy and ("  " .. xy) or "")
      elseif e.me then place = "Position nicht geteilt"
      elseif e.addon then place = "nicht geteilt"
      else place = e.zone or "" end
      if e.me and e.shareOff and e.shared then place = place .. "  (nur für dich)" end
      r.f[4]:SetText(place)
      local last = "–"
      if e.me then last = "jetzt"
      elseif e.online then last = "online"
      elseif e.addon and e.at and e.at > 0 then last = UI.ago(math.max(0, now - e.at)) end
      r.f[5]:SetText(last)
      local dim = ((not e.addon) or e.stale) and not e.online
      local col = e.me and UI.COLORS.accentHi or (dim and UI.COLORS.muted or UI.COLORS.text)
      for k = 2, 5 do r.f[k]:SetTextColor(col[1], col[2], col[3]) end
      if e.me then r.bg:Show() else r.bg:Hide() end
    else
      for k = 1, 5 do r.f[k]:SetText("") end
      r.bg:Hide()
    end
  end
  M.count:SetText(c.total and (c.addon .. " von " .. c.total .. " Mitgliedern nutzen GuildHorizon") or (c.addon .. " Nutzer" .. " gefunden"))
  M.empty:SetText(#list <= 1 and st.filter == "addon" and "Noch kein anderes Mitglied gehört. Sobald jemand GuildHorizon nutzt und online ist, erscheint er hier." or "")
  M.pageTxt:SetText("Seite " .. st.page .. " / " .. pages)
  if st.page > 1 then M.prev:Show() else M.prev:Hide() end
  if st.page < pages then M.next:Show() else M.next:Hide() end
  local s = mod.SyncOn() and (mod.diag and (ns.api("C_ChatInfo.SendAddonMessage") or ns.api("SendAddonMessage")) and "ok" or "noapi") or "off"
  M.note:SetText(STATUS[s])
end
