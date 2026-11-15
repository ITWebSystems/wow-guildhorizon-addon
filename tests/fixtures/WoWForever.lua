-- BEISPIEL-FIXTURE (synthetisch, NICHT aus echtem Client). Struktur entspricht der
-- erwarteten SavedVariables-Ausgabe der Probe 0.0.1; Werte erfunden.
WoWForeverDB = {
	["db_version"] = 0,
	["probe"] = {
		["probe_schema"] = 0,
		["addon_version"] = "0.0.1",
		["captured_at_epoch"] = 1763197200,
		["verified"] = false,
		["client"] = {
			["version"] = "1.60.1",
			["interface"] = 16001,
		},
		["character"] = {
			["name"] = "Thorgar",
			["realm"] = "Example-Realm",
			["class_token"] = "WARRIOR",
			["level"] = 60,
			["faction"] = "Alliance",
			["in_guild"] = true,
			["guild_name"] = "Wöchentliche \"Gilde\"\n",
			["verified"] = false,
		},
		["position"] = {
			["map_id"] = 1453,
			["x"] = 0.52,
			["y"] = 0.68,
			["verified"] = false,
		},
		["api_present"] = {
			["UnitName"] = true,
			["C_Map.GetBestMapForUnit"] = true,
			["GetGuildRosterInfo"] = false,
		},
	},
}
