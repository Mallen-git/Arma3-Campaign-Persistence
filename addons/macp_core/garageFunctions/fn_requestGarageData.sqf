/*
	Author: Mallen

	Description:
		Server handler for a client requesting garage contents to open the Garage GUI

	Parameter(s):
		0: STRING - UID of player making the request
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - (Optional, default requester UID) Target owner UID when opening a Personal Garage
		3: BOOLEAN - (Optional, default false) Whether opening in Admin management mode

	Returns:
		None

	Examples:
		[getPlayerUID player, "PERSONAL", getPlayerUID player, false] remoteExec ["macp_core_fnc_requestGarageData", 2];
*/
params [
	["_requesterUID", "NOTSUPPLIED", [""]],
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_isAdminMode", false, [false]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_requestGarageData ran on client, not server");};

if (_requesterUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_requestGarageData called without UID");};
if (not (_garageType in ["PERSONAL", "SHARED"])) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_requestGarageData called with invalid garage type");};

private _requesterUnit = _requesterUID call BIS_fnc_getUnitByUID;
if (isNull _requesterUnit) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_requestGarageData could not find requesting player unit");};

if (_targetUID isEqualTo "") then
{
	_targetUID = _requesterUID;
};

//verify admin authorization if requesting admin mode or another player's personal garage
private _isAdmin = ((admin (owner _requesterUnit)) > 0) or (hasInterface and (_requesterUnit isEqualTo player));
if (_isAdminMode and {not _isAdmin}) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted to request garage in admin mode");
	["You do not have permission to open Admin Garage mode."] remoteExec ["hint", _requesterUnit];
};

if ((_garageType isEqualTo "PERSONAL") and {_targetUID isNotEqualTo _requesterUID} and {not _isAdmin}) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted to access another player's personal garage");
	["You do not have permission to access this player's garage."] remoteExec ["hint", _requesterUnit];
};

//enforce area restriction for non-admin requests
if ((not _isAdminMode) and {not ([_garageType, _requesterUnit] call macp_core_fnc_isInGarageArea)}) exitWith
{
	["You must be inside a garage area to access this garage."] remoteExec ["hint", _requesterUnit];
};

private _garageData = createHashMap;
private _ownerDisplayName = "Shared Garage";
private _limit = 0;
private _viewerKey = "SHARED";

if (_garageType isEqualTo "PERSONAL") then
{
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	if (not (_targetUID in _allPlayerProfiles)) exitWith
	{
		diag_log (text ("MACP - ERROR: Requested personal garage for unknown UID: " + _targetUID));
		_garageData = "NO_PROFILE";
	};
	private _profile = _allPlayerProfiles get _targetUID;
	_garageData = _profile get "personalGarage";
	_ownerDisplayName = (_profile getOrDefault ["lastUsedName", "Unknown"]) + " (" + _targetUID + ")";
	_limit = round (if (isNil "macp_personalGarageLimit") then {0} else {macp_personalGarageLimit});
	_viewerKey = "PERSONAL_" + _targetUID;
} else {
	_garageData = macp_currentCampaignDataServer get "sharedGarage";
	_limit = round (if (isNil "macp_sharedGarageLimit") then {0} else {macp_sharedGarageLimit});
	_viewerKey = "SHARED";
};

if (_garageData isEqualTo "NO_PROFILE") exitWith
{
	["No player profile found for the requested garage."] remoteExec ["hint", _requesterUnit];
};

//build player list for admin transfer dropdown
private _allPlayersList = [];
if (_isAdminMode) then
{
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	{
		_allPlayersList pushBack [_x, _y getOrDefault ["lastUsedName", "Unknown"]];
	} forEach _allPlayerProfiles;
};

//register active viewer for live updates
if (isNil "macp_garageOpenViewers") then {macp_garageOpenViewers = createHashMap;};
private _viewers = macp_garageOpenViewers getOrDefault [_viewerKey, createHashMap, true];
_viewers set [_requesterUID, _isAdminMode];

[+_garageData, _garageType, _targetUID, _ownerDisplayName, _isAdminMode, _limit, _allPlayersList, false] remoteExec ["macp_core_fnc_receiveGarageData", _requesterUnit];
