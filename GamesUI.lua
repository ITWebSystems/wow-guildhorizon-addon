-- Reiter "Spiele": Tetris, Snake und Gilden-Bestenliste (je Spiel waehlbar).
-- Waehrend des Spiels fangen wir die Tastatur ab (EnableKeyboard, Weitergabe je Taste), damit Pfeile/Leertaste nicht den Charakter
-- bewegen oder springen lassen. Esc pausiert und gibt die Tastatur wieder frei.
-- Einstellung "WASD frei lassen" (settings.games_wasd_free): aus = W A S D steuern das Spiel mit und alle Tasten gehoeren dem Spiel;
-- an = nur Pfeile, Leertaste, P und Esc sind gesperrt, alle anderen Tasten gehen an das Spiel nicht mehr verloren (Weitergabe).
local _, ns = ...
local UI = ns.UI
if not UI then return end

local T, SN = ns.Tetris, ns.Snake
local CELL, GAPC = 24, 1                  -- Tetris: Zellgroesse (Einheiten), Abstand
local SCELL = 26                          -- Snake: Zellgroesse
local ROWS = 12                           -- Zeilen der Bestenliste
local EMPTY = { 0.13, 0.13, 0.16 }
local SNAKE_BODY, SNAKE_HEAD = { 0.80, 0.78, 0.68 }, { 1.00, 0.96, 0.82 }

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

local function setting(key, default)
  local s = GuildHorizonDB and GuildHorizonDB.settings
  local v = s and s[key]
  if v == nil then return default end
  return v
end
local function setSetting(key, v)
  if GuildHorizonDB and GuildHorizonDB.settings then GuildHorizonDB.settings[key] = v and true or false end
end
function UI.WasdFree() return setting("games_wasd_free", false) == true end

-- Spielstein-Zelle mit Rand, Farbflaeche und Glanzkante. Set(nil) = leer. Wiederholtes Setzen derselben Farbe kostet nichts.
local function newCell(parent, size)
  local c = {}
  c.o = parent:CreateTexture(nil, "ARTWORK"); c.o:SetSize(size, size)
  c.i = parent:CreateTexture(nil, "OVERLAY"); c.i:SetSize(size - 6, size - 6); c.i:SetPoint("CENTER", c.o, "CENTER", 0, 0)
  c.s = parent:CreateTexture(nil, "OVERLAY"); c.s:SetSize(size - 8, 2); c.s:SetPoint("TOP", c.i, "TOP", 0, -1)
  function c.Place(x, y) c.o:ClearAllPoints(); c.o:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y) end
  function c.Off()   -- ganz unsichtbar (Vorschaukaesten ohne Stein)
    c.o:Hide(); c.i:Hide(); c.s:Hide(); c.lc, c.la, c.off = "off", 0, true
  end
  function c.Set(col, a)
    a = a or 1
    if c.off then c.off = false; c.o:Show() end
    if c.lc == col and c.la == a then return end
    c.lc, c.la = col, a
    if not col then
      setCol(c.o, EMPTY, 0.55); c.i:Hide(); c.s:Hide()
      return
    end
    setCol(c.o, { col[1] * 0.45, col[2] * 0.45, col[3] * 0.45 }, a)
    setCol(c.i, col, a); c.i:Show()
    setCol(c.s, { 1, 1, 1 }, 0.30 * a); c.s:Show()
  end
  c.Set(nil)
  return c
end

local function tipShow(owner, title, lines)
  local tip = ns.api("GameTooltip")
  if type(tip) ~= "table" then return end
  pcall(function()
    tip:SetOwner(owner, "ANCHOR_LEFT")
    tip:AddLine(title, 1, 0.82, 0.3)
    for _, l in ipairs(lines) do tip:AddLine(l, 0.9, 0.9, 0.9, true) end
    tip:Show()
  end)
end
local function tipHide()
  local tip = ns.api("GameTooltip")
  if type(tip) == "table" then pcall(function() tip:Hide() end) end
end

local function infoButton(parent, title, lines)
  local b = UI.Button(parent, "?", 26, 26, false, function() end)
  local oldIn, oldOut = b:GetScript("OnEnter"), b:GetScript("OnLeave")
  b:SetScript("OnEnter", function(...) if oldIn then oldIn(...) end; tipShow(b, title, lines) end)
  b:SetScript("OnLeave", function(...) if oldOut then oldOut(...) end; tipHide() end)
  return b
end

local KEY_TIP = {
  "Während des Spiels gehören die Tasten dem Spiel: Charakter und Chat reagieren nicht.",
  "Esc, P, der Pause-Button oder ein Wechsel des Reiters pausiert das Spiel und gibt alle Tasten wieder frei.",
  "Mit „WASD frei lassen“ sind nur Pfeiltasten, Leertaste, P und Esc gesperrt. W A S D bewegen dann weiter den Charakter und steuern das Spiel nicht mit.",
}

-- Zustand je Spiel: mode idle | playing | paused | over. gs = Tetris (UI.game), ss = Snake (UI.snake)
local gs = { g = nil, mode = "idle", sub = "T", board = "tetris" }
local ss = { g = nil, mode = "idle" }
UI.game, UI.snake = gs, ss
local RUN = { T = gs, S = ss }

function UI.GamesSub()
  local d = ns.Games and ns.Games.Data()
  if not d then return "Tetris · Snake" end
  local parts = {}
  if d.tetris.best > 0 then parts[#parts + 1] = "Tetris " .. fmt(d.tetris.best) end
  if d.snake.best > 0 then parts[#parts + 1] = "Snake " .. fmt(d.snake.best) end
  if #parts == 0 then return "Tetris · Snake" end
  return table.concat(parts, " · ")
end

-- Zwei-Spalten-Steuerungsliste
local function keyList(parent, x, y, rows)
  for i, r in ipairs(rows) do
    local k = UI.text(parent, 13, "accentHi", "LEFT", "medium"); k:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - (i - 1) * 20); k:SetWidth(120); k:SetText(r[1])
    local a = UI.text(parent, 13, "text", "LEFT", "game"); a:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 124, y - (i - 1) * 20); a:SetWidth(190); a:SetText(r[2])
  end
end

local function switchRow(parent, x, y, labelW, label, key, default, onSet)
  local lab = UI.text(parent, 13, "text", "LEFT", "medium"); lab:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y); lab:SetWidth(labelW); lab:SetText(label)
  local sw = UI.Switch(parent, function() return setting(key, default) end, function(v) setSetting(key, v); if onSet then onSet() end end)
  sw:SetPoint("TOPLEFT", parent, "TOPLEFT", x + labelW + 8, y + 3)
  return sw
end

function UI.BuildGames(p, w)
  local C = UI.COLORS
  local text, card, rect, wrap = UI.text, UI.card, UI.rect, UI.wrap
  local G = {}
  w.games = G
  G.btns = {}
  for i, e in ipairs({ { "T", "Tetris" }, { "S", "Snake" }, { "B", "Bestenliste" } }) do
    local b = UI.Button(p, e[2], 150, 28, false, function() UI.SetGamesSub(e[1]) end)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", (i - 1) * 158, 0)
    G.btns[e[1]] = b
  end

  -- Tastatur: ein Rahmen fuer beide Spiele, nur waehrend des Spiels aktiv
  local kf = UI.create("Frame", nil, p); kf:SetSize(1, 1); kf:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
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

  -- Spiel starten/pausieren (gemeinsam)
  local function pauseState(st)
    if st.mode ~= "playing" then return end
    st.mode = "paused"
    capture(false)
    st.update()
  end
  local function toggleState(st)
    if st.mode == "playing" then pauseState(st)
    elseif st.mode == "paused" then st.mode = "playing"; capture(true); st.update() end
  end
  function UI.GamePause() pauseState(gs); pauseState(ss) end
  function UI.GameTogglePause() toggleState(gs) end
  function UI.SnakeTogglePause() toggleState(ss) end
  function UI.GamesLeave() UI.GamePause() end

  local KEYMAP = {   -- Taste -> Aktion (WASD nur, wenn nicht freigegeben)
    LEFT = "LEFT", RIGHT = "RIGHT", UP = "UP", DOWN = "DOWN", SPACE = "SPACE", P = "PAUSE", PAUSE = "PAUSE", ESCAPE = "PAUSE",
  }
  local WASD = { A = "LEFT", D = "RIGHT", W = "UP", S = "DOWN" }
  local REPEAT = { LEFT = { 0.17, 0.05 }, RIGHT = { 0.17, 0.05 }, DOWN = { 0.17, 0.045 } }   -- Aktion -> { Verzoegerung, Takt } in s
  local held, rep = {}, nil
  kf:SetScript("OnKeyDown", function(self, key)
    local st = RUN[gs.sub]
    if not st or st.mode ~= "playing" or not st.g then return end
    local act = KEYMAP[key]
    if not act and not UI.WasdFree() then act = WASD[key] end
    -- Weitergabe: gesperrt ist, was das Spiel nutzt; im Normalfall gehoeren dem Spiel alle Tasten
    pcall(self.SetPropagateKeyboardInput, self, UI.WasdFree() and not act)
    if not act then return end
    if act == "PAUSE" then pauseState(st); return end
    -- Tetris: Taste halten = gleiten (Wiederholung nach kurzer Verzoegerung). Wiederholungen des Betriebssystems werden ignoriert.
    if st == gs and REPEAT[act] then
      if held[key] then return end
      held[key] = true
      rep = { key = key, act = act, t = 0, delay = REPEAT[act][1] }
    end
    st.onkey(act)
    st.after()
  end)
  kf:SetScript("OnKeyUp", function(_, key)
    if not held[key] then return end
    held[key] = nil
    if rep and rep.key == key then
      rep = nil
      for k in pairs(held) do   -- noch gehaltene Gleittaste uebernimmt
        local a = KEYMAP[k] or WASD[k]
        if a and REPEAT[a] then rep = { key = k, act = a, t = 0, delay = REPEAT[a][1] }; break end
      end
    end
  end)
  kf:SetScript("OnUpdate", function(_, elapsed)
    local st = RUN[gs.sub]
    if not (st and st.mode == "playing" and st.g) then
      if rep or next(held) then rep, held = nil, {} end
      return
    end
    local dt = math.min(elapsed or 0, 0.25)
    if rep then
      -- Sicherung: Taste nicht mehr gedrueckt (z. B. Fokus verloren, kein KeyUp), dann stoppen
      local isDown = ns.api("IsKeyDown")
      if type(isDown) == "function" then
        local ok, down = pcall(isDown, rep.key)
        if ok and down == false then held[rep.key] = nil; rep = nil end
      end
    end
    local changed = false
    if rep and st == gs then
      rep.t = rep.t + dt
      local guard = 0
      while rep.t >= rep.delay and guard < 8 and not st.g.over do
        rep.t = rep.t - rep.delay; rep.delay = REPEAT[rep.act][2]; guard = guard + 1
        st.onkey(rep.act); changed = true
      end
    end
    if st.step(dt) then changed = true end
    if changed then st.after() end
  end)
  kf:SetScript("OnHide", function() UI.GamePause() end)

  -- ------------------------------------------------------------ Tetris
  local vT = UI.create("Frame", nil, p); vT:SetSize(UI.BODY_W, UI.BODY_H - 40); vT:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -40)
  G.vT = vT
  local bc = card(vT, 0, 0, 276, 516)
  local bf = UI.create("Frame", nil, bc); bf:SetSize(T.W * CELL, T.H * CELL); bf:SetPoint("TOPLEFT", bc, "TOPLEFT", 18, -18)
  local back = rect(bf, "BACKGROUND", { 0.03, 0.03, 0.04 }, 0.92); back:SetAllPoints(bf)
  G.cells = {}
  for y = 0, T.H - 1 do
    for x = 0, T.W - 1 do
      local c = newCell(bf, CELL - 2 * GAPC)
      c.Place(x * CELL + GAPC, y * CELL + GAPC)
      G.cells[y * T.W + x] = c
    end
  end
  local msgF = UI.create("Frame", nil, bf); msgF:SetAllPoints(bf)
  G.msg = text(msgF, 18, "bone", "CENTER", "display"); G.msg:SetPoint("TOP", msgF, "TOP", 0, -170); G.msg:SetWidth(T.W * CELL - 20); G.msg:SetHeight(120)
  if G.msg.SetWordWrap then G.msg:SetWordWrap(true) end

  local rc = card(vT, 288, 0, 472, 516)
  local rt = text(rc, 16, "accentHi", "LEFT", "display"); rt:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -16); rt:SetText("Tetris")
  G.info = infoButton(rc, "Tastatur", KEY_TIP); G.info:SetPoint("TOPRIGHT", rc, "TOPRIGHT", -18, -12)
  G.stat = {}
  for i, cap in ipairs({ "Punkte", "Zeilen", "Stufe", "Bestwert" }) do
    local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
    local x, y = 18 + col * 150, -54 - row * 58
    local c = text(rc, 12, "muted", "LEFT"); c:SetPoint("TOPLEFT", rc, "TOPLEFT", x, y); c:SetText(cap)
    local v = text(rc, 22, i == 4 and "accentHi" or "bone", "LEFT", "medium"); v:SetPoint("TOPLEFT", rc, "TOPLEFT", x, y - 16); v:SetWidth(140)
    G.stat[i] = v
  end
  -- die naechsten drei Steine
  local nl = text(rc, 12, "muted", "LEFT"); nl:SetPoint("TOPLEFT", rc, "TOPLEFT", 340, -54); nl:SetText("Als Nächstes")
  G.nextBox = {}
  for n = 1, T.PREVIEW do
    local nf = UI.create("Frame", nil, rc); nf:SetSize(112, 52); nf:SetPoint("TOPLEFT", rc, "TOPLEFT", 340, -74 - (n - 1) * 60)
    local nback = rect(nf, "BACKGROUND", { 0.03, 0.03, 0.04 }, 0.92); nback:SetAllPoints(nf)
    local cells = {}
    for i = 1, 4 do cells[i] = newCell(nf, 20) end
    G.nextBox[n] = { cells = cells }
  end
  G.btnStart = UI.Button(rc, "Spiel starten", 170, 34, true, function() UI.GameStart() end)
  G.btnStart:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -176)
  G.btnPause = UI.Button(rc, "Pause", 110, 34, false, function() UI.GameTogglePause() end)
  G.btnPause:SetPoint("LEFT", G.btnStart, "RIGHT", 10, 0)
  local ct = text(rc, 13, "bone", "LEFT", "display"); ct:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -232); ct:SetText("Steuerung")
  keyList(rc, 18, -256, {
    { "Links / Rechts", "Stein bewegen (halten = gleiten)" }, { "Hoch", "Stein drehen" }, { "Runter", "Schneller fallen (halten)" },
    { "Leertaste", "Sofort fallen lassen" }, { "P oder Esc", "Pause" },
  })
  G.wasdT = switchRow(rc, 18, -372, 240, "WASD frei lassen", "games_wasd_free", false, function() if G.wasdS then G.wasdS.Refresh() end end)
  local wn = wrap(text(rc, 12, "muted", "LEFT"), 436, 40); wn:SetPoint("TOPLEFT", rc, "TOPLEFT", 18, -396)
  wn:SetText("Aus: W A S D steuern das Spiel mit. An: sie bewegen weiter den Charakter. Die Info-Taste oben rechts erklärt die Tastenabfrage.")

  local function paintTetris()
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
          if c[2] >= 0 then view[c[2] * T.W + c[1]] = { g.cur.kind, 0.30 } end
        end
      end
      if not g.over or gs.mode == "over" then
        for _, c in ipairs(T.Cells(g.cur)) do
          if c[2] >= 0 then view[c[2] * T.W + c[1]] = { g.cur.kind, 1 } end
        end
      end
    end
    for i = 0, T.W * T.H - 1 do
      local v = view[i]
      if v then G.cells[i].Set(T.COLORS[v[1]], v[2]) else G.cells[i].Set(nil) end
    end
    -- Vorschau: Stein mittig im Kasten (112 x 52), Zellen 22 gross
    local q = g and T.Next(g, T.PREVIEW) or {}
    for n = 1, T.PREVIEW do
      local box, kind = G.nextBox[n], q[n]
      if kind then
        local cs = T.SHAPES[kind][1]
        local x0, x1, y0, y1 = 99, -99, 99, -99
        for _, c in ipairs(cs) do x0, x1, y0, y1 = math.min(x0, c[1]), math.max(x1, c[1]), math.min(y0, c[2]), math.max(y1, c[2]) end
        local ox = (112 - (x1 - x0 + 1) * 22) / 2
        local oy = (52 - (y1 - y0 + 1) * 22) / 2
        for i, c in ipairs(cs) do
          box.cells[i].Place(ox + (c[1] - x0) * 22 + 1, oy + (c[2] - y0) * 22 + 1)
          box.cells[i].Set(T.COLORS[kind], 1)
        end
      else
        for i = 1, 4 do box.cells[i].Off() end
      end
    end
  end
  G.paint = paintTetris

  local function statsTetris()
    local g = gs.g
    local d = ns.Games and ns.Games.Data()
    G.stat[1]:SetText(fmt(g and g.score or 0))
    G.stat[2]:SetText(tostring(g and g.lines or 0))
    G.stat[3]:SetText(tostring(g and g.level or 0))
    G.stat[4]:SetText(fmt(d and d.tetris.best or 0))
  end

  function gs.update()
    statsTetris()
    G.btnStart.label:SetText((gs.mode == "playing" or gs.mode == "paused") and "Neu starten" or "Spiel starten")
    G.btnPause.label:SetText(gs.mode == "paused" and "Weiter" or "Pause")
    if gs.mode == "playing" or gs.mode == "paused" then G.btnPause:Show() else G.btnPause:Hide() end
    local g = gs.g
    if gs.mode == "idle" then G.msg:SetText("Bereit?\nKlicke auf „Spiel starten“")
    elseif gs.mode == "paused" then G.msg:SetText("Pause\nKlicke auf „Weiter“")
    elseif gs.mode == "over" then
      G.msg:SetText("Game Over\n" .. fmt(g and g.score or 0) .. " Punkte" .. (gs.newBest and "\nNeue Bestleistung!" or ""))
    else G.msg:SetText("") end
    paintTetris()
  end
  G.update = gs.update

  local function finishState(st, game, score, extra, level)
    st.mode = "over"
    capture(false)
    st.newBest = ns.Games and ns.Games.Submit(score, extra, level, game) or false
    st.update()
    if UI.RefreshGames then pcall(UI.RefreshGames) end
  end

  function gs.after()
    if gs.g and gs.g.over then finishState(gs, "tetris", gs.g.score, gs.g.lines, gs.g.level) else statsTetris(); paintTetris() end
  end
  function gs.step(dt) return T.Step(gs.g, dt) end
  function gs.onkey(act)
    local g = gs.g
    if act == "LEFT" then T.Move(g, -1)
    elseif act == "RIGHT" then T.Move(g, 1)
    elseif act == "UP" then T.Rotate(g, 1)
    elseif act == "DOWN" then T.SoftDrop(g)
    elseif act == "SPACE" then T.HardDrop(g) end
  end
  function UI.GameStart()
    if not ns.Active() then return end   -- ohne Gilde ruht auch das Spiel
    pauseState(ss)
    gs.g = T.New({ level = 0 })
    gs.mode, gs.newBest = "playing", false
    capture(true)
    gs.update()
  end

  -- ------------------------------------------------------------ Snake
  local vS = UI.create("Frame", nil, p); vS:SetSize(UI.BODY_W, UI.BODY_H - 40); vS:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -40)
  G.vS = vS
  local sc = card(vS, 0, 0, SN.W * SCELL + 36, 516)
  local sf = UI.create("Frame", nil, sc); sf:SetSize(SN.W * SCELL, SN.H * SCELL); sf:SetPoint("TOPLEFT", sc, "TOPLEFT", 18, -18)
  local sback = rect(sf, "BACKGROUND", { 0.03, 0.03, 0.04 }, 0.92); sback:SetAllPoints(sf)
  G.scells = {}
  for y = 0, SN.H - 1 do
    for x = 0, SN.W - 1 do
      local c = newCell(sf, SCELL - 2)
      c.Place(x * SCELL + 1, y * SCELL + 1)
      G.scells[y * SN.W + x] = c
    end
  end
  -- Gegenstands-Symbole auf dem Sonderfutter (je ein Kleinbild pro moeglichem Sonderfutter)
  local icF = UI.create("Frame", nil, sf); icF:SetAllPoints(sf)
  G.sicons = {}
  for i = 1, 3 do
    local t = icF:CreateTexture(nil, "OVERLAY"); t:SetSize(SCELL - 8, SCELL - 8)
    if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    t:Hide()
    G.sicons[i] = t
  end
  local smF = UI.create("Frame", nil, sf); smF:SetAllPoints(sf)
  G.smsg = text(smF, 18, "bone", "CENTER", "display"); G.smsg:SetPoint("TOP", smF, "TOP", 0, -170); G.smsg:SetWidth(SN.W * SCELL - 20); G.smsg:SetHeight(120)
  if G.smsg.SetWordWrap then G.smsg:SetWordWrap(true) end

  local sx = SN.W * SCELL + 36 + 12
  local sr = card(vS, sx, 0, UI.BODY_W - sx, 516)
  local rw = UI.BODY_W - sx - 36
  local srt = text(sr, 16, "accentHi", "LEFT", "display"); srt:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -16); srt:SetText("Snake")
  G.sinfo = infoButton(sr, "Tastatur", KEY_TIP); G.sinfo:SetPoint("TOPRIGHT", sr, "TOPRIGHT", -18, -12)
  G.sstat = {}
  for i, cap in ipairs({ "Punkte", "Länge", "Stufe", "Bestwert" }) do
    local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
    local x, y = 18 + col * math.floor(rw / 2 + 4), -50 - row * 54
    local c = text(sr, 12, "muted", "LEFT"); c:SetPoint("TOPLEFT", sr, "TOPLEFT", x, y); c:SetText(cap)
    local v = text(sr, 20, i == 4 and "accentHi" or "bone", "LEFT", "medium"); v:SetPoint("TOPLEFT", sr, "TOPLEFT", x, y - 16); v:SetWidth(math.floor(rw / 2))
    G.sstat[i] = v
  end
  G.sBtnStart = UI.Button(sr, "Spiel starten", 120, 32, true, function() UI.SnakeStart() end)
  G.sBtnStart:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -162)
  G.sBtnPause = UI.Button(sr, "Pause", 80, 32, false, function() UI.SnakeTogglePause() end)
  G.sBtnPause:SetPoint("LEFT", G.sBtnStart, "RIGHT", 8, 0)
  local lt = text(sr, 13, "bone", "LEFT", "display"); lt:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -208); lt:SetText("Futter")
  local legend = { { "normal", "Normal" }, { "green", "Selten" }, { "blue", "Rar" }, { "purple", "Episch" } }
  for i, e in ipairs(legend) do
    local def = SN.FOODS[e[1]]
    local y = -232 - (i - 1) * 28
    local sw = UI.create("Frame", nil, sr); sw:SetSize(22, 22); sw:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, y)
    local c = newCell(sw, 22); c.Place(0, 0); c.Set(def.color, 1)
    if def.icon then
      local ic = sw:CreateTexture(nil, "OVERLAY"); ic:SetSize(14, 14); ic:SetPoint("CENTER", sw, "CENTER", 0, 0)
      if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
      ic:SetTexture(UI.iconPath(def.icon))
    end
    local nm = text(sr, 13, "text", "LEFT", "medium"); nm:SetPoint("TOPLEFT", sr, "TOPLEFT", 50, y - 3); nm:SetWidth(80); nm:SetText(e[2])
    local pt = text(sr, 13, "accentHi", "LEFT", "medium"); pt:SetPoint("TOPLEFT", sr, "TOPLEFT", 130, y - 3); pt:SetWidth(60); pt:SetText("+" .. def.points)
  end
  local st2 = text(sr, 13, "bone", "LEFT", "display"); st2:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -352); st2:SetText("Steuerung")
  local sk = wrap(text(sr, 12, "text", "LEFT", "game"), rw, 36); sk:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -372)
  sk:SetText("Pfeiltasten oder W A S D\nP oder Esc: Pause")
  G.wasdS = switchRow(sr, 18, -410, rw - 54, "WASD frei lassen", "games_wasd_free", false, function() if G.wasdT then G.wasdT.Refresh() end end)
  G.wrapS = switchRow(sr, 18, -440, rw - 54, "Durch Wände fahren", "snake_wrap", true)
  local wh = wrap(text(sr, 12, "muted", "LEFT"), rw, 40); wh:SetPoint("TOPLEFT", sr, "TOPLEFT", 18, -462)
  wh:SetText("Aus: die Wand beendet das Spiel. Gilt ab dem nächsten Spiel.")

  local function paintSnake()
    local g = ss.g
    local view = {}
    for i = 0, SN.W * SN.H - 1 do view[i] = false end
    local icons = 0
    for _, t in ipairs(G.sicons) do t:Hide() end
    if g then
      for _, f in ipairs(g.foods) do
        local def = SN.FOODS[f.kind]
        local blink = f.ttl and f.ttl <= 8 and (g.ticks % 2 == 0)
        view[f.y * SN.W + f.x] = { def.color, blink and 0.45 or 1 }
        if def.icon and icons < #G.sicons then
          icons = icons + 1
          local t = G.sicons[icons]
          t:ClearAllPoints()
          t:SetPoint("TOPLEFT", sf, "TOPLEFT", f.x * SCELL + 5, -(f.y * SCELL + 5))
          t:SetTexture(UI.iconPath(def.icon))
          t:SetAlpha(blink and 0.45 or 1)
          t:Show()
        end
      end
      for i, c in ipairs(g.snake) do
        view[c[2] * SN.W + c[1]] = { i == 1 and SNAKE_HEAD or SNAKE_BODY, 1 }
      end
    end
    for i = 0, SN.W * SN.H - 1 do
      local v = view[i]
      if v then G.scells[i].Set(v[1], v[2]) else G.scells[i].Set(nil) end
    end
  end
  G.spaint = paintSnake

  local function statsSnake()
    local g = ss.g
    local d = ns.Games and ns.Games.Data()
    G.sstat[1]:SetText(fmt(g and g.score or 0))
    G.sstat[2]:SetText(tostring(g and SN.Length(g) or 0))
    G.sstat[3]:SetText(tostring(g and g.level or 0))
    G.sstat[4]:SetText(fmt(d and d.snake.best or 0))
  end

  function ss.update()
    statsSnake()
    G.sBtnStart.label:SetText((ss.mode == "playing" or ss.mode == "paused") and "Neu starten" or "Spiel starten")
    G.sBtnPause.label:SetText(ss.mode == "paused" and "Weiter" or "Pause")
    if ss.mode == "playing" or ss.mode == "paused" then G.sBtnPause:Show() else G.sBtnPause:Hide() end
    local g = ss.g
    if ss.mode == "idle" then G.smsg:SetText("Bereit?\nKlicke auf „Spiel starten“")
    elseif ss.mode == "paused" then G.smsg:SetText("Pause\nKlicke auf „Weiter“")
    elseif ss.mode == "over" then
      G.smsg:SetText((g and g.won and "Geschafft!\n" or "Game Over\n") .. fmt(g and g.score or 0) .. " Punkte" .. (ss.newBest and "\nNeue Bestleistung!" or ""))
    else G.smsg:SetText("") end
    paintSnake()
  end
  G.supdate = ss.update

  function ss.after()
    if ss.g and ss.g.over then finishState(ss, "snake", ss.g.score, SN.Length(ss.g), ss.g.level) else statsSnake(); paintSnake() end
  end
  function ss.step(dt) return SN.Step(ss.g, dt) end
  function ss.onkey(act)
    if act == "LEFT" or act == "RIGHT" or act == "UP" or act == "DOWN" then SN.Turn(ss.g, act) end
  end
  function UI.SnakeStart()
    if not ns.Active() then return end
    pauseState(gs)
    ss.g = SN.New({ wrap = setting("snake_wrap", true) ~= false })
    ss.mode, ss.newBest = "playing", false
    capture(true)
    ss.update()
  end

  -- ------------------------------------------------------------ Bestenliste
  local vB = UI.create("Frame", nil, p); vB:SetSize(UI.BODY_W, UI.BODY_H - 40); vB:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -40)
  G.vB = vB
  local lc = card(vB, 0, 0, UI.BODY_W, 516)
  local lt2 = text(lc, 16, "accentHi", "LEFT", "display"); lt2:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -18); lt2:SetText("Gilden-Bestenliste")
  G.bBtns = {}
  for i, k in ipairs(ns.Games.GAMES) do
    local b = UI.Button(lc, ns.Games.NAME[k], 100, 28, false, function() gs.board = k; UI.RefreshGames() end)
    b:SetPoint("TOPLEFT", lc, "TOPLEFT", 230 + (i - 1) * 108, -12)
    G.bBtns[k] = b
  end
  G.count = text(lc, 12, "muted", "LEFT"); G.count:SetPoint("TOPLEFT", lc, "TOPLEFT", 18, -48); G.count:SetWidth(420)
  G.btnAsk = UI.Button(lc, "Liste aktualisieren", 170, 28, false, function() UI.GamesAsk(true) end)
  G.btnAsk:SetPoint("TOPRIGHT", lc, "TOPRIGHT", -18, -12)
  local cols = { { "#", 18, 34, "LEFT" }, { "Name", 58, 250, "LEFT" }, { "Punkte", 318, 110, "RIGHT" }, { "Zeilen", 442, 70, "RIGHT" },
                 { "Stufe", 526, 56, "RIGHT" }, { "Zuletzt", 596, 146, "RIGHT" } }
  G.heads = {}
  for i, c in ipairs(cols) do
    local h = text(lc, 12, "muted", "LEFT", "display"); h:SetPoint("TOPLEFT", lc, "TOPLEFT", c[2], -76); h:SetWidth(c[3]); h:SetJustifyH(c[4]); h:SetText(c[1])
    G.heads[i] = h
  end
  G.rows = {}
  for i = 1, ROWS do
    local y = -98 - (i - 1) * 32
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
  gs.update(); ss.update()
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
  UI.GamePause()
  G.vT:Hide(); G.vS:Hide(); G.vB:Hide()
  if which == "B" then
    G.vB:Show()
    UI.GamesAsk(false)
  elseif which == "S" then
    G.vS:Show()
  else
    G.vT:Show()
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
  elseif gs.sub == "S" then
    G.sstat[4]:SetText(fmt(d and d.snake.best or 0))
    return
  end
  local game = gs.board or "tetris"
  for k, b in pairs(G.bBtns) do b:SetActive(k == game) end
  G.heads[4]:SetText(ns.Games.EXTRA[game])
  local board = ns.Games.Board(game)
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
  G.count:SetText(ns.Games.NAME[game] .. ": " .. (#board == 0 and "Noch niemand hat gespielt." or (#board == 1 and "1 Mitglied hat gespielt." or (#board .. " Mitglieder haben gespielt."))))
  G.empty:SetText(#board == 0 and ("Spiele eine Runde " .. ns.Games.NAME[game] .. " – deine Punkte erscheinen hier und bei den Gildenmitgliedern mit GuildHorizon.") or "")
  G.sync:SetText(SYNC_TEXT[ns.Games.SyncStatus()] or "")
end
