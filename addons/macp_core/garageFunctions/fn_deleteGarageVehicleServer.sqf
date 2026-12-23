/*
	Author: Mallen

	Description:
		Admin-only server handler to permanently delete a vehicle from a Personal or Shared Garage

	Parameter(s):
		0: STRING - UID of admin performing the deletion
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - Target owner UID (used for PERSONAL garage)
		3: STRING - Vehicle ID to delete

	Returns:
		None

	Examples:
		[getPlayerUID player, "PERSONAL", _targetUID, _vehId] remoteExec ["macp_core_fnc_deleteGarageVehicleServer", 2];
*/
params [
	["_requesterUID", "NOTSUPPLIED", [""]],
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_vehicleId", "", [""]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_deleteGarageVehicleServer ran on client, not server");};

if ((_requesterUID isEqualTo "NOTSUPPLIED") or {_vehicleId isEqualTo ""}) exitWith {};
if (not (_garageType in ["PERSONAL", "SHARED"])) exitWith {};

private _requesterUnit = _requesterUID call BIS_fnc_getUnitByUID;
if (isNull _requesterUnit) exitWith {};

private _isAdmin = ((admin (owner _requesterUnit)) > 0) or (hasInterface and (_requesterUnit isEqualTo player));
if (not _isAdmin) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted to delete a garage vehicle");
};

private _garage = createHashMap;
private _dataPath = [];
if (_garageType isEqualTo "PERSONAL") then
{
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	if (not (_targetUID in _allPlayerProfiles)) exitWith {_garage = "NO_PROFILE";};
	_garage = _allPlayerProfiles get _targetUID get "personalGarage";
	_dataPath = ["players", _targetUID, "personalGarage", _vehicleId];
} else {
	_garage = macp_currentCampaignDataServer get "sharedGarage";
	_dataPath = ["sharedGarage", _vehicleId];
};

if (_garage isEqualTo "NO_PROFILE") exitWith {};
if (not (_vehicleId in _garage)) exitWith
{
	["Vehicle no longer exists in garage."] remoteExec ["hint", _requesterUnit];
};

private _vehicleData = _garage get _vehicleId;
private _classname = _vehicleData getOrDefault ["classname", _vehicleId];
private _displayName = getText (configFile >> "CfgVehicles" >> _classname >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

[_dataPath, "DELETETHISENTRY"] call macp_core_fnc_recordDataChange;

[format ["Deleted %1 from garage.", _displayName]] remoteExec ["hint", _requesterUnit];

[_garageType, _targetUID] call macp_core_fnc_notifyGarageViewers;
