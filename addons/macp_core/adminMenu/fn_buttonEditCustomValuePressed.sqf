/*
	Author: Mallen

	Description:
		Handles what happens when the Edit Custom Value button is pressed

	Parameter(s):
		0: DISPLAY - The display used for the admin menu

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_buttonEditCustomValuePressed;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _playerListBox = _display displayCtrl 1500;
private _customValuesListBox = _display displayCtrl 1502;
private _txtValue = _display displayCtrl 1022;

if ((lbCurSel _playerListBox) isEqualTo -1) exitWith {};

if ((lbCurSel _customValuesListBox) isEqualTo -1) exitWith {};

private _playerUID = _playerListBox lbData (lbCurSel _playerListBox);

if (_playerUID isEqualTo "NOSELECTION") exitWith {};

private _valueName = _customValuesListBox lbData (lbCurSel _customValuesListBox);

if (_valueName isEqualTo "") exitWith {};

//make sure input is a valid number (supports negatives and decimals)
private _inputString = ctrlText _txtValue;
private _valid = _inputString regexMatch "^\s*-?[0-9]+(\.[0-9]+)?\s*$";
if (not _valid) exitWith {};

//verify player profile and custom value exist
private _ourPlayerProfile = macp_currentCampaignDataClient get "players" getOrDefault [_playerUID, "NONEFOUND"];
if (_ourPlayerProfile isEqualTo "NONEFOUND") exitWith {};

private _customValues = _ourPlayerProfile getOrDefault ["customValues", createHashMap];
if (not (_valueName in _customValues)) exitWith {};

private _newValue = parseNumber _inputString;

//update on server (which also saves and syncs remote target client)
[_playerUID, _valueName, _newValue] remoteExec ["macp_core_fnc_modifyCustomValue", 2];
[getPlayerUID player, "SAVER", false] remoteExec ["macp_core_fnc_sendUpdatedData", 2];

//reset input and refresh custom values list in admin menu
_txtValue ctrlSetText "New Value...";
[_display] call macp_core_fnc_updateCustomValuesList;
