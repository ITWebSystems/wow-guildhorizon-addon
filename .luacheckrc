std = "lua51"
max_line_length = 120
exclude_files = { "tests/fixtures/*" }
globals = { "WoWForeverDB", "WoWForeverProbe", "SlashCmdList", "SLASH_WFPROBE1" }
read_globals = {
  "CreateFrame", "print", "UnitName", "UnitClass", "UnitLevel", "UnitFactionGroup",
  "UnitGUID", "GetRealmName", "GetBuildInfo", "GetServerTime", "IsInGuild",
  "GetGuildInfo", "C_Map", "C_GuildInfo", "C_AddOns",
}
files["tests/"] = { std = "+busted", globals = { "os", "loadfile" } }
