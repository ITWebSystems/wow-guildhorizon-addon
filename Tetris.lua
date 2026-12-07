-- Tetris: reine Spiellogik ohne Oberflaeche (testbar). Brett 10 x 20, y = 0 ist oben.
-- Klassische Regeln: 7 Steine (7er-Beutel), Vorschau der naechsten 3 Steine (T.Next), Schwerkraft je Stufe, Stufe +1 je 10 Zeilen,
-- Punkte 40/100/300/1200 x (Stufe+1), Schnell-Fall +1 je Zeile, Sofort-Fall (Leertaste) +2 je Zeile.
local _, ns = ...
local T = {}
ns.Tetris = T

T.W, T.H = 10, 20
T.KINDS = { "I", "O", "T", "S", "Z", "J", "L" }
T.LINE_POINTS = { 40, 100, 300, 1200 }

-- Grundform je Stein (Zeile fuer Zeile, '#' = Zelle); alle weiteren Drehungen entstehen durch Rotation im n x n Feld
local BASE = {
  I = { n = 4, rows = { "....", "####", "....", "...." } },
  O = { n = 2, rows = { "##", "##" } },
  T = { n = 3, rows = { ".#.", "###", "..." } },
  S = { n = 3, rows = { ".##", "##.", "..." } },
  Z = { n = 3, rows = { "##.", ".##", "..." } },
  J = { n = 3, rows = { "#..", "###", "..." } },
  L = { n = 3, rows = { "..#", "###", "..." } },
}

-- SHAPES[kind][rot] = { {x, y}, ... } (rot 1..4, im Uhrzeigersinn)
local SHAPES = {}
for kind, b in pairs(BASE) do
  local cells = {}
  for y = 0, b.n - 1 do
    for x = 0, b.n - 1 do
      if string.sub(b.rows[y + 1], x + 1, x + 1) == "#" then cells[#cells + 1] = { x, y } end
    end
  end
  SHAPES[kind] = { cells }
  for r = 2, 4 do
    local prev, nxt = SHAPES[kind][r - 1], {}
    for i, c in ipairs(prev) do nxt[i] = { b.n - 1 - c[2], c[1] } end   -- 90 Grad im Uhrzeigersinn
    SHAPES[kind][r] = nxt
  end
end
T.SHAPES = SHAPES

-- Klassische Farben (r, g, b)
T.COLORS = {
  I = { 0.00, 0.82, 0.88 }, O = { 0.98, 0.82, 0.10 }, T = { 0.66, 0.28, 0.86 }, S = { 0.25, 0.80, 0.30 },
  Z = { 0.90, 0.22, 0.22 }, J = { 0.20, 0.38, 0.92 }, L = { 0.98, 0.55, 0.10 },
}
T.INDEX = { I = 1, O = 2, T = 3, S = 4, Z = 5, J = 6, L = 7 }

-- Wartezeit zwischen zwei Schwerkraft-Schritten (s)
function T.Interval(level)
  return math.max(0.06, 0.8 * (0.85 ^ level))
end

local function newBag(g)
  local bag = {}
  for i, k in ipairs(T.KINDS) do bag[i] = k end
  for i = #bag, 2, -1 do
    local j = g.rng(i)
    bag[i], bag[j] = bag[j], bag[i]
  end
  g.bag = bag
end

local function draw(g)
  if not g.bag or #g.bag == 0 then newBag(g) end
  return table.remove(g.bag)
end

local function collides(g, kind, rot, px, py)
  for _, c in ipairs(SHAPES[kind][rot]) do
    local x, y = px + c[1], py + c[2]
    if x < 0 or x >= T.W or y >= T.H then return true end
    if y >= 0 and g.board[y][x] ~= 0 then return true end
  end
  return false
end

T.PREVIEW = 3

-- Warteschlange der kommenden Steine (g.queue), immer mindestens PREVIEW Eintraege
local function fill(g)
  g.queue = g.queue or {}
  while #g.queue < T.PREVIEW do g.queue[#g.queue + 1] = draw(g) end
end

-- die naechsten n Steine (Standard: PREVIEW), ohne sie zu verbrauchen
function T.Next(g, n)
  fill(g)
  local out = {}
  for i = 1, math.min(n or T.PREVIEW, #g.queue) do out[i] = g.queue[i] end
  return out
end

local function spawn(g)
  fill(g)
  local kind = table.remove(g.queue, 1)
  fill(g)
  g.nextKind = g.queue[1]
  local n = BASE[kind].n
  g.cur = { kind = kind, rot = 1, x = math.floor((T.W - n) / 2), y = (kind == "I") and -1 or 0 }
  if collides(g, kind, 1, g.cur.x, g.cur.y) then g.over = true end
end

-- opts: rng(n) -> Ganzzahl 1..n (Standard: math.random), level (Startstufe 0..15)
function T.New(opts)
  opts = opts or {}
  local g = { board = {}, score = 0, lines = 0, over = false, acc = 0, pieces = 0 }
  g.rng = opts.rng or function(n) return math.random(n) end
  g.startLevel = math.max(0, math.min(15, math.floor(opts.level or 0)))
  g.level = g.startLevel
  for y = 0, T.H - 1 do
    g.board[y] = {}
    for x = 0, T.W - 1 do g.board[y][x] = 0 end
  end
  spawn(g)
  return g
end

-- absolute Zellen eines Steins
function T.Cells(piece, px, py)
  local out = {}
  for i, c in ipairs(SHAPES[piece.kind][piece.rot]) do out[i] = { (px or piece.x) + c[1], (py or piece.y) + c[2] } end
  return out
end

-- y-Position, auf der der aktuelle Stein landen wuerde
function T.GhostY(g)
  local y = g.cur.y
  while not collides(g, g.cur.kind, g.cur.rot, g.cur.x, y + 1) do y = y + 1 end
  return y
end

local function lock(g)
  local idx = T.INDEX[g.cur.kind]
  for _, c in ipairs(T.Cells(g.cur)) do
    if c[2] >= 0 then g.board[c[2]][c[1]] = idx end
  end
  g.pieces = g.pieces + 1
  -- volle Zeilen entfernen
  local cleared = 0
  local y = T.H - 1
  while y >= 0 do
    local full = true
    for x = 0, T.W - 1 do if g.board[y][x] == 0 then full = false; break end end
    if full then
      cleared = cleared + 1
      for yy = y, 1, -1 do g.board[yy] = g.board[yy - 1] end
      g.board[0] = {}
      for x = 0, T.W - 1 do g.board[0][x] = 0 end
    else
      y = y - 1
    end
  end
  if cleared > 0 then
    g.score = g.score + T.LINE_POINTS[cleared] * (g.level + 1)
    g.lines = g.lines + cleared
    g.level = math.max(g.startLevel, math.floor(g.lines / 10))
  end
  g.lastCleared = cleared
  g.acc = 0
  spawn(g)
  return cleared
end

function T.Move(g, dx)
  if g.over then return false end
  if collides(g, g.cur.kind, g.cur.rot, g.cur.x + dx, g.cur.y) then return false end
  g.cur.x = g.cur.x + dx
  return true
end

-- dir = 1 im Uhrzeigersinn, -1 dagegen; einfache seitliche Ausweichversuche an Waenden und Steinen
function T.Rotate(g, dir)
  if g.over then return false end
  local rot = ((g.cur.rot - 1 + (dir or 1)) % 4) + 1
  for _, kick in ipairs({ 0, -1, 1, -2, 2 }) do
    if not collides(g, g.cur.kind, rot, g.cur.x + kick, g.cur.y) then
      g.cur.rot, g.cur.x = rot, g.cur.x + kick
      return true
    end
  end
  return false
end

-- Pfeil runter: eine Zeile (+1 Punkt) oder Stein setzen
function T.SoftDrop(g)
  if g.over then return false end
  if collides(g, g.cur.kind, g.cur.rot, g.cur.x, g.cur.y + 1) then lock(g); return true end
  g.cur.y = g.cur.y + 1
  g.score = g.score + 1
  g.acc = 0
  return true
end

-- Leertaste: Stein faellt sofort (+2 je Zeile) und wird gesetzt
function T.HardDrop(g)
  if g.over then return false end
  local gy = T.GhostY(g)
  g.score = g.score + 2 * (gy - g.cur.y)
  g.cur.y = gy
  lock(g)
  return true
end

-- Schwerkraft; true, wenn sich etwas geaendert hat
function T.Step(g, dt)
  if g.over then return false end
  g.acc = g.acc + (dt or 0)
  local interval, changed = T.Interval(g.level), false
  while g.acc >= interval and not g.over do
    g.acc = g.acc - interval
    changed = true
    if collides(g, g.cur.kind, g.cur.rot, g.cur.x, g.cur.y + 1) then lock(g) else g.cur.y = g.cur.y + 1 end
  end
  return changed
end
