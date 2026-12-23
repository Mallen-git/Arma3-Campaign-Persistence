[
	"macp_autoSaveTime", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"TIME", // setting type
	["Auto save Interval", "How often is the campaign data saved and sent to players?"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[5, 300, 30], // data for this setting: [min, max, default, number of shown trailing decimals]
	true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
	{},
	true
] call CBA_fnc_addSetting;

[
	"macp_saveChoice", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"LIST", // setting type
	["Who saves Campaign Data?", "Which players in a multiplayer scenario save the campaign data to their profiles?"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[[1,2,3],["Admin Only", "Admin + UIDs", "All Players"],0], // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_saveUIDs", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"EDITBOX", // setting type
	["UIDs of players to save", 'Which UIDs should save the campaign data for the current mission, formatted as: ["76561198000000000","76561198000000001"]'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	"[]", // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_setEngineerLevel", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Set ACE engineer level?", 'Should players engineering levels be set, overriding unit defaults?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
[
	"macp_setDefaultEngineerLevel", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Reset ACE engineer level on death?", 'Should players engineering levels be set to default on death?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_setMedicalLevel", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Set ACE medic level?", 'Should players medical levels be set, overriding unit defaults?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
[
	"macp_setDefaultMedicalLevel", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Reset ACE medic level on death?", 'Should players medic levels be set to default on death?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_setEOD", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Set EOD Specialist?", 'Should players EOD specialist status be set, overriding unit defaults?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
[
	"macp_setDefaultEOD", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Reset EOD Specialist status on death?", 'Should players EOD specialist status be set to default on death?'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_saveMedicalStatus", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Save ACE medical status?", 'Should players current wounds, patched wounds, and general medical status be saved between missions'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	false, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_saveRationStatus", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Save ACE thirst and hunger values?", 'Should players current hunger and thirst values be saved between missions'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	false, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_defaultKit", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"CHECKBOX", // setting type
	["Recieve default kit?", 'Should players recieve the default kit when they respawn or are new to the campaign? if not, kit will default to whatever was set for the unit in the editor'],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	true, // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_personalGarageLimit", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"SLIDER", // setting type
	["Personal Garage Vehicle Limit", "Maximum number of vehicles a player can store in their Personal Garage (0 = Unlimited)"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[0, 100, 0, 0], // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_sharedGarageLimit", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"SLIDER", // setting type
	["Shared Garage Vehicle Limit", "Maximum number of vehicles that can be stored in the Shared Garage (0 = Unlimited)"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[0, 200, 0, 0], // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_garageStoreRange", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"SLIDER", // setting type
	["Garage Store Range (m)", "Maximum distance (in meters) from a vehicle to store it in a garage"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[5, 50, 15, 0], // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;

[
	"macp_garagePlaceRange", // Internal setting name, should always contain a tag! This will be the global variable which takes the value of the setting.
	"SLIDER", // setting type
	["Garage Placement Range (m)", "Maximum distance (in meters) from the player to place a ghost vehicle when retrieving from a garage"],
	"MACP - Campaign Persistence", // Pretty name of the category where the setting can be found. Can be stringtable entry.
	[10, 100, 35, 0], // data for this setting: [min, max, default, number of shown trailing decimals]
	true // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
] call CBA_fnc_addSetting;
