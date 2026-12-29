/*
	Author: Mallen

	Description:
		Checks whether a unit is within an allowed garage area for the given garage type

	Parameter(s):
		0: STRING - Garage type ("PERSONAL" or "SHARED")
		1: OBJECT - (Optional, default player) The unit whose position is checked

	Returns:
		BOOLEAN

	Examples:
		["PERSONAL", player] call macp_core_fnc_isInGarageArea;
*/
params [["_garageType", "PERSONAL", [""]], ["_unit", objNull, [objNull]]];

if (isNull _unit) exitWith {false;};

private _isShared = _garageType isEqualTo "SHARED";
private _areaVarName = if (_isShared) then {"macp_restrictSharedGarageAreas"} else {"macp_restrictPersonalGarageAreas"};

if (isNil _areaVarName) exitWith {true;};

private _areas = if (_isShared) then {macp_restrictSharedGarageAreas} else {macp_restrictPersonalGarageAreas};

//prune deleted modules only when a null reference is actually present
if ((_areas findIf {isNull _x}) isNotEqualTo -1) then
{
	_areas = _areas select {not (isNull _x)};
	if (_isShared) then
	{
		macp_restrictSharedGarageAreas = _areas;
	} else {
		macp_restrictPersonalGarageAreas = _areas;
	};
};

if (_areas isEqualTo []) exitWith {true;};

private _unitPos = getPosASL _unit;
(_areas findIf {
	private _area = _x getVariable ["objectArea", [100, 100, 0, false, 100]];
	_unitPos inArea [getPosASL _x, _area # 0, _area # 1, _area # 2, _area # 3, _area param [4, -1]]
}) isNotEqualTo -1;
