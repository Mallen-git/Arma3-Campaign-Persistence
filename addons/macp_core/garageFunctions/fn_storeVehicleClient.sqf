/*
	Author: Mallen

	Description:
		Client entry point to request storing a vehicle into a personal or shared garage

	Parameter(s):
		0: OBJECT - The vehicle to store
		1: STRING - Garage type ("PERSONAL" or "SHARED")

	Returns:
		None

	Examples:
		[_vehicle, "PERSONAL"] call macp_core_fnc_storeVehicleClient;
*/
params [["_vehicle", objNull, [objNull]], ["_garageType", "PERSONAL", [""]]];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_storeVehicleClient ran on server, not client");};

if (isNull _vehicle) exitWith {};

private _check = [_vehicle, player, _garageType] call macp_core_fnc_canStoreVehicle;
_check params ["_canStore", "_reason"];

if (not _canStore) exitWith
{
	hint _reason;
};

[getPlayerUID player, _vehicle, _garageType] remoteExec ["macp_core_fnc_storeVehicleServer", 2];
