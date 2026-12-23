/*
	Author: Mallen

	Description:
		Atomically removes a vehicle from garage storage and spawns it at the ghost placement transform

	Parameter(s):
		0: STRING - UID of player retrieving the vehicle
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - Target owner UID (used for PERSONAL garage)
		3: STRING - Vehicle ID in the garage hashmap
		4: ARRAY - Position in ASL format [x, y, z]
		5: ARRAY - VectorDir [x, y, z]
		6: ARRAY - VectorUp [x, y, z]
		7: BOOLEAN - (Optional, default false) Whether retrieved via Admin mode

	Returns:
		None

	Examples:
		[getPlayerUID player, "PERSONAL", getPlayerUID player, _vehId, _posASL, _vDir, _vUp, false] remoteExec ["macp_core_fnc_retrieveVehicleServer", 2];
*/
params [
	["_requesterUID", "NOTSUPPLIED", [""]],
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_vehicleId", "", [""]],
	["_posASL", [0, 0, 0], [[]]],
	["_vectorDir", [0, 1, 0], [[]]],
	["_vectorUp", [0, 0, 1], [[]]],
	["_isAdminMode", false, [false]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_retrieveVehicleServer ran on client, not server");};

if ((_requesterUID isEqualTo "NOTSUPPLIED") or {_vehicleId isEqualTo ""}) exitWith
{
	diag_log (text "MACP - ERROR: macp_core_fnc_retrieveVehicleServer called with missing arguments");
};
if (not (_garageType in ["PERSONAL", "SHARED"])) exitWith {};

private _requesterUnit = _requesterUID call BIS_fnc_getUnitByUID;
if (isNull _requesterUnit) exitWith {};

if (_targetUID isEqualTo "") then {_targetUID = _requesterUID;};

private _isAdmin = ((admin (owner _requesterUnit)) > 0) or (hasInterface and (_requesterUnit isEqualTo player));
if (_isAdminMode and {not _isAdmin}) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted admin garage retrieve");
};

if ((_garageType isEqualTo "PERSONAL") and {_targetUID isNotEqualTo _requesterUID} and {not _isAdmin}) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted to retrieve from another player's personal garage");
};

if ((not _isAdminMode) and {not ([_garageType, _requesterUnit] call macp_core_fnc_isInGarageArea)}) exitWith
{
	["You must be inside a garage area to retrieve this vehicle."] remoteExec ["hint", _requesterUnit];
};

//validate placement distance for non-admins
private _maxPlaceRange = if (isNil "macp_garagePlaceRange") then {35} else {macp_garagePlaceRange};
if ((not _isAdminMode) and {((getPosASL _requesterUnit) distance _posASL) > (_maxPlaceRange + 10)}) exitWith
{
	["Placement location is out of range."] remoteExec ["hint", _requesterUnit];
};

//fetch garage hashmap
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

//atomic existence check
if (not (_vehicleId in _garage)) exitWith
{
	["This vehicle is no longer available in the garage."] remoteExec ["hint", _requesterUnit];
};

private _vehicleData = +(_garage get _vehicleId);
private _classname = _vehicleData getOrDefault ["classname", ""];

if ((_classname isEqualTo "") or {not (isClass (configFile >> "CfgVehicles" >> _classname))}) exitWith
{
	[format ["Cannot retrieve %1: mod/classname is not loaded on the server.", _classname]] remoteExec ["hint", _requesterUnit];
};

//remove from storage first to guarantee no duplication
[_dataPath, "DELETETHISENTRY"] call macp_core_fnc_recordDataChange;

//spawn vehicle with full state restoration
private _spawnedVeh = [_vehicleData, _posASL, _vectorDir, _vectorUp] call macp_core_fnc_spawnVehicleFromData;
if (isNull _spawnedVeh) exitWith
{
	//rollback if spawn failed
	[_dataPath, _vehicleData] call macp_core_fnc_recordDataChange;
	["Failed to spawn vehicle; it has been returned to the garage."] remoteExec ["hint", _requesterUnit];
};

private _displayName = getText (configFile >> "CfgVehicles" >> _classname >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

[format ["Retrieved %1 from garage.", _displayName]] remoteExec ["hint", _requesterUnit];

[_garageType, _targetUID] call macp_core_fnc_notifyGarageViewers;
