/*
	Author: Mallen

	Description:
		Provides the unit requested the default EOD status based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultEngineerLevel;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultEODStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default EOD status with no supplied UID")};

//get default EOD status
private _defaultEODStatus = macp_currentCampaignDataServer get "defaultEODStatus";

//set EOD status in data
macp_currentCampaignDataServer get "players" get _requestedUID set ["playerEODStatus", _defaultEODStatus];

saveProfileNamespace;
