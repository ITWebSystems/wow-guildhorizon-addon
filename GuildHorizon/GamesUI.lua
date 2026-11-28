-- Reiter "Spiele": Tetris (Pfeiltasten, Leertaste = sofort fallen) und Gilden-Bestenliste.
-- Waehrend des Spiels fangen wir die Tastatur ab (EnableKeyboard, Weitergabe aus), damit Pfeile/Leertaste nicht den Charakter
-- bewegen oder springen lassen. Esc pausiert und gibt die Tastatur wieder frei.
local _, ns = ...
local UI = ns.UI
if not UI then return end

local T = ns.Tetris
local CELL, GAPC = 24, 1                  -- Zellgroesse (Einheiten), Abstand
local ROWS = 12                           -- Zeilen der Bestenliste
local EMPTY = { 0.13, 0.13, 0.16 }

local function fmt(n)                     -- 12345 -> 12.345
  local s = tostring(math.floor(n or 0))
  local out = s
  while true do
    local r, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1.%2")
    out = r
    if k == 0 then break end
  end
  return out
end

local function setCol(t, c, a)
  if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], a or 1) else t:SetTexture(c[1], c[2], c[3], a or 1) end
end

local gs = { g = nil, mode = "idle", sub = "T" }   -- mode: idle | playing | paused | over
UI.game = gs

function UI.GamesSub()
  local d = ns.Games and ns.Games.Data()
  if d and d.tetris.best > 0 then return "Tetris · Bestwert " .. fmt(d.tetris.best) end
  return "Tetris"
end

function UI.BuildGames(p, w)
  local C = UI.COLORS
  local text, card, rect, wrap = UI.text, UI.card, UI.rect, UI.wrap
  local G = {}
  w.games = G
  G.btns = {}
  for i, e in ipairs({ { "T", "Tetris" }, { "B", "Bestenliste" } }) do
    local b = UI.Button(p, e[2], 150, 28, false, function() UI.SetGamesSub(e[1]) end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 158, 0)
    G.btns[e[1]] = b
  end

  -- ------------------------------------------------------------ Tetris
  local vT = UI.create("Frame", nil, p); vT:SetSize(UI.BODY_W, UI.BODY_H - 40); vT:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -40)
  G.vT = vT
  local bc = card(vT, 0, 0, 276, 516)
  local bf = UI.create("Frame", nil, bc); bf:SetSize(T.W * CELL, T.H * CELL); bf:SetPoint("TOPLEFT", bc, "TOPLEFT", 18, -18)
  local back = rect(bf, "BACKGROUND", { 0.03, 0.03, 0.04 }, 0.92); back:SetAllPoints(bf)
  G.cells = {}
  for y = 0, T.H - 1 do
    for x = 0, T.W - 1 do
      local t = bf:CreateTexture(nil, "ARTWORK")
      t:SetSize(CELL - 2 * GAPC, CELL - 2 * GAPC)
      t:SetPoint("TOPLEFT", bf, "TOPLEFT", x * CELL + GAPC, -(y * CELL + GAPC))
      setCol(t, EMPTY, 0.55)
      G.cells[y * T.W + x] = t
    end
  end
  local msgF = UI.create("Frame", nil, bf); msgF:SetAllPoints(bf)
  G.msg = text(msgF, 18, "bone", "CENTER", "display"); G.msg:SetPoint("TOP", msgF, "TOP", 0, -170); G.msg:SetWidth(T.W * CELL - 20); G.msg:SetHeight(120)
  if G.msg.SetWordWrap then G.msg:SetWordWrap(true) end

  local rc = card(vT, 288, 0, 472, 516)
  local rt = text(rc, 16, "accentHi", "LEFT", "display"); rt:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -16); rt:SetText("Tetris")
  G.stat = {}
  for i, cap in ipairs({ "Punkte", "Zeilen", "Stufe", "Bestwert" }) do
    local y = -54 - (i - 1) * 50
    local c = text(rc, 12, "muted", "LEFT"); c:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, y); c:SetText(cap)
    local v = text(rc, 22, i == 4 and "accentHi" or "bone", "LEFT", "medium"); v:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, y - 16); v:SetWidth(200)
    G.stat[i] = v
  end
  local nl = text(rc, 12, "muted", "LEFT"); nl:SetPoint("TOPLEFT", rc, "TOPLEFT", 300, -54); nl:SetText("Nächster Stein")
  local nf = UI.create("Frame", nil, rc); nf:SetSize(4 * 22, 4 * 22); nf:SetPoint("TOPLEFT", rc, "TOPLEFT", 300, -74)
  local nback = rect(nf, "BACKGROUND", { 0.03, 0.03, 0.04 }, 0.92); nback:SetAllPoints(nf)
  G.next = {}
  for y = 0, 3 do
    for x = 0, 3 do
      local t = nf:CreateTexture(nil, "ARTWORK"); t:SetSize(20, 20); t:SetPoint("TOPLEFT", nf, "TOPLEFT", x * 22 + 1, -(y * 22 + 1))
      setCol(t, EMPTY, 0.3)
      G.next[y * 4 + x] = t
    end
  end
  G.btnStart = UI.Button(rc, "Spiel starten", 200, 34, true, function() UI.GameStart() end)
  G.btnStart:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -270)
  G.btnPause = UI.Button(rc, "Pause", 120, 34, false, function() UI.GameTogglePause() end)
  G.btnPause:SetPoint("LEFT", G.btnStart, "RIGHT", 10, 0)
  local ct = text(rc, 13, "bone", "LEFT", "display"); ct:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -326); ct:SetText("Steuerung")
  local ch = wrap(text(rc, 13, "text", "LEFT", "game"), 436, 120); ch:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -350)
  ch:SetText("Pfeil links / rechts: Stein bewegen\nPfeil hoch: Stein drehen\nPfeil runter: schneller fallen\nLeertaste: Stein sofort fallen lassen\nEsc oder P: Pause")
  local cn = wrap(text(rc, 12, "muted", "LEFT"), 436, 56); cn:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -462)
  cn:SetText("Während des Spiels gehören alle Tasten dem Spiel (Charakter und Chat reagieren nicht). Mit Esc, Pause oder beim Wechsel des Reiters pausiert das Spiel und die Tasten sind wieder frei.")

  -- Tastatur: nur waehrend des Spiels aktiv
  local kf = UI.create("Frame", nil, vT); kf:SetSize(1, 1); kf:SetPoint("TOPLEFT", vT, "TOPLEFT", 0, 0)
  G.kf = kf
  local function capture(on)
    if on then
      pcall(kf.EnableKeyboard, kf, true)
      pcall(kf.SetPropagateKeyboardInput, kf, false)
    else
      pcall(kf.SetPropagateKeyboardInput, kf, true)
      pcall(kf.EnableKeyboard, kf, false)
    end
    G.captured = on and true or false
  end
  G.capture = capture

  local function paint()
    local g = gs.g
    local view = {}
    if g then
      for y = 0, T.H - 1 do
        for x = 0, T.W - 1 do
          local v = g.board[y][x]
          if v ~= 0 then view[y * T.W + x] = { T.KINDS[v], 1 } end
        end
      end
      if gs.mode == "playing" and not g.over then
        local gy = T.GhostY(g)
        for _, c in ipairs(T.Cells(g.cur, g.cur.x, gy)) do
          if c[2] >= 0 then view[c[2] * T.W + c[1]] = { g.cur.kind, 0.28 } end
        end
      end
      if not g.over or gs.mode == "over" then
        for _, c in ipairs(T.Cells(g.cur)) do
          if c[2] >= 0 then view[c[2] * T.W + c[1]] = { g.cur.kind, 1 } end
        end
      end
    end
    for y = 0, T.H - 1 do
      for x = 0, T.W - 1 do
        local v = view[y * T.W + x]
        if v then setCol(G.cells[y * T.W + x], T.COLORS[v[1]], v[2]) else setCol(G.cells[y * T.W + x], EMPTY, 0.55) end
      end
    end
    for i = 0, 15 do setCol(G.next[i], EMPTY, 0.3) end
    if g and g.nextKind then
      local n = (g.nextKind == "I") and 0 or 1
      for _, c in ipairs(T.SHAPES[g.nextKind][1]) do
        local x, y = c[1] + (g.nextKind == "O" and 1 or 0), c[2] + n
        if x >= 0 and x < 4 and y >= 0 and y < 4 then setCol(G.next[y * 4 + x], T.COLORS[g.nextKind], 1) end
      end
    end
  end
  G.paint = paint

  local function stats()
    local g = gs.g
    local d = ns.Games and ns.Games.Data()
    G.stat[1]:SetText(fmt(g and g.score or 0))
    G.stat[2]:SetText(tostring(g and g.lines or 0))
    G.stat[3]:SetText(tostring(g and g.level or 0))
    G.stat[4]:SetText(fmt(d and d.tetris.best or 0))
  end

  local function buttons()
    G.btnStart.label:SetText((gs.mode == "playing" or gs.mode == "paused") and "Neu starten" or "Spiel starten")
    G.btnPause.label:SetText(gs.mode == "paused" and "Weiter" or "Pause")
    if gs.mode == "playing" or gs.mode == "paused" then G.btnPause:Show() else G.btnPause:Hide() end
  end

  local function message()
    local g = gs.g
    if gs.mode == "idle" then G.msg:SetText("Bereit?\nKlicke auf „Spiel starten“")
    elseif gs.mode == "paused" then G.msg:SetText("Pause\nKlicke auf „Weiter“")
    elseif gs.mode == "over" then
      G.msg:SetText("Game Over\n" .. fmt(g and g.score or 0) .. " Punkte" .. (gs.newBest and "\nNeue Bestleistung!" or ""))
    else G.msg:SetText("") end
  end

  function G.update() stats(); buttons(); message(); paint() end

  local function finish()
    gs.mode = "over"
    capture(false)
    gs.newBest = ns.Games and ns.Games.Submit(gs.g.score, gs.g.lines, gs.g.level) or false
    G.update()
    if UI.RefreshGames then pcall(UI.RefreshGames) end
  end

  local function after()
    if gs.g and gs.g.over then finish() else stats(); paint() end
  end

  function UI.GameStart()
    if not ns.Active() then return end   -- ohne Gilde ruht auch das Spiel
    gs.g = T.New({ level = 0 })
    gs.mode, gs.newBest = "playing", false
    capture(true)
    G.update()
  end

  function UI.GamePause()
    if gs.mode ~= "playing" then return end
    gs.mode = "paused"
    capture(false)
    G.update()
  end

  function UI.GameTogglePause()
    if gs.mode == "playing" then UI.GamePause()
    elseif gs.mode == "paused" then gs.mode = "playing"; capture(true); G.update() end
  end

  function UI.GamesLeave() UI.GamePause() end

  kf:SetScript("OnKeyDown", function(self, key)
    if gs.mode ~= "playing" or not gs.g then return end
    pcall(self.SetPropagateKeyboardInput, self, false)
    local g = gs.g
    if key == "LEFT" then T.Move(g, -1)
    elseif key == "RIGHT" then T.Move(g, 1)
    elseif key == "UP" then T.Rotate(g, 1)
    elseif key == "DOWN" then T.SoftDrop(g)
    elseif key == "SPACE" then T.HardDrop(g)
    elseif key == "ESCAPE" or key == "P" then UI.GamePause(); return end
    after()
  end)
  kf:SetScript("OnUpdate", function(_, elapsed)
    if gs.mode == "playing" and gs.g and T.Step(gs.g, math.min(elapsed or 0, 0.25)) then after() end
  end)
  kf:SetScript("OnHide", function() UI.GamePause() end)

  -- ------------------------------------------------------------ Bestenliste
  local vB = UI.create("Frame", nil, p); vB:SetSize(UI.BODY_W, UI.BODY_H - 40); vB:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -40)
  G.vB = vB
  local lc = card(vB, 0, 0, UI.BODY_W, 516)
  local lt = text(lc, 16, "accentHi", "LEFT", "display"); lt:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -16); lt:SetText("Gilden-Bestenliste · Tetris")
  G.count = text(lc, 12, "muted", "LEFT"); G.count:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -42); G.count:SetWidth(420)
  G.btnAsk = UI.Button(lc, "Liste aktualisieren", 170, 28, false, function() UI.GamesAsk(true) end)
  G.btnAsk:SetPoint("TOPRIGHT", lc, "TOPRIGHT", -18, -14)
  local cols = { { "#", 18, 34, "LEFT" }, { "Name", 58, 250, "LEFT" }, { "Punkte", 318, 110, "RIGHT" }, { "Zeilen", 442, 70, "RIGHT" },
                 { "Stufe", 526, 56, "RIGHT" }, { "Zuletzt", 596, 146, "RIGHT" } }
  for _, c in ipairs(cols) do
    local h = text(lc, 12, "muted", "LEFT", "display"); h:SetPoint("TOPLEFT", lc, "TOPLEFT", c[2], -72); h:SetWidth(c[3]); h:SetJustifyH(c[4]); h:SetText(c[1])
  end
  G.rows = {}
  for i = 1, ROWS do
    local y = -94 - (i - 1) * 32
    local r = {}
    r.bg = rect(lc, "BACKGROUND", C.panel2, 0.9); r.bg:SetPoint("TOPLEFT", lc, "TOPLEFT", 10, y + 4); r.bg:SetSize(UI.BODY_W - 20, 28); r.bg:Hide()
    r.f = {}
    for k, c in ipairs(cols) do
      local fs = text(lc, 14, "text", c[4], k == 2 and "game" or "medium"); fs:SetPoint("TOPLEFT", lc, "TOPLEFT", c[2], y - 3); fs:SetWidth(c[3])
      r.f[k] = fs
    end
    G.rows[i] = r
  end
  G.empty = wrap(text(lc, 13, "muted", "CENTER"), UI.BODY_W - 60, 60); G.empty:SetPoint("TOPLEFT", lc, "TOPLEFT", 30, -200)
  G.sync = wrap(text(lc, 12, "muted", "LEFT"), UI.BODY_W - 36, 44); G.sync:SetPoint("BOTTOMLEFT", lc, "BOTTOMLEFT", 18, 14)

  UI.SetGamesSub(gs.sub)
  G.update()
end

local SYNC_TEXT = {
  ok = "Gilden-Sync aktiv: Bestleistungen anderer Gilden-Addons erscheinen, sobald deren Spieler online sind oder die Liste angefragt wird. Die Werte meldet jeder Spieler selbst.",
  off = "Gilden-Sync ist ausgeschaltet (Einstellungen › Allgemein). Es werden nur deine eigenen Werte gezeigt und nichts gesendet.",
  noguild = "Keine Gilde erkannt: Es werden nur deine eigenen Werte gezeigt.",
  noapi = "Der Client bietet keine Addon-Nachrichten an (noch nicht geprüft): Es werden nur deine eigenen Werte gezeigt.",
}

function UI.GamesAsk(force)
  if not ns.Games then return end
  if force then ns.Games.diag.lastReq = -1000 end
  ns.Games.Request()
end

function UI.SetGamesSub(which)
  local w = UI.w
  local G = w and w.games
  if not G then return end
  gs.sub = which
  if which == "B" then
    UI.GamePause()
    G.vT:Hide(); G.vB:Show()
    UI.GamesAsk(false)
  else
    G.vB:Hide(); G.vT:Show()
  end
  for k, b in pairs(G.btns) do b:SetActive(k == which) end
  if UI.RefreshGames then pcall(UI.RefreshGames) end
end

function UI.RefreshGames()
  local w = UI.w
  local G = w and w.games
  if not (G and ns.Games) then return end
  local d = ns.Games.Data()
  if gs.sub == "T" then
    G.stat[4]:SetText(fmt(d and d.tetris.best or 0))
    return
  end
  local board = ns.Games.Board()
  local now = ns.now()
  for i = 1, ROWS do
    local e, r = board[i], G.rows[i]
    if e then
      r.f[1]:SetText(tostring(i)); r.f[2]:SetText(e.name .. (e.me and "  (du)" or ""))
      r.f[3]:SetText(fmt(e.score)); r.f[4]:SetText(tostring(e.lines)); r.f[5]:SetText(tostring(e.level))
      r.f[6]:SetText(e.at > 0 and UI.ago(math.max(0, now - e.at)) or "–")
      local col = e.me and UI.COLORS.accentHi or UI.COLORS.text
      for k = 1, 6 do r.f[k]:SetTextColor(col[1], col[2], col[3]) end
      if e.me then r.bg:Show() else r.bg:Hide() end
    else
      for k = 1, 6 do r.f[k]:SetText("") end
      r.bg:Hide()
    end
  end
  G.count:SetText(#board == 0 and "Noch niemand hat gespielt." or (#board == 1 and "1 Mitglied hat gespielt." or (#board .. " Mitglieder haben gespielt.")))
  G.empty:SetText(#board == 0 and "Spiele eine Runde Tetris – deine Punkte erscheinen hier und bei den Gildenmitgliedern mit GuildHorizon." or "")
  G.sync:SetText(SYNC_TEXT[ns.Games.SyncStatus()] or "")
end
