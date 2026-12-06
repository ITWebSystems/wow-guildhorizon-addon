-- Einlesen der aktuellen Gruppe/des aktuellen Raids in den Plan (ohne Oberflaeche, testbar).
-- Gelesen wird nur lokal (Name, Klasse, Gruppennummer); es wird nichts gesendet. API-Aufrufe sind defensiv (pcall), fehlende Funktionen
-- liefern einfach "keine Gruppe". UNVERIFIED im Forever-Client: GetRaidRosterInfo(i) -> name, rank, subgroup, level, class, fileName;
-- Fallback UnitName/UnitClass auf "player", "party1-4", "raid1-40".
local _, RC = ...
local S = {}
RC.Scan = S

local function stripRealm(name)
  if type(name) ~= "string" then return nil end
  name = string.gsub(name, "%-.*$", "")
  if name == "" then return nil end
  return name
end

local function safe(fn, ...)
  if type(fn) ~= "function" then return false end
  return pcall(fn, ...)
end

local function classToken(file)
  if type(file) == "string" then
    file = string.upper(file)
    if RC.CLASS_BY_ID[file] then return file end
  end
  return nil
end

local function unitInfo(unit)
  local okn, name = safe(UnitName, unit)
  name = okn and stripRealm(name) or nil
  if not name then return nil end
  local okc, _, file = safe(UnitClass, unit)
  local okl, lvl = safe(UnitLevel, unit)
  return name, classToken(okc and file or nil), okl and tonumber(lvl) or nil
end

-- Rueckgabe: members = { { name, class, group (nil = unbekannt), level } ... }, mode = "raid" | "party" | nil, skipped = Anzahl ohne bekannte Klasse
function S.Read()
  local members, skipped = {}, 0
  for i = 1, 40 do
    local ok, name, _, subgroup, level, _, file = safe(GetRaidRosterInfo, i)
    name = ok and stripRealm(name) or nil
    if name then
      local class = classToken(file)
      if not class then
        local _, c = unitInfo("raid" .. i)
        class = c
      end
      if class then
        members[#members + 1] = { name = name, class = class, group = tonumber(subgroup), level = tonumber(level) }
      else skipped = skipped + 1 end
    end
  end
  if #members + skipped > 0 then return members, "raid", skipped end
  -- Raid ueber Einheiten (falls GetRaidRosterInfo fehlt), sonst 5er-Gruppe
  for i = 1, 40 do
    local name, class, level = unitInfo("raid" .. i)
    if name then
      if class then members[#members + 1] = { name = name, class = class, level = level } else skipped = skipped + 1 end
    end
  end
  if #members + skipped > 0 then return members, "raid", skipped end
  for _, unit in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
    local name, class, level = unitInfo(unit)
    if name then
      if class then members[#members + 1] = { name = name, class = class, group = 1, level = level } else skipped = skipped + 1 end
    end
  end
  -- ein einzelner Spieler ist keine Gruppe
  if #members + skipped <= 1 then return {}, nil, 0 end
  return members, "party", skipped
end

-- Kleinste Plangroesse, die alle Mitglieder samt ihren Gruppennummern aufnimmt
function S.SizeFor(members)
  local maxGroup, n = 1, #members
  for _, m in ipairs(members) do if m.group and m.group > maxGroup then maxGroup = m.group end end
  local need = math.max(n, maxGroup * RC.GROUP_SIZE)
  for _, s in ipairs(RC.SIZES) do if s >= need then return s end end
  return RC.SIZES[#RC.SIZES]
end

-- Ersetzt die Plaetze des Plans durch die Mitglieder (Gruppe g -> Plaetze 5(g-1)+1..5g; ohne Gruppennummer: erster freier Platz).
-- Skillungen kommen aus dem Gedaechtnis des Planers (specs[name]), sonst offen. Rueckgabe: Anzahl eingesetzter Mitglieder.
function S.Apply(plan, members, specs)
  local P = RC.Planner
  plan.size = S.SizeFor(members)
  P.ClearAll(plan)
  local size, gs = plan.size, RC.GROUP_SIZE
  local used, placed, loose = {}, 0, {}
  for _, m in ipairs(members) do
    if m.group and m.group >= 1 and m.group * gs <= size then
      for i = (m.group - 1) * gs + 1, m.group * gs do
        if not used[i] then used[i] = true; m.slot = i; break end
      end
    end
    if not m.slot then loose[#loose + 1] = m end
  end
  for _, m in ipairs(loose) do
    for i = 1, size do if not used[i] then used[i] = true; m.slot = i; break end end
  end
  for _, m in ipairs(members) do
    if m.slot then
      local spec = specs and specs[m.name]
      if P.Set(plan, m.slot, m.class, m.name, spec) then placed = placed + 1 end
    end
  end
  return placed
end

function S.Run()
  local members, mode, skipped = S.Read()
  if #members == 0 then return false, 0, nil, skipped end
  local placed = S.Apply(RC.Plan(), members, RC.DB().specs)
  return true, placed, mode, skipped
end
