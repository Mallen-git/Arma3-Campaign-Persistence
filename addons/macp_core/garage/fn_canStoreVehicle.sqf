/*
	Author: Mallen

	Description:
		Checks whether a vehicle is eligible to be stored in the requested garage by the given unit

	Parameter(s):
		0: OBJECT - The vehicle to check
		1: OBJECT - The player unit attempting to store it
		2: STRING - Garage type ("PERSONAL" or "SHARED")

	Returns:
		ARRAY - [canStore (BOOLEAN), reason (STRING)]

	Examples:
		[_vehicle, player, "PERSONAL"] call macp_core_fnc_canStoreVehicle;
*/
params [["_vehicle", objNull, [objNull]], ["_playerUnit", objNull, [objNull]], ["_garageType", "PERSONAL", [""]]];

if ((isNull _vehicle) or (isNull _playerUnit)) exitWith {[false, "Invalid vehicle or player"];};

if (not (alive _vehicle)) exitWith {[false, "Cannot store a destroyed vehicle"];};

if (not ((_vehicle isKindOf "LandVehicle") or {_vehicle isKindOf "Air"} or {_vehicle isKindOf "Ship"})) exitWith
{
	[false, "Object is not a storable vehicle"];
};

if (_vehicle isKindOf "ParachuteBase") exitWith {[false, "Cannot store parachutes"];};

if ((_vehicle isKindOf "macp_sharedCampaignVault") or {_vehicle isKindOf "macp_largeInventoryObject"}) exitWith
{
	[false, "Cannot store MACP vault objects"];
};

if (_vehicle getVariable ["macp_beingStored", false]) exitWith {[false, "Vehicle is already being stored"];};

if (not (isNull objectParent _playerUnit)) exitWith {[false, "You must be on foot to store a vehicle"];};

//distance check accounting for vehicle bounding radius so large aircraft and ships remain accessible
private _vehRadius = ((boundingBoxReal [_vehicle, "Geometry"]) select 2) * 0.5;
private _edgeDistance = ((_playerUnit distance _vehicle) - _vehRadius) max 0;
if (_edgeDistance > macp_garageStoreRange) exitWith {[false, "Vehicle is too far away to store"];};

//crew check (allow AI-crewed UAVs/UGVs as long as no player is inside or controlling them)
private _crewBlocked = false;
private _crewReason = "";
if (unitIsUAV _vehicle) then
{
	private _uavCtrl = UAVControl _vehicle;
	private _controller = _uavCtrl param [0, objNull];
	private _playerCrew = (crew _vehicle) select {(alive _x) and {isPlayer _x}};
	if ((not (isNull _controller)) or {_playerCrew isNotEqualTo []}) then
	{
		_crewBlocked = true;
		_crewReason = "Disconnect from or exit the UAV before storing";
	};
} else {
	private _livingCrew = (crew _vehicle) select {alive _x};
	if (_livingCrew isNotEqualTo []) then
	{
		_crewBlocked = true;
		_crewReason = "Vehicle must be empty before storing";
	};
};
if (_crewBlocked) exitWith {[false, _crewReason];};

//slingload / rope check
if (
	(not (isNull (getSlingLoad _vehicle))) or
	(((ropes _vehicle) isNotEqualTo [])) or
	(not (isNull (ropeAttachedTo _vehicle))) or
	(((ropeAttachedObjects _vehicle) isNotEqualTo []))
) exitWith
{
	[false, "Detach slingloads and ropes before storing"];
};

//vehicle-in-vehicle (ViV) cargo check
if ((getVehicleCargo _vehicle) isNotEqualTo []) exitWith
{
	[false, "Unload vehicles from cargo before storing"];
};

if (not (isNull (isVehicleCargo _vehicle))) exitWith
{
	[false, "Unload this vehicle from its transport before storing"];
};

//garage restriction area check
if (not ([_garageType, _playerUnit] call macp_core_fnc_isInGarageArea)) exitWith
{
	[false, "You must be inside a garage area to store this vehicle"];
};

[true, ""];
