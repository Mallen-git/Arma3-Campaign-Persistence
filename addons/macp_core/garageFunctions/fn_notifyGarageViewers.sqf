/*
	Author: Mallen

	Description:
		Pushes updated garage contents to all clients currently viewing the specified garage

	Parameter(s):
		0: STRING - Garage type ("PERSONAL" or "SHARED")
		1: STRING - (Optional, default "") Owner UID for Personal Garage

	Returns:
		None

	Examples:
		["SHARED", ""] call macp_core_fnc_notifyGarageViewers;
*/
params [["_garageType", "PERSONAL", [""]], ["_targetUID", "", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_notifyGarageViewers ran on client, not server");};

if (isNil "macp_garageOpenViewers") exitWith {};

private _viewerKey = "SHARED";
if (_garageType isEqualTo "PERSONAL") then
{
	_viewerKey = "PERSONAL_" + _targetUID;
};

private _viewers = macp_garageOpenViewers getOrDefault [_viewerKey, createHashMap];
if ((count _viewers) isEqualTo 0) exitWith {};

private _garageData = createHashMap;
private _ownerDisplayName = "Shared Garage";
private _limit = 0;

if (_garageType isEqualTo "PERSONAL") then
{
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	if (not (_targetUID in _allPlayerProfiles)) exitWith {_garageData = "NO_PROFILE";};
	private _profile = _allPlayerProfiles get _targetUID;
	_garageData = _profile get "personalGarage";
	_ownerDisplayName = (_profile getOrDefault ["lastUsedName", "Unknown"]) + " (" + _targetUID + ")";
	_limit = round (if (isNil "macp_personalGarageLimit") then {0} else {macp_personalGarageLimit});
} else {
	_garageData = macp_currentCampaignDataServer get "sharedGarage";
	_limit = round (if (isNil "macp_sharedGarageLimit") then {0} else {macp_sharedGarageLimit});
};

if (_garageData isEqualTo "NO_PROFILE") exitWith {};

private _allPlayersList = [];
private _staleUIDs = [];

{
	private _viewerUID = _x;
	private _viewerIsAdmin = _y;
	private _viewerUnit = _viewerUID call BIS_fnc_getUnitByUID;

	if (isNull _viewerUnit) then
	{
		_staleUIDs pushBack _viewerUID;
		continue;
	};

	if (_viewerIsAdmin and {_allPlayersList isEqualTo []}) then
	{
		private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
		{
			_allPlayersList pushBack [_x, _y getOrDefault ["lastUsedName", "Unknown"]];
		} forEach _allPlayerProfiles;
	};

	private _playersPayload = if (_viewerIsAdmin) then {_allPlayersList} else {[]};
	[+_garageData, _garageType, _targetUID, _ownerDisplayName, _viewerIsAdmin, _limit, _playersPayload, true] remoteExec ["macp_core_fnc_receiveGarageData", _viewerUnit];
} forEach _viewers;

{
	_viewers deleteAt _x;
} forEach _staleUIDs;
