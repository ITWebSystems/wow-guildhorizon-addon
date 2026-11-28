-- Spiele: Bestwerte und Gilden-Bestenliste. Gespeichert in GuildHorizonDB.games (nicht im Snapshot, geht nicht zum Companion).
-- Austausch zwischen Gilden-Addons ueber Addon-Nachrichten im Gildenkanal (Praefix GHGAMES), nur Name, Punkte, Zeilen, Stufe.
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

local state = { registered = false, lastReq = -1000, lastReply = -1000, sent = 0, received = 0 }
G.diag = state

function G.Data()
  local db = GuildHorizonDB
  if type(db) ~= "table" then return nil end
  if type(db.games) ~= "table" then db.games = {} end
  local d = db.games
  if type(d.tetris) ~= "table" then d.tetris = { best = 0, lines = 0, level = 0, plays = 0, at = 0 } end
  if type(d.board) ~= "table" then d.board = {} end
  local me = ns.MyName()
  if me and d.board[me] then d.board[me] = nil end   -- eigene Nachricht kam zurueck (Echo) oder frueher unter anderem Namen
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

function G.Broadcast()
  local d = G.Data()
  if not d or d.tetris.best <= 0 then return false end
  local t = d.tetris
  return send(string.format("T1|%d|%d|%d", t.best, t.lines, t.level))
end

function G.Request()
  local now = ns.now()
  if now - state.lastReq < G.REQ_MIN then return false end
  state.lastReq = now
  return send("REQ")
end

-- Ein Spiel ist zu Ende. Rueckgabe: neue Bestleistung (bool)
function G.Submit(score, lines, level)
  local d = G.Data()
  if not d or not ns.Active() then return false end   -- ohne Gilde nichts speichern
  score = ns.int_in(score, 0, G.MAX_SCORE) or 0
  lines = ns.int_in(lines, 0, 100000) or 0
  level = ns.int_in(level, 0, 99) or 0
  local t = d.tetris
  t.plays = (t.plays or 0) + 1
  t.last = score
  local best = false
  if score > (t.best or 0) then
    t.best, t.lines, t.level, t.at = score, lines, level, ns.now()
    best = true
    G.Broadcast()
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
  local s, l, v = string.match(msg, "^T1|(%d+)|(%d+)|(%d+)$")
  s, l, v = ns.int_in(tonumber(s), 1, G.MAX_SCORE), ns.int_in(tonumber(l), 0, 100000), ns.int_in(tonumber(v), 0, 99)
  if not (s and l and v) then return end
  state.received = state.received + 1
  local e = d.board[name]
  if not e and ns.count(d.board) >= G.MAX_BOARD then return end
  d.board[name] = { score = s, lines = l, level = v, at = ns.now() }
end

-- Sortierte Bestenliste inklusive eigenem Eintrag: { name, score, lines, level, at, me }
function G.Board()
  local d = G.Data()
  local out = {}
  if not d or not ns.Active() then return out end
  local me = G.Me()
  for name, e in pairs(d.board) do
    if name ~= me and type(e) == "table" and type(e.score) == "number" then
      out[#out + 1] = { name = name, score = e.score, lines = e.lines or 0, level = e.level or 0, at = e.at or 0 }
    end
  end
  if d.tetris.best > 0 then
    out[#out + 1] = { name = me or "Du", score = d.tetris.best, lines = d.tetris.lines, level = d.tetris.level, at = d.tetris.at or 0, me = true }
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
