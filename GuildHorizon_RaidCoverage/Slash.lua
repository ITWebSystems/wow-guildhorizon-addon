-- /ghrc | /raidcoverage: Fenster ein-/ausblenden; "/ghrc reset" leert den Plan, "/ghrc scan" liest die aktuelle Gruppe/den Raid ein.
local _, RC = ...
if RC.blocked then return end

local function dispatch(msg)
  local cmd = string.lower(tostring(msg or "")):match("^%s*(%S*)")
  if cmd == "reset" or cmd == "leeren" then
    RC.Planner.ClearAll(RC.Plan())
    if RC.UI and RC.UI.Refresh then RC.UI.Refresh() end
    RC.say("Plan geleert.")
  elseif cmd == "scan" or cmd == "gruppe" then
    if RC.UI and RC.UI.ScanGroup then RC.UI.ScanGroup(true) end
  else
    RC.Toggle()
  end
end

local slash = SlashCmdList
if type(slash) == "table" then
  slash["GUILDHORIZONRC"] = function(msg)
    local ok, err = pcall(dispatch, msg)
    if not ok then RC.say("Fehler: " .. tostring(err)) end
  end
  SLASH_GUILDHORIZONRC1 = "/ghrc"
  SLASH_GUILDHORIZONRC2 = "/raidcoverage"
end
