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

private _valueHashmap = _ourPlayerProfile get "customValues" get _valueName;

private _newValue = parseNumber _inputString;

//update locally on admin client and on server
[_playerUID, _valueName, _newValue] call macp_core_fnc_receiveModifyCustomValue;
[_playerUID, _valueName, _newValue] remoteExec ["macp_core_fnc_receiveModifyCustomValue", 2];

//if target player is online and not the admin client, update their client data too
private _targetUnit = _playerUID call BIS_fnc_getUnitByUID;
if ((not isNull _targetUnit) and (_targetUnit isNotEqualTo player)) then
{
	[_playerUID, _valueName, _newValue] remoteExec ["macp_core_fnc_receiveModifyCustomValue", _targetUnit];
};

//reset input and refresh custom values list in admin menu
_txtValue ctrlSetText "New Value...";
[_display] call macp_core_fnc_updateCustomValuesList;
