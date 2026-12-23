/*
	Author: Mallen

	Description:
		Updates the file browser with the current file path

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updateFileBrowser;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

//used to translate key values to readable names, probably should be replaced by a string table...
private _displayNames = createHashMapFromArray [
	["key", "Campaign Key"],
	["players", "Players"],
	["defaultKit", "Default Kit"],
	["defaultEngineerLevel", "Default ACE Engineer Level"],
	["defaultMedicalLevel", "Default ACE Medic Level"],
	["defaultEODStatus", "Default EOD specialist status"],
	["defaultCustomValues", "Default Custom Values"],
	["ver", "Save Version"],
	["previousInventorys", "Previous Inventorys"],
	["previousInventory", "Previous Inventory"],
	["storageReason", "Storage Reason"],
	["currentInventory", "Current Inventory"],
	["lastUsedName", "Last Used Name"],
	["personalVault", "Personal Vault"],
	["playerEngineerLevel", "ACE Engineer Level"],
	["playerMedicalLevel", "ACE Medic Level"],
	["playerEODStatus", "EOD specialist status"],
	["medicalStatus", "Medical Status"],
	["customValues", "Custom Values"],
	["folderTransferable", "Folder Transferable"],
	["displayFormat", "Display Format"],
	["valueVisible", "Visible"],
	["valueTransferable", "Transferable"],
	["valueParentFolder", "Parent Folder"],
	["value", "Value"],
	["customValueKey", "Name (Key)"],
	["rationValues", "Ration Values (Thirst and Hunger)"],
	["sharedVault", "Shared Vault"],
	["personalGarage", "Personal Garage"],
	["sharedGarage", "Shared Garage"],
	["classname", "Vehicle Classname"],
	["fuel", "Fuel"],
	["damage", "Damage"],
	["hitPoints", "Hit Points"],
	["turretAmmo", "Turret Ammo"],
	["pylons", "Pylons"],
	["inventory", "Inventory"],
	["textures", "Textures"],
	["materials", "Materials"],
	["animations", "Animations"],
	["aceCargo", "ACE Cargo"],
	["supportCargo", "Support Cargo"],
	["uavData", "UAV Data"],
	["storedBy", "Stored By"],
	["storedTime", "Stored Time"]
];

private _listBox = _display displayCtrl 1500;
private _filePathText = _display displayCtrl 1002;

//get the file path
private _filePath = _display getVariable ["macp_filePath", []];

//get all the campaign data to traverse through
private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
private _workingHashmap = _allCampaignData;

//used for filling out file browser text
private _outputText = "    Home >> ";
private _playerUIDNext = false;

//for each step in the file path
{
	//stop traversal if the synthetic key item was double-clicked so it gets popped back off
	if (_x isEqualTo "customValueKey") exitWith
	{
		_workingHashmap = "";
	};

	//update the new folder we are working in
	private _data = _workingHashmap get _x;
	_workingHashmap = _data;

	//get display name of folder
	private _displayName = _displayNames getOrDefault [_x, _x];

	//if were expected the player UID make it look pretty to users organicaly
	if (_playerUIDNext) then
	{
		_displayName = (_workingHashMap get "lastUsedName") + " (" + _x + ")";
	};

	//if inside a garage folder show vehicle display name
	if ((_forEachIndex > 0) and {(_filePath select (_forEachIndex - 1)) in ["personalGarage", "sharedGarage"]}) then
	{
		private _vehClass = _workingHashMap getOrDefault ["classname", _x];
		private _cfgName = getText (configFile >> "CfgVehicles" >> _vehClass >> "displayName");
		if (_cfgName isEqualTo "") then {_cfgName = _vehClass;};
		_displayName = _cfgName + " (" + _x + ")";
	};

	//add the >> to signify the next item
	_outputText = _outputText + _displayName + " >> ";

	//if the next folder is for players let the next iteration know
	if (_x isEqualTo "players") then {_playerUIDNext = true;} else {_playerUIDNext = false;};
} forEach _filePath;

//if the last value in the file path is not a hashmap then delete it from the file path and save
if (typeName _workingHashMap isNotEqualTo "HASHMAP") exitWith
{
	_filePath deleteAt [-1];
	_display setVariable ["macp_filePath", _filePath];
};

_filePathText ctrlSetText _outputText;

//clear everything in the folder
lbClear _listBox;

//if inside a custom value or folder entry, add an editable Name (Key) item
if (count _filePath >= 3) then
{
	if ((_filePath select -2) in ["defaultCustomValues", "customValues"]) then
	{
		private _added = _listBox lbAdd "Name (Key)";
		_listBox lbSetData [_added, "customValueKey"];
	};
};

//add everything in the new folder with display names to look pretty and "..." for folders
{
	private _displayName = _displayNames getOrDefault [_x, _x];

	if (_playerUIDNext) then
	{
		_displayName = (_y get "lastUsedName") + " (" + _x + ")";
	};

	if ((_filePath isNotEqualTo []) and {(_filePath select -1) in ["personalGarage", "sharedGarage"]}) then
	{
		private _vehClass = _y getOrDefault ["classname", _x];
		private _cfgName = getText (configFile >> "CfgVehicles" >> _vehClass >> "displayName");
		if (_cfgName isEqualTo "") then {_cfgName = _vehClass;};
		_displayName = _cfgName + " (" + (_y getOrDefault ["storedTime", _x]) + ")";
	};

	if (typeName _y isEqualTo "HASHMAP") then
	{
		_displayName = _displayName + "...";
	};

	private _added = _listBox lbAdd _displayName;
	_listBox lbSetData [_added, _x];
} forEach _workingHashmap;

//make sure nothing is selected
_listBox lbSetCurSel -1;

//if we are at the root or a custom values folder then make sure the new button is allowed
private _allowNew = false;
if (_filePath isEqualTo []) then
{
	_allowNew = true;
} else {
	if ((_filePath select -1) in ["defaultCustomValues", "customValues"]) then
	{
		_allowNew = true;
	};
};

//disable all buttons until something is selected
private _buttonDelete = _display displayCtrl 2402;
private _buttonNew = _display displayCtrl 2403;
private _buttonEdit = _display displayCtrl 2404;
private _buttonExport = _display displayCtrl 2406;

_buttonDelete ctrlEnable false;
_buttonNew ctrlEnable _allowNew;
_buttonEdit ctrlEnable false;
_buttonExport ctrlEnable false;
