std = "lua51"
max_line_length = 140
exclude_files = { "tests/fixtures/*" }
globals = { "WoWForeverDB", "SlashCmdList", "SLASH_WOWFOREVER1", "SLASH_WOWFOREVER2" }
read_globals = {
  "CreateFrame", "print", "time", "GetTime", "GetServerTime", "UnitName", "UnitClass", "UnitLevel", "UnitFactionGroup",
  "UnitGUID", "GetRealmName", "GetBuildInfo", "IsInGuild", "GetGuildInfo", "GetNumGuildMembers", "GetGuildRosterInfo",
  "GuildRoster", "GetRealZoneText", "GetZoneText", "C_Map", "C_GuildInfo",
}
files["tests/"] = { std = "+busted", globals = { "unpack" }, ignore = { "211", "212", "213" } }
