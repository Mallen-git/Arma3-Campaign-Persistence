/*
	Author: Mallen

	Description:
		Resets the player's saved medical status to healthy defaults on the server

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultMedicalStatus;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultMedicalStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default medical status with no supplied UID")};

private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested default medical status for UID with no player profile")};

//reset medical status to healthy default in data
[["players", _requestedUID, "medicalStatus"], ""] call macp_core_fnc_recordDataChange;

