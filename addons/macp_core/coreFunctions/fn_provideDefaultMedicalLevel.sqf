/*
	Author: Mallen

	Description:
		Provides the unit requested the default medical level based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultMedicalLevel;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultMedicalLevel ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default medical level with no supplied UID")};

//get default medical level
private _defaultMedicalLevel = macp_currentCampaignDataServer get "defaultMedicalLevel";

//set medical level in data
macp_currentCampaignDataServer get "players" get _requestedUID set ["playerMedicalLevel", _defaultMedicalLevel];

saveProfileNamespace;
