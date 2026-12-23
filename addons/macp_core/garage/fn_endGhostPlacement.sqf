/*
	Author: Mallen

	Description:
		Cleans up ghost placement mode and, if confirmed, requests the server to spawn the vehicle

	Parameter(s):
		0: BOOLEAN - (Optional, default false) True to confirm and spawn vehicle, false to cancel
		1: STRING - (Optional, default "") Optional hint message to display on cancel

	Returns:
		None

	Examples:
		[true, ""] call macp_core_fnc_endGhostPlacement;
*/
params [["_confirm", false, [false]], ["_cancelMessage", "", [""]]];

if (isNil "macp_garagePlacementState") exitWith {};

private _state = macp_garagePlacementState;
macp_garagePlacementState = nil;

//remove Draw3D handler
private _draw3DEH = _state getOrDefault ["draw3DEH", -1];
if (_draw3DEH isNotEqualTo -1) then
{
	removeMissionEventHandler ["Draw3D", _draw3DEH];
};

//remove ACE DefaultAction interceptor
private _aceActionID = _state getOrDefault ["aceActionID", -1];
private _placingUnit = _state getOrDefault ["placingUnit", player];
if ((_aceActionID isNotEqualTo -1) and (not (isNull _placingUnit))) then
{
	[_placingUnit, "DefaultAction", _aceActionID] call ace_common_fnc_removeActionEventHandler;
};

//remove Display 46 input handlers
private _mainDisplay = findDisplay 46;
if (not (isNull _mainDisplay)) then
{
	private _keyDownEH = _state getOrDefault ["keyDownEH", -1];
	if (_keyDownEH isNotEqualTo -1) then {_mainDisplay displayRemoveEventHandler ["KeyDown", _keyDownEH];};

	private _keyUpEH = _state getOrDefault ["keyUpEH", -1];
	if (_keyUpEH isNotEqualTo -1) then {_mainDisplay displayRemoveEventHandler ["KeyUp", _keyUpEH];};

	private _mouseBtnEH = _state getOrDefault ["mouseBtnEH", -1];
	if (_mouseBtnEH isNotEqualTo -1) then {_mainDisplay displayRemoveEventHandler ["MouseButtonDown", _mouseBtnEH];};

	private _mouseZEH = _state getOrDefault ["mouseZEH", -1];
	if (_mouseZEH isNotEqualTo -1) then {_mainDisplay displayRemoveEventHandler ["MouseZChanged", _mouseZEH];};
};

//hide placement HUD
"macp_garagePlacementLayer" cutText ["", "PLAIN"];

//delete local ghost vehicle
private _ghost = _state getOrDefault ["ghost", objNull];
if (not (isNull _ghost)) then
{
	deleteVehicle _ghost;
};

//if confirmed and valid, request server to spawn vehicle at placed transform
if (_confirm and {_state getOrDefault ["isValid", false]}) then
{
	private _garageType = _state get "garageType";
	private _targetUID = _state get "targetUID";
	private _vehicleId = _state get "vehicleId";
	private _posASL = _state get "placePosASL";
	private _vectorDir = _state get "placeVectorDir";
	private _vectorUp = _state get "placeVectorUp";
	private _isAdminMode = _state get "isAdminMode";

	[getPlayerUID player, _garageType, _targetUID, _vehicleId, _posASL, _vectorDir, _vectorUp, _isAdminMode] remoteExec ["macp_core_fnc_retrieveVehicleServer", 2];
} else {
	if (_cancelMessage isNotEqualTo "") then
	{
		hint _cancelMessage;
	};
};
