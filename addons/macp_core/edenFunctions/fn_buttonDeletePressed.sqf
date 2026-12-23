/*
	Author: Mallen

	Description:
		Handles what happens when the Delete button is pressed

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_buttonDeletePressed;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _listBox = _display displayCtrl 1500;

//get what was selected
private _selIndx = lbCurSel _listBox;

//if nothing selected exit
if (_selIndx isEqualTo -1) exitWith {};

private _selData = _listBox lbData _selIndx;

//get current folder
private _filePath = _display getVariable ["macp_filePath", []];
private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
private _workingHashmap = _allCampaignData;

{
	_workingHashmap = _workingHashmap get _x;
} forEach _filePath;

//create the pop-up to delete the data
private _popUpDisplay = _display createDisplay "macp_campaignManagerConfirmDelete";
private _text = _popUpDisplay displayCtrl 5341;

//set the text to reference actual data key
_text ctrlSetText ("Are you sure you want to delete " + _selData + "?");

//use these to take advantage of default exitcodes and keep variables local
macp_globalExitCode = "NOTSET";
_popUpDisplay displayAddEventHandler ["Unload",
{
	params ["_display", "_exitCode"];
	macp_globalExitCode = _exitCode;
}];

//cannot use CBA in UI, wait in this spawn instead
[_selData, _workingHashmap, _display, _filePath, _allCampaignData] spawn {
	params ["_selData", "_workingHashmap", "_display", "_filePath", "_allCampaignData"];

	waitUntil {macp_globalExitCode isNotEqualTo "NOTSET";};

	private _exitCode = macp_globalExitCode;
	macp_globalExitCode = nil;

	//if exit code is not ok then leave
	if (_exitCode isNotEqualTo 1) exitWith {};

	//these options dont delete the item, just the stuff in the item
	private _itemDeleteOptions = ["currentInventory", "personalVault", "medicalStatus", "rationValues", "sharedVault", "personalGarage", "sharedGarage"];

	//track whether we are deleting an entry inside defaultCustomValues or customValues
	private _deletedCustomValueData = createHashMap;
	private _isCustomValuesFolder = false;
	if (count _filePath >= 2) then
	{
		if ((_filePath select -1) in ["defaultCustomValues", "customValues"]) then
		{
			_isCustomValuesFolder = true;
		};
	};

	//delete data
	if (_selData in _itemDeleteOptions) then
	{
		switch (_selData) do
		{
			case "currentInventory":
			{
				//set players inventory to empty
				_workingHashmap set [_selData, [[],[],[],[],[],[],"","",[],["","","","","",""]]];
			};
			case "personalVault":
			{
				//set players vault to empty
				_workingHashmap set [_selData, [[],[],[],[]]];
			};
			case "sharedVault":
			{
				//set shared vault to empty
				_workingHashmap set [_selData, [[],[],[],[]]];
			};
			case "medicalStatus":
			{
				//set players status to optimal
				_workingHashmap set [_selData, ""];
			};
			case "rationValues":
			{
				//set players vault to empty
				_workingHashmap set [_selData, [0, 0]];
			};
			case "personalGarage":
			{
				//set players personal garage to empty
				_workingHashmap set [_selData, createHashMap];
			};
			case "sharedGarage":
			{
				//set shared garage to empty
				_workingHashmap set [_selData, createHashMap];
			};
		};
	} else {
		//keep a copy of the entry before deletion so propagation knows whether it was a folder
		if (_isCustomValuesFolder) then
		{
			_deletedCustomValueData = _workingHashmap get _selData;
		};
		_workingHashmap deleteAt _selData;

		//if a custom value folder was deleted, clear any child values referencing it
		if (_isCustomValuesFolder and (not ("displayFormat" in _deletedCustomValueData))) then
		{
			{
				if ("displayFormat" in _y) then
				{
					if ((_y get "valueParentFolder") isEqualTo _selData) then
					{
						_y set ["valueParentFolder", ""];
					};
				};
			} forEach _workingHashmap;
		};
	};
	saveProfileNamespace;

	//update the folder view
	[_display] call macp_core_fnc_updateFileBrowser;

	//offer to propagate deletion to all player profiles when deleting from defaultCustomValues
	if (count _filePath >= 2) then
	{
		if ((_filePath select -1) isEqualTo "defaultCustomValues") then
		{
			private _campaignHashmap = _allCampaignData get (_filePath select 0);
			[_display, _campaignHashmap, "DELETE", _selData, _deletedCustomValueData] call macp_core_fnc_propagateCustomValue;
		};
	};
};
