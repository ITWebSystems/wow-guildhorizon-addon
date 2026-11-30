-- Planer-Logik ohne Oberflaeche (testbar): Plan, Gruppen, Abdeckung von Buffs/Debuffs/Hilfen.
-- Plan: { size = 5|10|20|40, slots = { [i] = { class = "DRUID", name = "Name" | nil, spec = "feral_dps" | nil } } }, Platz i gehoert
-- zur Gruppe ceil(i / 5). Status eines Effekts: ok | maybe (Klasse da, Skillung unbekannt) | full (Anbieter da, aber alle Plaetze des
-- Pools belegt, z. B. zu wenige Paladine fuer noch einen Segen) | missing.
local _, RC = ...

local P = {}
RC.Planner = P

function P.GroupOf(i) return math.floor((i - 1) / RC.GROUP_SIZE) + 1 end
function P.Groups(size) return math.max(1, math.floor(size / RC.GROUP_SIZE)) end

function P.ValidSize(n)
  for _, s in ipairs(RC.SIZES) do if s == n then return n end end
  return 40
end

function P.New(size) return { size = P.ValidSize(size), slots = {} } end

-- Plan aus gespeicherten Daten (defensiv: unbekannte Klassen/Skillungen werden verworfen)
function P.Sanitize(plan)
  local out = P.New(type(plan) == "table" and plan.size or 40)
  if type(plan) ~= "table" or type(plan.slots) ~= "table" then return out end
  for i = 1, 40 do
    local s = plan.slots[i]
    if type(s) == "table" and RC.CLASS_BY_ID[s.class] then
      local e = { class = s.class }
      if type(s.name) == "string" and s.name ~= "" then e.name = string.sub(s.name, 1, 48) end
      if type(s.spec) == "string" and RC.SPEC_BY_ID[s.class][s.spec] then e.spec = s.spec end
      out.slots[i] = e
    end
  end
  return out
end

function P.Set(plan, i, class, name, spec)
  if type(i) ~= "number" or i < 1 or i > 40 or not RC.CLASS_BY_ID[class] then return false end
  if name then   -- ein Mitglied steht nur an einem Platz
    for k, s in pairs(plan.slots) do if s.name == name and k ~= i then plan.slots[k] = nil end end
  end
  if spec and not RC.SPEC_BY_ID[class][spec] then spec = nil end
  plan.slots[i] = { class = class, name = name, spec = spec }
  return true
end

function P.Clear(plan, i) plan.slots[i] = nil end
function P.ClearAll(plan) plan.slots = {} end

function P.SlotOf(plan, name)
  for i, s in pairs(plan.slots) do if s.name == name then return i end end
  return nil
end

function P.RoleOf(slot)
  local sp = slot and slot.spec and RC.SPEC_BY_ID[slot.class][slot.spec]
  return sp and sp.role or nil
end

-- Anbieter: "yes" (Klasse und Skillung passen), "maybe" (Klasse passt, Skillung fehlt), nil
local function provides(slot, from)
  local maybe = false
  for _, p in ipairs(from) do
    if slot.class == p.class then
      if not p.specs then return "yes" end
      if not slot.spec then maybe = true
      else for _, sp in ipairs(p.specs) do if sp == slot.spec then return "yes" end end end
    end
  end
  return maybe and "maybe" or nil
end

-- Bewertung einer Menge von Plaetzen (alle oder eine Gruppe): id -> { status, yes, maybe, classes = { TOKEN = n } }
local function evaluateSet(slots)
  local res, cap = {}, {}
  for _, pool in pairs(RC.POOLS) do cap[pool.class] = 0 end
  for _, s in ipairs(slots) do if cap[s.class] ~= nil then cap[s.class] = cap[s.class] + 1 end end
  local left = {}
  for id, pool in pairs(RC.POOLS) do left[id] = cap[pool.class] end
  for _, e in ipairs(RC.EFFECTS) do
    local yes, maybe, classes = 0, 0, {}
    for _, s in ipairs(slots) do
      local r = provides(s, e.from)
      if r == "yes" then yes = yes + 1; classes[s.class] = (classes[s.class] or 0) + 1
      elseif r == "maybe" then maybe = maybe + 1; classes[s.class] = (classes[s.class] or 0) + 1 end
    end
    local status
    if e.pool then
      if (yes > 0 or maybe > 0) and left[e.pool] > 0 then
        left[e.pool] = left[e.pool] - 1
        status = yes > 0 and "ok" or "maybe"
      elseif yes > 0 or maybe > 0 then status = "full"
      else status = "missing" end
    else
      status = yes > 0 and "ok" or (maybe > 0 and "maybe" or "missing")
    end
    res[e.id] = { status = status, yes = yes, maybe = maybe, classes = classes }
  end
  return res
end

local WEIGHT = { ok = 1, maybe = 0.5, partial = 0.5, full = 0, missing = 0, empty = 0 }

-- Gesamtbewertung. Rueckgabe:
--   total, classes{TOKEN=n}, roles{tank,heal,dps,unknown}, groups[g]={ total, roles }, effects[id]={ status, groups[g]=status (nur Gruppen-Buffs) },
--   score (0..100, nur Pflicht-Effekte), missing = { Effekte (Pflicht, nicht ok) }
function P.Evaluate(plan)
  local size = P.ValidSize(plan.size)
  local ng = P.Groups(size)
  local R = { size = size, ngroups = ng, total = 0, classes = {}, roles = { tank = 0, heal = 0, dps = 0, unknown = 0 }, groups = {}, effects = {}, missing = {}, all = {} }
  local perGroup = {}
  for g = 1, ng do R.groups[g] = { total = 0, roles = { tank = 0, heal = 0, dps = 0, unknown = 0 } }; perGroup[g] = {} end
  for i = 1, size do
    local s = plan.slots[i]
    if s then
      local g = P.GroupOf(i)
      R.total = R.total + 1
      R.classes[s.class] = (R.classes[s.class] or 0) + 1
      local role = P.RoleOf(s) or "unknown"
      R.roles[role] = R.roles[role] + 1
      R.groups[g].total = R.groups[g].total + 1
      R.groups[g].roles[role] = R.groups[g].roles[role] + 1
      R.all[#R.all + 1] = s
      perGroup[g][#perGroup[g] + 1] = s
    end
  end
  local whole = evaluateSet(R.all)
  local grp = {}
  for g = 1, ng do if #perGroup[g] > 0 then grp[g] = evaluateSet(perGroup[g]) end end
  local sum, n = 0, 0
  for _, e in ipairs(RC.EFFECTS) do
    local entry
    if e.cat == "group" then
      local statuses, okN, anyOk, anyBad, occupied = {}, 0, false, false, 0
      for g = 1, ng do
        local r = grp[g] and grp[g][e.id]
        if r then
          occupied = occupied + 1
          statuses[g] = r.status
          if r.status == "ok" or r.status == "maybe" then anyOk = true else anyBad = true end
          if r.status == "ok" then okN = okN + 1 end
        end
      end
      local overall
      if occupied == 0 then overall = "empty"
      elseif not anyBad then overall = (okN == occupied) and "ok" or "maybe"
      elseif anyOk then overall = "partial"
      else overall = "missing" end
      entry = { status = overall, groups = statuses, occupied = occupied, okGroups = okN }
    else
      local r = whole[e.id]
      entry = { status = r.status, classes = r.classes }
    end
    entry.def = e
    R.effects[e.id] = entry
    if e.core then
      n = n + 1
      sum = sum + (WEIGHT[entry.status] or 0)
      if entry.status ~= "ok" then R.missing[#R.missing + 1] = e end
    end
  end
  R.score = (R.total > 0 and n > 0) and math.floor(sum / n * 100 + 0.5) or 0
  return R
end

-- "Druide (Wilder Kampf)", "Druide oder Magier": wer den Effekt liefern kann
function P.ProviderText(e)
  local parts = {}
  for _, p in ipairs(e.from) do
    local c = RC.CLASS_BY_ID[p.class]
    local t = c and c.name or p.class
    if p.specs then
      local names = {}
      for _, sid in ipairs(p.specs) do
        local sp = RC.SPEC_BY_ID[p.class][sid]
        if sp then names[#names + 1] = sp.name end
      end
      t = t .. " (" .. table.concat(names, "/") .. ")"
    end
    parts[#parts + 1] = t
  end
  return table.concat(parts, " oder ")
end

-- Rollen-Richtwert fuer die Gruppengroesse
function P.RoleHint(size) return RC.ROLE_HINT[P.ValidSize(size)] end
