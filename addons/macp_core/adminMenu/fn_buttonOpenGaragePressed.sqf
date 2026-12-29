/*
	Author: Mallen

	Description:
		Handles what happens when the Open Personal Garage button is pressed in the Admin Menu

	Parameter(s):
		0: DISPLAY - The display used for the admin menu

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_buttonOpenGaragePressed;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _playerListBox = _display displayCtrl 1500;

if ((lbCurSel _playerListBox) isEqualTo -1) exitWith {};

private _playerUID = _playerListBox lbData (lbCurSel _playerListBox);

if (_playerUID isEqualTo "NOSELECTION") exitWith {};

_display closeDisplay 1;

if (not (isNull findDisplay 312)) then {findDisplay 312 closeDisplay 2;};

if (not (isNil "macp_garagePlacementState")) then {[false, ""] call macp_core_fnc_endGhostPlacement;};

[getPlayerUID player, "PERSONAL", _playerUID, true] remoteExec ["macp_core_fnc_requestGarageData", 2];
