-- Snake: reine Spiellogik ohne Oberflaeche (testbar). Raster 18 x 18, y = 0 ist oben.
-- Regeln: Schlange waechst beim Fressen; Selbstberuehrung beendet das Spiel. Mit wrap=true (Standard) kommt sie am
-- Rand auf der anderen Seite wieder herein, sonst ist die Wand tödlich.
-- Futter: normal (+1) immer genau eines; Sonderfutter erscheint nach dem Fressen zufaellig, hoechstens eines gleichzeitig, und
-- verschwindet nach einer Anzahl Schritten: selten/gruen +2, rar/blau +3, episch/lila +6.
-- Punkte = Wert x Stufe; die Schlange waechst um den Wert. Stufe = 1 + gefressen / 5, schneller je Stufe.
local _, ns = ...
local S = {}
ns.Snake = S

S.W, S.H = 18, 18
S.START_LEN = 3
S.EAT_PER_LEVEL = 5
S.SPECIAL_CHANCE = 35     -- % nach jedem normalen Futter

-- Futterarten. weight: Gewichtung beim Sonderfutter, ttl: Schritte bis es verschwindet
S.FOODS = {
  normal = { points = 1, color = { 0.86, 0.22, 0.22 }, name = "Normal" },
  green  = { points = 2, weight = 60, ttl = 50, color = { 0.12, 0.80, 0.16 }, name = "Selten",  icon = "INV_Misc_Gem_Emerald_02" },
  blue   = { points = 3, weight = 30, ttl = 40, color = { 0.00, 0.44, 0.87 }, name = "Rar",     icon = "INV_Misc_Gem_Sapphire_02" },
  purple = { points = 6, weight = 10, ttl = 28, color = { 0.64, 0.21, 0.93 }, name = "Episch",  icon = "INV_Misc_Gem_Amethyst_02" },
}
S.SPECIALS = { "green", "blue", "purple" }

local DIRS = { UP = { 0, -1 }, DOWN = { 0, 1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
S.DIRS = DIRS

-- Wartezeit zwischen zwei Schritten (s)
function S.Interval(level)
  return math.max(0.065, 0.20 * (0.92 ^ (level - 1)))
end

local function occupied(g, x, y)
  for _, c in ipairs(g.snake) do if c[1] == x and c[2] == y then return true end end
  for _, f in ipairs(g.foods) do if f.x == x and f.y == y then return true end end
  return false
end

-- zufaellige freie Zelle, nil wenn das Raster voll ist
local function freeCell(g)
  local free = {}
  for y = 0, S.H - 1 do
    for x = 0, S.W - 1 do
      if not occupied(g, x, y) then free[#free + 1] = { x, y } end
    end
  end
  if #free == 0 then return nil end
  return free[g.rng(#free)]
end

local function place(g, kind)
  local c = freeCell(g)
  if not c then return false end
  local def = S.FOODS[kind]
  g.foods[#g.foods + 1] = { x = c[1], y = c[2], kind = kind, ttl = def.ttl }
  return true
end

local function hasSpecial(g)
  for _, f in ipairs(g.foods) do if f.kind ~= "normal" then return true end end
  return false
end

local function pickSpecial(g)
  local total = 0
  for _, k in ipairs(S.SPECIALS) do total = total + S.FOODS[k].weight end
  local r = g.rng(total)
  for _, k in ipairs(S.SPECIALS) do
    r = r - S.FOODS[k].weight
    if r <= 0 then return k end
  end
  return S.SPECIALS[1]
end

-- opts: rng(n) -> Ganzzahl 1..n (Standard math.random), wrap (Standard true)
function S.New(opts)
  opts = opts or {}
  local g = { score = 0, eaten = 0, level = 1, over = false, acc = 0, grow = 0, foods = {}, queue = {}, ticks = 0, lastEat = nil }
  g.rng = opts.rng or function(n) return math.random(n) end
  g.wrap = opts.wrap ~= false
  local cx, cy = math.floor(S.W / 2), math.floor(S.H / 2)
  g.snake = {}
  for i = 0, S.START_LEN - 1 do g.snake[#g.snake + 1] = { cx - i, cy } end   -- Kopf zuerst, blickt nach rechts
  g.dir = "RIGHT"
  place(g, "normal")
  return g
end

function S.Length(g) return #g.snake end

-- Richtungswunsch vormerken (hoechstens 2); Umkehr auf der Stelle ist nicht erlaubt
function S.Turn(g, dir)
  if g.over or not DIRS[dir] then return false end
  local last = g.queue[#g.queue] or g.dir
  local a, b = DIRS[last], DIRS[dir]
  if a[1] + b[1] == 0 and a[2] + b[2] == 0 then return false end   -- gegenueber oder gleiche Richtung wird gleich behandelt
  if last == dir then return false end
  if #g.queue >= 2 then return false end
  g.queue[#g.queue + 1] = dir
  return true
end

local function die(g) g.over = true end

-- ein Schritt
function S.Tick(g)
  if g.over then return false end
  if #g.queue > 0 then g.dir = table.remove(g.queue, 1) end
  local d = DIRS[g.dir]
  local head = g.snake[1]
  local nx, ny = head[1] + d[1], head[2] + d[2]
  if nx < 0 or nx >= S.W or ny < 0 or ny >= S.H then
    if not g.wrap then die(g); return true end
    nx, ny = nx % S.W, ny % S.H
  end
  -- Selbstberuehrung; das Schwanzende zaehlt nicht, wenn es in diesem Schritt weicht
  local last = (g.grow > 0) and #g.snake or (#g.snake - 1)
  for i = 1, last do
    local c = g.snake[i]
    if c[1] == nx and c[2] == ny then die(g); return true end
  end
  table.insert(g.snake, 1, { nx, ny })
  g.ticks = g.ticks + 1
  -- Futter
  g.lastEat = nil
  for i = #g.foods, 1, -1 do
    local f = g.foods[i]
    if f.x == nx and f.y == ny then
      local def = S.FOODS[f.kind]
      table.remove(g.foods, i)
      g.score = g.score + def.points * g.level
      g.grow = g.grow + def.points
      g.eaten = g.eaten + 1
      g.level = 1 + math.floor(g.eaten / S.EAT_PER_LEVEL)
      g.lastEat = f.kind
      if f.kind == "normal" then
        if not place(g, "normal") then g.won = true; die(g) end
        if not g.over and not hasSpecial(g) and g.rng(100) <= S.SPECIAL_CHANCE then place(g, pickSpecial(g)) end
      end
    end
  end
  if g.grow > 0 then g.grow = g.grow - 1 else table.remove(g.snake) end
  -- Sonderfutter laeuft ab
  for i = #g.foods, 1, -1 do
    local f = g.foods[i]
    if f.ttl then
      f.ttl = f.ttl - 1
      if f.ttl <= 0 then table.remove(g.foods, i) end
    end
  end
  return true
end

-- Zeitschritt; true, wenn sich etwas geaendert hat
function S.Step(g, dt)
  if g.over then return false end
  g.acc = g.acc + (dt or 0)
  local interval, changed = S.Interval(g.level), false
  while g.acc >= interval and not g.over do
    g.acc = g.acc - interval
    changed = S.Tick(g) or changed
    interval = S.Interval(g.level)
  end
  return changed
end
