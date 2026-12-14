/*
	Author: Mallen

	Description:
		Opens popup to create a new custom value or folder in defaultCustomValues or a player's customValues

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager
		1: HASHMAP - The target customValues or defaultCustomValues hashmap
		2: STRING - Current directory name ("defaultCustomValues" or "customValues")
		3: HASHMAP - The campaign hashmap containing player profiles

	Returns:
		None

	Examples:
		[_display, _workingHashmap, _workingDirName, _campaignHashmap] call macp_core_fnc_newCustomValue;
*/
params [
	["_display", displayNull, [displayNull]],
	["_workingHashmap", createHashMap, [createHashMap]],
	["_workingDirName", "", [""]],
	["_campaignHashmap", createHashMap, [createHashMap]]
];

//no display? how did we get here...
if (isNull _display) exitWith {};

//open the popup to create a new custom value or folder
_popUpDisplay = _display createDisplay "macp_campaignManagerNewCustomValue";
_typeCombo = _popUpDisplay displayCtrl 5341;
_parentFolderCombo = _popUpDisplay displayCtrl 5348;
_visibleCheckbox = _popUpDisplay displayCtrl 5350;
_transferableCheckbox = _popUpDisplay displayCtrl 5352;
_propagateLabel = _popUpDisplay displayCtrl 5353;
_propagateCheckbox = _popUpDisplay displayCtrl 5354;

//populate type dropdown
_valueIdx = _typeCombo lbAdd "Value";
_typeCombo lbSetData [_valueIdx, "VALUE"];
_folderIdx = _typeCombo lbAdd "Folder";
_typeCombo lbSetData [_folderIdx, "FOLDER"];
_typeCombo lbSetCurSel 0;

//populate parent folder dropdown from existing folders
_noneIdx = _parentFolderCombo lbAdd "None (Root)";
_parentFolderCombo lbSetData [_noneIdx, ""];
{
	if (not ("displayFormat" in _y)) then
	{
		_idx = _parentFolderCombo lbAdd _x;
		_parentFolderCombo lbSetData [_idx, _x];
	};
} forEach _workingHashmap;
_parentFolderCombo lbSetCurSel 0;

//set default checkbox states
_visibleCheckbox cbSetChecked true;
_transferableCheckbox cbSetChecked true;
_propagateCheckbox cbSetChecked false;

//only allow propagation when creating in defaultCustomValues
if (_workingDirName isNotEqualTo "defaultCustomValues") then
{
	_propagateLabel ctrlShow false;
	_propagateCheckbox ctrlShow false;
};

//hide value-only fields when Folder is selected
_typeCombo ctrlAddEventHandler ["LBSelChanged", {
	params ["_control", "_lbCurSel"];
	_popUp = ctrlParent _control;
	_isValue = (_control lbData _lbCurSel) isEqualTo "VALUE";
	{
		(_popUp displayCtrl _x) ctrlShow _isValue;
	} forEach [5343, 5344, 5345, 5346, 5347, 5348, 5349, 5350];
}];

//used to preserve locality, get the new values and exit code when pop-up closes
macp_globalExitCode = "NOTSET";
macp_globalNewCustomValueData = [];
_popUpDisplay displayAddEventHandler ["Unload",
{
	params ["_display", "_exitCode"];
	_typeCombo = _display displayCtrl 5341;
	_nameEdit = _display displayCtrl 5342;
	_displayFormatEdit = _display displayCtrl 5344;
	_defaultValueEdit = _display displayCtrl 5346;
	_parentFolderCombo = _display displayCtrl 5348;
	_visibleCheckbox = _display displayCtrl 5350;
	_transferableCheckbox = _display displayCtrl 5352;
	_propagateCheckbox = _display displayCtrl 5354;

	_type = _typeCombo lbData (lbCurSel _typeCombo);
	_name = ctrlText _nameEdit;
	_displayFormat = ctrlText _displayFormatEdit;
	_defaultValueStr = ctrlText _defaultValueEdit;
	_parentFolder = _parentFolderCombo lbData (lbCurSel _parentFolderCombo);
	_visible = cbChecked _visibleCheckbox;
	_transferable = cbChecked _transferableCheckbox;
	_propagate = cbChecked _propagateCheckbox;

	macp_globalExitCode = _exitCode;
	macp_globalNewCustomValueData = [_type, _name, _displayFormat, _defaultValueStr, _parentFolder, _visible, _transferable, _propagate];
}];

[_workingHashmap, _workingDirName, _campaignHashmap, _display] spawn {
	params ["_workingHashmap", "_workingDirName", "_campaignHashmap", "_display"];

	//wait until popup closes and grab user input
	waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

	_exitCode = macp_globalExitCode;
	_formData = macp_globalNewCustomValueData;

	//cleanup global variables
	macp_globalExitCode = nil;
	macp_globalNewCustomValueData = nil;

	//if we didnt confirm then leave
	if (_exitCode isNotEqualTo 1) exitWith {};

	_formData params ["_type", "_name", "_displayFormat", "_defaultValueStr", "_parentFolder", "_visible", "_transferable", "_propagate"];

	//if name is empty dont save this
	if (_name isEqualTo "") exitWith {};

	_newEntry = "";

	_valid = true;
	if (_type isEqualTo "FOLDER") then
	{
		//folders only store whether they are transferable
		_newEntry = createHashMapFromArray [
			["folderTransferable", _transferable]
		];
	} else {
		//make sure default value is a valid number
		_valid = _defaultValueStr regexMatch "^\s*-?[0-9]+(\.[0-9]+)?\s*$";
		if (not _valid) exitWith {};

		//ensure display format is never empty so value formatting works
		if (_displayFormat isEqualTo "") then
		{
			_displayFormat = "%1";
		};

		_usableValue = parseNumber _defaultValueStr;

		//build value entry hashmap
		_newEntry = createHashMapFromArray [
			["displayFormat", _displayFormat],
			["valueVisible", _visible],
			["valueTransferable", _transferable],
			["valueParentFolder", _parentFolder],
			["value", _usableValue]
		];
	};

	if (not _valid) exitWith {};

	//save new custom value or folder (overwriting if already present)
	_workingHashmap set [_name, _newEntry];

	//propagate to all player profiles if requested
	if ((_workingDirName isEqualTo "defaultCustomValues") and _propagate) then
	{
		_players = _campaignHashmap get "players";
		{
			(_y get "customValues") set [_name, +_newEntry];
		} forEach _players;
	};

	saveProfileNamespace;

	//update the folder view
	[_display] call macp_core_fnc_updateFileBrowser;
};
