/*
	Author: Mallen

	Description:
		Handles what happens when the Edit button is pressed

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_buttonEditPressed;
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

//these items can be opened in the ace arsenal for editing
private _arsenalItems = ["currentInventory", "defaultKit", "previousInventory"];

//if the selected data is an aresnal item
if (_selData in _arsenalItems) then
{
	//global variable to detect when the aresenal is closed
	macp_arsenalClosed = false;

	//dont show were creating the dummy unit to aresenal on to
	ignore3DENHistory {
		macp_dummy = create3DENEntity ["Object", "B_Soldier_F", [0,0,100000]];
	};

	//get the current kit assigned to the key
	private _value = _workingHashmap get _selData;

	[_display, _value] spawn
	{
		params ["_display", "_value"];
		//close the UI
		_display closeDisplay 1;

		//wait until we are back in the eden interface
		waitUntil {not (isNull (findDisplay 313))};

		//if array is empty then usually its asking for kit on the unit the player is assigned to
		//since we don't have that we just use an empty kit
		if (_value isEqualTo []) then
		{
			_value = [[],[],[],[],[],[],"","",[],["","","","","",""]];
		};

		//set the dummys loadout to the current value
		macp_dummy setUnitLoadout _value;

		//set the dummy as selected for ace to save the kit to after editing
		ignore3DENHistory {
			set3DENSelected [macp_dummy];
		};

		//open the aresenal for the dummy
		[macp_dummy, macp_dummy, true] call ace_arsenal_fnc_openBox;
	};

	//detect when the aresenal is closed
	private _ehID = ["ace_arsenal_displayClosed", {macp_arsenalClosed = true;}] call CBA_fnc_addEventHandler;

	[_ehID, _workingHashmap, _selData, _filePath] spawn
	{
		params["_ehID", "_workingHashmap", "_selData", "_filePath"];

		waitUntil {macp_arsenalClosed};

		//get the loadout saved to the dummy and save it to the key
		private _unitLoadout = getUnitLoadout macp_dummy;
		_workingHashMap set [_selData, _unitLoadout];

		saveProfileNamespace;

		//delete the dummy
		ignore3DENHistory {
			delete3DENEntities [macp_dummy];
		};

		//remove the event handeler and clean up global variables
		["ace_arsenal_displayClosed", _ehID] call CBA_fnc_removeEventHandler;
		macp_arsenalClosed = nil;
		macp_dummy = nil;

		//open the campaign manager back to the place it was previously
		[_filePath] call macp_core_fnc_openCampaignManager;
	};

//selected data is NOT an aresenal item
} else {
	//get the current value, or the entry key name if editing the synthetic customValueKey item
	private _value = _workingHashmap get _selData;
	if (_selData isEqualTo "customValueKey") then
	{
		_value = _filePath select -1;
	};

	//if its a hashmap we just want to go to its folder structure, not actually edit it
	if (typeName _value isEqualTo "HASHMAP") exitWith
	{
		_filePath pushBack _selData;
		_display setVariable ["macp_filePath", _filePath];
		[_display] call macp_core_fnc_updateFileBrowser;
	};

	//if they are changing campaign key handle it differently as many things need to happen
	if (_selData isEqualTo "key") then
	{
		//open the display to change a single value and fill in the needed text and default values
		private _popUpDisplay = _display createDisplay "macp_campaignManagerSingleValuePopup";
		private _title = _popUpDisplay displayCtrl 5340;
		private _text = _popUpDisplay displayCtrl 5341;
		private _txtValue = _popUpDisplay displayCtrl 5342;

		_title ctrlSetText "MACP Edit Campaign Key";
		_text ctrlSetText "New campaign key?";
		_txtValue ctrlSetText _value;

		//used to preserve locality, get the new value and exit code when pop-up closes
		macp_globalExitCode = "NOTSET";
		macp_globalValue = "";
		_popUpDisplay displayAddEventHandler ["Unload",
		{
			params ["_display", "_exitCode"];
			private _txtValue = _display displayCtrl 5342;
			private _value = ctrlText _txtValue;
			macp_globalExitCode = _exitCode;
			macp_globalValue = _value;
		}];

		[_value, _workingHashmap, _display] spawn {
			params ["_value", "_workingHashmap", "_display"];

			waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

			private _exitCode = macp_globalExitCode;
			private _newValue = macp_globalValue;
			macp_globalExitCode = nil;
			macp_globalValue = nil;

			//if we didnt confirm them leave
			if (_exitCode isNotEqualTo 1) exitWith {};

			//check for same value
			if (_newValue isEqualTo _value) exitWith {};

			//check for empty string
			if (_newValue isEqualTo "") exitWith {};

			//get all campaign data
			private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];

			private _existingItem = _allCampaignData getOrDefault [_newValue, false];

			//check for existing campaign
			if (_existingItem isNotEqualTo false) exitWith {};

			//set the new key as needed, delete the old entry as no longer needed
			_allCampaignData set [_newValue, _workingHashmap];
			_workingHashmap set ["key", _newValue];
			_allCampaignData deleteAt _value;

			saveProfileNamespace;

			//update the folder view
			_display setVariable ["macp_filePath", []];
			[_display] call macp_core_fnc_updateFileBrowser;
		};
	};

	if (_selData in ["playerEODStatus", "defaultEODStatus"]) then
	{
		//open the display to change a single value and fill in the needed text and default values
		private _popUpDisplay = _display createDisplay "macp_campaignManagerDropdownPopup";
		private _title = _popUpDisplay displayCtrl 5340;
		private _text = _popUpDisplay displayCtrl 5341;
		private _lb = _popUpDisplay displayCtrl 5342;

		_title ctrlSetText "MACP Edit EOD Status";
		_text ctrlSetText "New value?";

		private _rowTrue = _lb lbAdd "True";
		_lb lbSetValue [_rowTrue, 1];
		private _rowFalse = _lb lbAdd "False";
		_lb lbSetValue [_rowFalse, 0];

		if (_value) then
		{
			_lb lbSetCurSel _rowTrue;
		} else {
			_lb lbSetCurSel _rowFalse;
		};


		//used to preserve locality, get the new value and exit code when pop-up closes
		macp_globalExitCode = "NOTSET";
		macp_globalValue = "";
		_popUpDisplay displayAddEventHandler ["Unload",
		{
			params ["_display", "_exitCode"];
			private _lb = _display displayCtrl 5342;
			private _value = _lb lbValue (lbCurSel _lb);
			macp_globalExitCode = _exitCode;
			macp_globalValue = _value;
		}];

		[_selData, _workingHashmap, _display] spawn {
			params ["_selData", "_workingHashmap", "_display"];

			waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

			private _exitCode = macp_globalExitCode;
			private _value = macp_globalValue;
			macp_globalExitCode = nil;
			macp_globalValue = nil;

			//if we didnt confirm them leave
			if (_exitCode isNotEqualTo 1) exitWith {};

			//parse new value
			private _usableValue = false;
			if (_value isEqualTo 1) then
			{
				_usableValue = true;
			};

			//set new data
			_workingHashmap set [_selData, _usableValue];

			saveProfileNamespace;

			//update the folder view
			[_display] call macp_core_fnc_updateFileBrowser;
		};
	};

	if (_selData in ["defaultEngineerLevel", "defaultMedicalLevel", "playerEngineerLevel", "playerMedicalLevel"]) then
	{
		//open the display to change a single value and fill in the needed text and default values
		private _popUpDisplay = _display createDisplay "macp_campaignManagerDropdownPopup";
		private _title = _popUpDisplay displayCtrl 5340;
		private _text = _popUpDisplay displayCtrl 5341;
		private _lb = _popUpDisplay displayCtrl 5342;

		_title ctrlSetText "MACP Edit Engineer or Medical Value";
		_text ctrlSetText "New value?";

		private _row0 = _lb lbAdd "0";
		_lb lbSetValue [_row0, 0];
		private _row1 = _lb lbAdd "1";
		_lb lbSetValue [_row1, 1];
		private _row2 = _lb lbAdd "2";
		_lb lbSetValue [_row2, 2];

		switch (_value) do
		{
			case 0:
			{
				_lb lbSetCurSel _row0;
			};
			case 1:
			{
				_lb lbSetCurSel _row1;
			};
			case 2:
			{
				_lb lbSetCurSel _row2;
			};
		};


		//used to preserve locality, get the new value and exit code when pop-up closes
		macp_globalExitCode = "NOTSET";
		macp_globalValue = "";
		_popUpDisplay displayAddEventHandler ["Unload",
		{
			params ["_display", "_exitCode"];
			private _lb = _display displayCtrl 5342;
			private _value = _lb lbValue (lbCurSel _lb);
			macp_globalExitCode = _exitCode;
			macp_globalValue = _value;
		}];

		[_selData, _workingHashmap, _display] spawn {
			params ["_selData", "_workingHashmap", "_display"];

			waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

			private _exitCode = macp_globalExitCode;
			private _usableValue = macp_globalValue;
			macp_globalExitCode = nil;
			macp_globalValue = nil;

			//if we didnt confirm them leave
			if (_exitCode isNotEqualTo 1) exitWith {};

			//set new data
			_workingHashmap set [_selData, _usableValue];

			saveProfileNamespace;

			//update the folder view
			[_display] call macp_core_fnc_updateFileBrowser;
		};
	};

	//handle editing custom value or folder properties inside defaultCustomValues or a players customValues
	if (count _filePath >= 3) then
	{
		if ((_filePath select -2) in ["defaultCustomValues", "customValues"]) then
		{
			private _isDefaultCustomValue = (_filePath select -2) isEqualTo "defaultCustomValues";
			private _campaignHashmap = _allCampaignData get (_filePath select 0);

			//get the parent customValues/defaultCustomValues hashmap for key renames and folder listings
			private _parentCustomValues = _allCampaignData;
			{
				_parentCustomValues = _parentCustomValues get _x;
			} forEach (_filePath select [0, (count _filePath) - 1]);

			//determine whether this field uses a dropdown popup or text input popup
			private _isDropdown = _selData in ["valueVisible", "valueTransferable", "folderTransferable", "valueParentFolder"];
			private _dialogClass = "macp_campaignManagerSingleValuePopup";
			if (_isDropdown) then
			{
				_dialogClass = "macp_campaignManagerDropdownPopup";
			};

			//open the popup and grab its controls
			private _popUpDisplay = _display createDisplay _dialogClass;
			private _title = _popUpDisplay displayCtrl 5340;
			private _text = _popUpDisplay displayCtrl 5341;
			private _inputCtrl = _popUpDisplay displayCtrl 5342;

			//populate popup title, prompt, and current value based on the field being edited
			switch (_selData) do
			{
				case "customValueKey":
				{
					_title ctrlSetText "MACP Edit Custom Value Name";
					_text ctrlSetText "New name?";
					_inputCtrl ctrlSetText _value;
				};
				case "displayFormat":
				{
					_title ctrlSetText "MACP Edit Display Format";
					_text ctrlSetText "New display format? (use %1 for value)";
					_inputCtrl ctrlSetText _value;
				};
				case "value":
				{
					_title ctrlSetText "MACP Edit Custom Value";
					_text ctrlSetText "New numeric value?";
					_inputCtrl ctrlSetText (str _value);
				};
				case "valueVisible";
				case "valueTransferable";
				case "folderTransferable":
				{
					private _boolTitles = createHashMapFromArray [
						["valueVisible", "MACP Edit Value Visible"],
						["valueTransferable", "MACP Edit Value Transferable"],
						["folderTransferable", "MACP Edit Folder Transferable"]
					];
					_title ctrlSetText (_boolTitles get _selData);
					_text ctrlSetText "Select new value:";

					//populate true/false options and select current state
					private _trueIdx = _inputCtrl lbAdd "True";
					_inputCtrl lbSetData [_trueIdx, "true"];
					private _falseIdx = _inputCtrl lbAdd "False";
					_inputCtrl lbSetData [_falseIdx, "false"];

					private _selIndex = 1;
					if (_value) then
					{
						_selIndex = 0;
					};
					_inputCtrl lbSetCurSel _selIndex;
				};
				case "valueParentFolder":
				{
					_title ctrlSetText "MACP Edit Parent Folder";
					_text ctrlSetText "Select parent folder:";

					//populate root option plus all folders in this customValues hashmap
					private _noneIdx = _inputCtrl lbAdd "None (Root)";
					_inputCtrl lbSetData [_noneIdx, ""];
					private _selectedIndex = 0;

					{
						if (not ("displayFormat" in _y)) then
						{
							private _idx = _inputCtrl lbAdd _x;
							_inputCtrl lbSetData [_idx, _x];
							if (_x isEqualTo _value) then
							{
								_selectedIndex = _idx;
							};
						};
					} forEach _parentCustomValues;
					_inputCtrl lbSetCurSel _selectedIndex;
				};
			};

			//used to preserve locality, get the new value and exit code when pop-up closes
			macp_globalExitCode = "NOTSET";
			macp_globalValue = "";
			if (_isDropdown) then
			{
				_popUpDisplay displayAddEventHandler ["Unload",
				{
					params ["_display", "_exitCode"];
					private _combo = _display displayCtrl 5342;
					macp_globalExitCode = _exitCode;
					macp_globalValue = _combo lbData (lbCurSel _combo);
				}];
			} else {
				_popUpDisplay displayAddEventHandler ["Unload",
				{
					params ["_display", "_exitCode"];
					private _txtValue = _display displayCtrl 5342;
					macp_globalExitCode = _exitCode;
					macp_globalValue = ctrlText _txtValue;
				}];
			};

			[_selData, _value, _workingHashmap, _parentCustomValues, _filePath, _display, _isDefaultCustomValue, _campaignHashmap] spawn {
				params ["_selData", "_oldValue", "_workingHashmap", "_parentCustomValues", "_filePath", "_display", "_isDefaultCustomValue", "_campaignHashmap"];

				//wait until popup closes
				waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

				private _exitCode = macp_globalExitCode;
				private _newValue = macp_globalValue;

				//cleanup global variables
				macp_globalExitCode = nil;
				macp_globalValue = nil;

				//if we didnt confirm then leave
				if (_exitCode isNotEqualTo 1) exitWith {};

				private _propagateMode = "EDIT";
				private _entryKey = _filePath select -1;
				private _changed = false;

				//validate and apply the new value based on which field was edited
				switch (_selData) do
				{
					case "customValueKey":
					{
						if ((_newValue isNotEqualTo "") and (_newValue isNotEqualTo _oldValue) and (_newValue isNotEqualTo "customValueKey") and (not (_newValue in _parentCustomValues))) then
						{
							//move entry to the new key in the parent hashmap
							_parentCustomValues set [_newValue, _workingHashmap];
							_parentCustomValues deleteAt _oldValue;

							//if a folder was renamed, update any child values pointing to the old folder name
							if (not ("displayFormat" in _workingHashmap)) then
							{
								{
									if ("displayFormat" in _y) then
									{
										if ((_y get "valueParentFolder") isEqualTo _oldValue) then
										{
											_y set ["valueParentFolder", _newValue];
										};
									};
								} forEach _parentCustomValues;
							};

							//update file path so browser stays inside the renamed entry
							_filePath set [(count _filePath) - 1, _newValue];
							_display setVariable ["macp_filePath", _filePath];
							_propagateMode = "RENAME";
							_entryKey = _newValue;
							_changed = true;
						};
					};
					case "displayFormat":
					{
						if (_newValue isNotEqualTo "") then
						{
							_workingHashmap set [_selData, _newValue];
							_changed = true;
						};
					};
					case "value":
					{
						//make sure input is a valid number (supports negatives and decimals)
						if (_newValue regexMatch "^\s*-?[0-9]+(\.[0-9]+)?\s*$") then
						{
							_workingHashmap set [_selData, parseNumber _newValue];
							_changed = true;
						};
					};
					case "valueVisible";
					case "valueTransferable";
					case "folderTransferable":
					{
						_workingHashmap set [_selData, (_newValue isEqualTo "true")];
						_changed = true;
					};
					case "valueParentFolder":
					{
						_workingHashmap set [_selData, _newValue];
						_changed = true;
					};
				};

				if (not _changed) exitWith {};

				saveProfileNamespace;

				//update the folder view
				[_display] call macp_core_fnc_updateFileBrowser;

				//offer to propagate change to all player profiles if editing defaultCustomValues
				if (_isDefaultCustomValue) then
				{
					[_display, _campaignHashmap, _propagateMode, _entryKey, _workingHashmap, _oldValue, _selData] call macp_core_fnc_propagateCustomValue;
				};
			};
		};
	};
};
