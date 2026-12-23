/*
	Author: Mallen

	Description:
		Unregisters a client from receiving live updates when they close the Garage GUI

	Parameter(s):
		0: STRING - UID of player closing the GUI
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - (Optional, default "") Owner UID for Personal Garage

	Returns:
		None

	Examples:
		[getPlayerUID player, "SHARED", ""] remoteExec ["macp_core_fnc_unregisterGarageViewer", 2];
*/
params [["_requesterUID", "NOTSUPPLIED", [""]], ["_garageType", "PERSONAL", [""]], ["_targetUID", "", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_unregisterGarageViewer ran on client, not server");};

if (_requesterUID isEqualTo "NOTSUPPLIED") exitWith {};
if (isNil "macp_garageOpenViewers") exitWith {};

private _viewerKey = "SHARED";
if (_garageType isEqualTo "PERSONAL") then
{
	_viewerKey = "PERSONAL_" + _targetUID;
};

private _viewers = macp_garageOpenViewers getOrDefault [_viewerKey, createHashMap];
if (_requesterUID in _viewers) then
{
	_viewers deleteAt _requesterUID;
};
