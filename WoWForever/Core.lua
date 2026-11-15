-- WoWForever Core (Phase 0 Probe): Events + Slash-Befehl.
local ADDON_NAME, ns = ...
ns = ns or WoWForeverProbe

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")

local function snapshot()
  WoWForeverDB = WoWForeverDB or {}
  local ok, data = pcall(ns.Collect, _G)
  if ok then
    WoWForeverDB.probe = data
  else
    WoWForeverDB.probe_error = tostring(data)
  end
end

frame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
    WoWForeverDB = WoWForeverDB or {}
    WoWForeverDB.db_version = 0
  elseif event == "PLAYER_LOGIN" or event == "PLAYER_LOGOUT" then
    snapshot()
  end
end)

SLASH_WFPROBE1 = "/wfprobe"
SlashCmdList["WFPROBE"] = function()
  snapshot()
  print("|cff33ff99WoWForever Probe|r: Snapshot im Speicher. /reload schreibt WoWForever.lua.")
end
