/*
	Author: Mallen

	Description:
		Resets the player's saved ration values to defaults on the server

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultRationValues;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultRationValues ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default ration values with no supplied UID")};

private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested default ration values for UID with no player profile")};

//reset ration values to default in data
_allPlayerProfiles get _requestedUID set ["rationValues", [0, 0]];

[["players", _requestedUID, "rationValues"], [0, 0]] call macp_core_fnc_recordDataChange;
