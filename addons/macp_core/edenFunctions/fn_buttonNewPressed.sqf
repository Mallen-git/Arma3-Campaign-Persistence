/*
	Author: Mallen

	Description:
		Handles what happens when the New button is pressed

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_buttonNewPressed;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

//get current folder
private _filePath = _display getVariable ["macp_filePath", []];
private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
private _workingHashmap = _allCampaignData;
private _workingDirName = "root";

{
	_workingHashmap = _workingHashmap get _x;
} forEach _filePath;

if (_filePath isNotEqualTo []) then
{
	_workingDirName = _filePath select -1;
};

//there are only a few areas where we should be putting in new shit, root, players, previous inventorys, and custom values
switch (_workingDirName) do
{
	case "root":
	{
		//open the display to change a single value and fill in the needed text
		private _popUpDisplay = _display createDisplay "macp_campaignManagerSingleValuePopup";
		private _title = _popUpDisplay displayCtrl 5340;
		private _text = _popUpDisplay displayCtrl 5341;

		_title ctrlSetText "MACP New Campaign";
		_text ctrlSetText "New campaign key?";

		//when the display is closed do some stuff
		_popUpDisplay displayAddEventHandler ["Unload",
		{
			params ["_display", "_exitCode"];

			//if not an acceptance then leave
			if (_exitCode isNotEqualTo 1) exitWith {};

			//get inputted key
			private _text = _display displayCtrl 5342;
			_text = ctrlText _text;

			//if key is empty dont save this
			if (_text isEqualTo "") exitWith {};

			//create the blank campaign if a campaign with this key does not already exist
			private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
			if (_text in _allCampaignData) exitWith {};
			profileNamespace setVariable ["macp_clientAllCampaignData", _allCampaignData];
			private _currentSaveFileVersion = [1,5,0];
			_allCampaignData set [_text, createHashMapFromArray [
				["key", _text],
				["players", createHashMap],
				["defaultKit", [[],[],[],[],[],[],"","",[],["","","","","",""]]],
				["defaultEngineerLevel", 0],
				["defaultMedicalLevel", 0],
				["defaultEODStatus", false],
				["defaultCustomValues", createHashMap],
				["sharedVault", [[],[],[],[]]],
				["sharedGarage", createHashMap],
				["ver", _currentSaveFileVersion]
			]];
			saveProfileNamespace;

			//update the folder view
			private _displayParent = displayParent _display;
			[_displayParent] call macp_core_fnc_updateFileBrowser;
		}]
	};
	case "defaultCustomValues";
	case "customValues":
	{
		//open the popup to create a new custom value or folder in the current directory
		private _campaignHashmap = _allCampaignData get (_filePath select 0);
		[_display, _workingHashmap, _workingDirName, _campaignHashmap] call macp_core_fnc_newCustomValue;
	};
	case "players":
	{
		//todo: this
	};
	case "previousInventorys":
	{
		//todo: this
	};
};
