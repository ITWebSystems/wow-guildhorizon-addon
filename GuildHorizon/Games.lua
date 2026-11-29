-- Spiele: Bestwerte und Gilden-Bestenliste. Gespeichert in GuildHorizonDB.games (nicht im Snapshot, geht nicht zum Companion).
-- Austausch zwischen Gilden-Addons ueber Addon-Nachrichten im Gildenkanal (Praefix GHGAMES), nur Name, Punkte, Zeilen/Laenge, Stufe.
-- Spiele: "tetris" (Nachricht T1|Punkte|Zeilen|Stufe, Liste d.board) und "snake" (S1|Punkte|Laenge|Stufe, Liste d.board_snake).
-- Die Addon-Nachrichten-API ist im Forever-Client UNVERIFIED (siehe docs/api-compatibility.md); ohne sie zeigt die Liste
-- nur die eigenen Werte. Fremde Werte sind nicht pruefbar (jeder Spieler meldet sich selbst).
local _, ns = ...
local G = {}
ns.Games = G

G.PREFIX = "GHGAMES"
G.MAX_SCORE = 99999999
G.MAX_BOARD = 200            -- hoechstens so viele fremde Eintraege merken
G.REQ_MIN = 120              -- s zwischen zwei eigenen Anfragen
G.REPLY_MIN = 60             -- s zwischen zwei Antworten auf Anfragen anderer
G.HELLO_DELAY = 20           -- s nach Aktivierung: eigene Bestleistung melden und Liste anfragen

G.GAMES = { "tetris", "snake" }
G.TAG = { tetris = "T1", snake = "S1" }
G.BOARD_KEY = { tetris = "board", snake = "board_snake" }
G.NAME = { tetris = "Tetris", snake = "Snake" }
G.EXTRA = { tetris = "Zeilen", snake = "Länge" }

local state = { registered = false, lastReq = -1000, lastReply = -1000, sent = 0, received = 0 }
G.diag = state

function G.Data()
  local db = GuildHorizonDB
  if type(db) ~= "table" then return nil end
  if type(db.games) ~= "table" then db.games = {} end
  local d = db.games
  if type(d.tetris) ~= "table" then d.tetris = { best = 0, lines = 0, level = 0, plays = 0, at = 0 } end
  if type(d.snake) ~= "table" then d.snake = { best = 0, lines = 0, level = 0, plays = 0, at = 0 } end
  if type(d.board) ~= "table" then d.board = {} end
  if type(d.board_snake) ~= "table" then d.board_snake = {} end
  local me = ns.MyName()
  if me then   -- eigene Nachricht kam zurueck (Echo) oder frueher unter anderem Namen
    if d.board[me] then d.board[me] = nil end
    if d.board_snake[me] then d.board_snake[me] = nil end
  end
  return d
end

function G.Me()
  return ns.MyName()
end

function G.SyncOn()
  local s = GuildHorizonDB and GuildHorizonDB.settings
  return not (s and s.sync == false)
end

local function senderFn()
  local f = ns.api("C_ChatInfo.SendAddonMessage")
  if type(f) == "function" then return f end
  f = ns.api("SendAddonMessage")
  if type(f) == "function" then return f end
  return nil
end

function G.CanSync() return senderFn() ~= nil end

-- Status fuer die Anzeige: "ok" | "off" | "noguild" | "noapi"
function G.SyncStatus()
  if not G.SyncOn() then return "off" end
  if not ns.Active() then return "noguild" end
  if not G.CanSync() then return "noapi" end
  return "ok"
end

function G.Register()
  if state.registered then return true end
  local reg = ns.api("C_ChatInfo.RegisterAddonMessagePrefix") or ns.api("RegisterAddonMessagePrefix")
  if type(reg) == "function" then
    local ok = pcall(reg, G.PREFIX)
    state.registered = ok and true or false
  end
  return state.registered
end

local function send(msg)
  if not (G.SyncOn() and ns.Active()) then return false end
  local fn = senderFn()
  if not fn then return false end
  G.Register()
  local ok = pcall(fn, G.PREFIX, msg, "GUILD")
  if ok then state.sent = state.sent + 1 end
  return ok
end

-- game nil: alle Spiele mit Bestwert melden
function G.Broadcast(game)
  local d = G.Data()
  if not d then return false end
  local any = false
  for _, k in ipairs(G.GAMES) do
    local t = d[k]
    if (game == nil or game == k) and t.best > 0 then
      if send(string.format("%s|%d|%d|%d", G.TAG[k], t.best, t.lines, t.level)) then any = true end
    end
  end
  return any
end

function G.Request()
  local now = ns.now()
  if now - state.lastReq < G.REQ_MIN then return false end
  state.lastReq = now
  return send("REQ")
end

-- Ein Spiel ist zu Ende. Rueckgabe: neue Bestleistung (bool). game: "tetris" (Standard) oder "snake"; lines = Zeilen bzw. Laenge
function G.Submit(score, lines, level, game)
  local d = G.Data()
  game = game or "tetris"
  if not d or not d[game] or not ns.Active() then return false end   -- ohne Gilde nichts speichern
  score = ns.int_in(score, 0, G.MAX_SCORE) or 0
  lines = ns.int_in(lines, 0, 100000) or 0
  level = ns.int_in(level, 0, 99) or 0
  local t = d[game]
  t.plays = (t.plays or 0) + 1
  t.last = score
  local best = false
  if score > (t.best or 0) then
    t.best, t.lines, t.level, t.at = score, lines, level, ns.now()
    best = true
    G.Broadcast(game)
  end
  return best
end

local function plainName(sender)
  if type(sender) ~= "string" then return nil end
  local n = string.match(sender, "^([^%-]+)") or sender
  return ns.str(n, 48)
end

-- CHAT_MSG_ADDON: prefix, text, channel, sender
function G.OnAddon(prefix, msg, channel, sender)
  if prefix ~= G.PREFIX or type(msg) ~= "string" or not G.SyncOn() then return end
  if channel ~= "GUILD" then return end
  local name = plainName(sender)
  if not name or name == G.Me() then return end
  local d = G.Data()
  if not d then return end
  if msg == "REQ" then
    local now = ns.now()
    if now - state.lastReply >= G.REPLY_MIN then state.lastReply = now; G.Broadcast() end
    return
  end
  local tag, s, l, v = string.match(msg, "^(%u%d)|(%d+)|(%d+)|(%d+)$")
  local game
  for _, k in ipairs(G.GAMES) do if G.TAG[k] == tag then game = k end end
  if not game then return end
  s, l, v = ns.int_in(tonumber(s), 1, G.MAX_SCORE), ns.int_in(tonumber(l), 0, 100000), ns.int_in(tonumber(v), 0, 99)
  if not (s and l and v) then return end
  state.received = state.received + 1
  local board = d[G.BOARD_KEY[game]]
  local e = board[name]
  if not e and ns.count(board) >= G.MAX_BOARD then return end
  board[name] = { score = s, lines = l, level = v, at = ns.now() }
end

-- Sortierte Bestenliste inklusive eigenem Eintrag: { name, score, lines, level, at, me }
function G.Board(game)
  local d = G.Data()
  game = game or "tetris"
  local out = {}
  if not d or not ns.Active() then return out end
  local me = G.Me()
  for name, e in pairs(d[G.BOARD_KEY[game]]) do
    if name ~= me and type(e) == "table" and type(e.score) == "number" then
      out[#out + 1] = { name = name, score = e.score, lines = e.lines or 0, level = e.level or 0, at = e.at or 0 }
    end
  end
  local mine = d[game]
  if mine.best > 0 then
    out[#out + 1] = { name = me or "Du", score = mine.best, lines = mine.lines, level = mine.level, at = mine.at or 0, me = true }
  end
  table.sort(out, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.name < b.name
  end)
  return out
end

-- vom Ticker (1 s) aufgerufen, solange das Addon aktiv ist
function G.Tick(now)
  if state.helloAt and now >= state.helloAt then
    state.helloAt = nil
    G.Broadcast()
    G.Request()
  end
end

function G.OnActivate()
  state.helloAt = ns.now() + G.HELLO_DELAY
  G.Register()
end
