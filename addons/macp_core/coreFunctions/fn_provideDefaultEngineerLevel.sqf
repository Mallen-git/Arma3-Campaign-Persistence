/*
	Author: Mallen

	Description:
		Provides the unit requested the default engineer level based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultEngineerLevel;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultEngineerLevel ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default engineer level with no supplied UID")};

//if player has no profile leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested default engineer level for player without a profile")};

//get default engineer level
private _defaultEngineerLevel = macp_currentCampaignDataServer get "defaultEngineerLevel";

//set engineer level in data
[["players", _requestedUID, "playerEngineerLevel"], _defaultEngineerLevel] call macp_core_fnc_recordDataChange;
