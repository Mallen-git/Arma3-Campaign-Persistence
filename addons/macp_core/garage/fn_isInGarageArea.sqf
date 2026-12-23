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

private _areaVarName = "macp_restrictPersonalGarageAreas";
if (_garageType isEqualTo "SHARED") then
{
	_areaVarName = "macp_restrictSharedGarageAreas";
};

if (isNil _areaVarName) exitWith {true;};

private _areas = [];

switch (_garageType) do {
	case "PERSONAL": {
		_areas = macp_restrictPersonalGarageAreas;
	};
	case "SHARED": {
		_areas = macp_restrictSharedGarageAreas;
	};
};

//check and remove null modules
private _nullAreas = _areas select {isNull _x};
if (_nullAreas isNotEqualTo []) then
{
	_areas = _areas - _nullAreas;
};

switch (_garageType) do {
	case "PERSONAL": {
		macp_restrictPersonalGarageAreas = _areas;
	};
	case "SHARED": {
		macp_restrictSharedGarageAreas = _areas;
	};
};

if (_areas isEqualTo []) exitWith {true;};

private _result = false;
private _unitPos = getPosASL _unit;
{
	private _area = _x getVariable ["objectArea", [100, 100, 0, false, 100]];
	private _areaPos = getPosASL _x;
	private _arguments = [_areaPos];
	_arguments append _area;
	if (_unitPos inArea _arguments) exitWith
	{
		_result = true;
	};
} forEach _areas;

_result;
