/*
	Author: Mallen

	Description:
		Authoritatively validates, serializes, stores, and deletes a vehicle on the server

	Parameter(s):
		0: STRING - UID of player storing the vehicle
		1: OBJECT - Vehicle to store
		2: STRING - Garage type ("PERSONAL" or "SHARED")

	Returns:
		None

	Examples:
		[getPlayerUID player, _vehicle, "PERSONAL"] remoteExec ["macp_core_fnc_storeVehicleServer", 2];
*/
params [["_requesterUID", "NOTSUPPLIED", [""]], ["_vehicle", objNull, [objNull]], ["_garageType", "PERSONAL", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleServer ran on client, not server");};

if (_requesterUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleServer called without UID");};
if (isNull _vehicle) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleServer called with null vehicle");};
if (not (_garageType in ["PERSONAL", "SHARED"])) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleServer called with invalid garage type");};

private _requesterUnit = _requesterUID call BIS_fnc_getUnitByUID;
if (isNull _requesterUnit) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleServer could not find requesting player unit");};

//re-validate eligibility authoritatively on server
private _check = [_vehicle, _requesterUnit, _garageType] call macp_core_fnc_canStoreVehicle;
_check params ["_canStore", "_reason"];
if (not _canStore) exitWith
{
	[_reason] remoteExec ["hint", _requesterUnit];
};

//get target garage and check capacity limit
private _targetGarage = createHashMap;
private _limit = 0;
private _garageLabel = "Personal Garage";

if (_garageType isEqualTo "PERSONAL") then
{
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	if (not (_requesterUID in _allPlayerProfiles)) exitWith
	{
		diag_log (text "MACP - ERROR: Requested personal garage store for player without a profile");
		_targetGarage = "NO_PROFILE";
	};
	_targetGarage = _allPlayerProfiles get _requesterUID get "personalGarage";
	_limit = round (if (isNil "macp_personalGarageLimit") then {0} else {macp_personalGarageLimit});
} else {
	_targetGarage = macp_currentCampaignDataServer get "sharedGarage";
	_limit = round (if (isNil "macp_sharedGarageLimit") then {0} else {macp_sharedGarageLimit});
	_garageLabel = "Shared Garage";
};

if (_targetGarage isEqualTo "NO_PROFILE") exitWith {};

if ((_limit > 0) and {(count _targetGarage) >= _limit}) exitWith
{
	[format ["%1 is full (%2 / %3 vehicles).", _garageLabel, count _targetGarage, _limit]] remoteExec ["hint", _requesterUnit];
};

//lock vehicle immediately to prevent concurrent store race conditions
_vehicle setVariable ["macp_beingStored", true, true];

//serialize full vehicle state
private _vehicleData = [_vehicle, name _requesterUnit] call macp_core_fnc_serializeVehicle;
private _classname = _vehicleData get "classname";
private _displayName = getText (configFile >> "CfgVehicles" >> _classname >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

//generate unique vehicle ID
if (isNil "macp_garageIdCounter") then {macp_garageIdCounter = 0;};
macp_garageIdCounter = macp_garageIdCounter + 1;
systemTimeUTC params ["_year", "_month", "_day", "_hour", "_minute", "_second"];
private _vehicleId = format ["%1_%2%3%4%5%6%7_%8", _classname, _year, _month, _day, _hour, _minute, _second, macp_garageIdCounter];
while {_vehicleId in _targetGarage} do
{
	macp_garageIdCounter = macp_garageIdCounter + 1;
	_vehicleId = format ["%1_%2%3%4%5%6%7_%8", _classname, _year, _month, _day, _hour, _minute, _second, macp_garageIdCounter];
};

//clean up any loaded physical ACE Cargo objects so they do not orphan when vehicle is deleted
private _loadedCargo = _vehicle getVariable ["ace_cargo_loaded", []];
_vehicle setVariable ["ace_cargo_loaded", [], true];
if (_loadedCargo isEqualType []) then
{
	{
		if ((_x isEqualType objNull) and {not (isNull _x)}) then
		{
			deleteVehicle _x;
		};
	} forEach _loadedCargo;
};

//clean up UAV AI crew, or eject any dead bodies so player corpses are not deleted
if (unitIsUAV _vehicle) then
{
	{
		if (not (isPlayer _x)) then
		{
			deleteVehicle _x;
		} else {
			moveOut _x;
		};
	} forEach (crew _vehicle);
} else {
	{
		moveOut _x;
	} forEach (crew _vehicle);
};

//delete world vehicle
deleteVehicle _vehicle;

//record in campaign data
if (_garageType isEqualTo "PERSONAL") then
{
	[["players", _requesterUID, "personalGarage", _vehicleId], _vehicleData] call macp_core_fnc_recordDataChange;
} else {
	[["sharedGarage", _vehicleId], _vehicleData] call macp_core_fnc_recordDataChange;
};

[format ["Stored %1 in %2.", _displayName, _garageLabel]] remoteExec ["hint", _requesterUnit];

//push live update to any clients currently viewing this garage
[_garageType, _requesterUID] call macp_core_fnc_notifyGarageViewers;
