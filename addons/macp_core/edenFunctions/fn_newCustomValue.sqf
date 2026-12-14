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
private _popUpDisplay = _display createDisplay "macp_campaignManagerNewCustomValue";
private _typeCombo = _popUpDisplay displayCtrl 5341;
private _parentFolderCombo = _popUpDisplay displayCtrl 5348;
private _visibleCheckbox = _popUpDisplay displayCtrl 5350;
private _transferableCheckbox = _popUpDisplay displayCtrl 5352;
private _propagateLabel = _popUpDisplay displayCtrl 5353;
private _propagateCheckbox = _popUpDisplay displayCtrl 5354;

//populate type dropdown
private _valueIdx = _typeCombo lbAdd "Value";
_typeCombo lbSetData [_valueIdx, "VALUE"];
private _folderIdx = _typeCombo lbAdd "Folder";
_typeCombo lbSetData [_folderIdx, "FOLDER"];
_typeCombo lbSetCurSel 0;

//populate parent folder dropdown from existing folders
private _noneIdx = _parentFolderCombo lbAdd "None (Root)";
_parentFolderCombo lbSetData [_noneIdx, ""];
{
	if (not ("displayFormat" in _y)) then
	{
		private _idx = _parentFolderCombo lbAdd _x;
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
	private _popUp = ctrlParent _control;
	private _isValue = (_control lbData _lbCurSel) isEqualTo "VALUE";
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
	private _typeCombo = _display displayCtrl 5341;
	private _nameEdit = _display displayCtrl 5342;
	private _displayFormatEdit = _display displayCtrl 5344;
	private _defaultValueEdit = _display displayCtrl 5346;
	private _parentFolderCombo = _display displayCtrl 5348;
	private _visibleCheckbox = _display displayCtrl 5350;
	private _transferableCheckbox = _display displayCtrl 5352;
	private _propagateCheckbox = _display displayCtrl 5354;

	private _type = _typeCombo lbData (lbCurSel _typeCombo);
	private _name = ctrlText _nameEdit;
	private _displayFormat = ctrlText _displayFormatEdit;
	private _defaultValueStr = ctrlText _defaultValueEdit;
	private _parentFolder = _parentFolderCombo lbData (lbCurSel _parentFolderCombo);
	private _visible = cbChecked _visibleCheckbox;
	private _transferable = cbChecked _transferableCheckbox;
	private _propagate = cbChecked _propagateCheckbox;

	macp_globalExitCode = _exitCode;
	macp_globalNewCustomValueData = [_type, _name, _displayFormat, _defaultValueStr, _parentFolder, _visible, _transferable, _propagate];
}];

[_workingHashmap, _workingDirName, _campaignHashmap, _display] spawn {
	params ["_workingHashmap", "_workingDirName", "_campaignHashmap", "_display"];

	//wait until popup closes and grab user input
	waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

	private _exitCode = macp_globalExitCode;
	private _formData = macp_globalNewCustomValueData;

	//cleanup global variables
	macp_globalExitCode = nil;
	macp_globalNewCustomValueData = nil;

	//if we didnt confirm then leave
	if (_exitCode isNotEqualTo 1) exitWith {};

	_formData params ["_type", "_name", "_displayFormat", "_defaultValueStr", "_parentFolder", "_visible", "_transferable", "_propagate"];

	//if name is empty, reserved, or already exists dont save this
	if ((_name isEqualTo "") or (_name isEqualTo "customValueKey") or (_name in _workingHashmap)) exitWith {};

	private _newEntry = "";

	private _valid = true;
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

		private _usableValue = parseNumber _defaultValueStr;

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
		private _players = _campaignHashmap get "players";
		{
			(_y get "customValues") set [_name, +_newEntry];
		} forEach _players;
	};

	saveProfileNamespace;

	//update the folder view
	[_display] call macp_core_fnc_updateFileBrowser;
};
