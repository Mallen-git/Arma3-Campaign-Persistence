/*
	Author: Mallen

	Description:
		Updates the custom values list based on player selected

	Parameter(s):
		0: DISPLAY - The display used for the admin menu

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updateCustomValuesList;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _playerListBox = _display displayCtrl 1500;
private _customValuesListBox = _display displayCtrl 1502;

//get player profile
private _ourPlayerProfile = macp_currentCampaignDataClient get "players" getOrDefault [(_playerListBox lbData (lbCurSel _playerListBox)), "NONEFOUND"];

lbClear _customValuesListBox;

//if no valid profile found leave
if (_ourPlayerProfile isEqualTo "NONEFOUND") exitWith {};

//get custom values and show in list box
private _customValues = _ourPlayerProfile getOrDefault ["customValues", createHashMap];
{
	//check if hashmap has a displayFormat, if it doesn't its a folder
	private _displayFormat = _y getOrDefault ["displayFormat", "NONEFOUND"];
	if (_displayFormat isEqualTo "NONEFOUND") then {continue;};

	private _value = _y get "value";
	private _lbAdd = _customValuesListBox lbAdd (_x + ": " + (format [_displayFormat, _value]));
	_customValuesListBox lbSetData [_lbAdd, _x];
} forEach _customValues;
