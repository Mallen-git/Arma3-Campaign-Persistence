/*
	Author: Mallen

	Description:
		looks at campaign data and checks the version, if it needs to be updated do so via child scripts

	Parameter(s):
		0: HASHMAP - (Optional, default is all campaign data stored) Hashmap of campaign data

	Returns:
		None

	Examples:
		[_hashmap] call macp_core_fnc_checkAndUpgradeSave;
*/
params[["_saveFile", createHashMap, [createHashMap]]];

//check whether savefile is empty, if yes get all save files
private _workingSaves = createHashMapFromArray [["default", _saveFile]];
if (_saveFile isEqualTo createHashMap) then
{
	_workingSaves = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
};

{
	private _workingSave = _y;
	private _currentVersion = _workingSave getOrDefault ["ver", "NONEFOUND"];

	//no save version found? get outta here
	if (_currentVersion isEqualTo "NONEFOUND") then {diag_log (text "MACP - ERROR: Save file upgrade requested but save file has no version"); continue;};

	private _currentSaveFileVersion = [1,5,0];

	//the hashmap is up to date, we can leave
	if (_currentVersion isEqualTo _currentSaveFileVersion) then {continue;};

	//if array is the wrong size thats an issue
	if (typeName _currentVersion isNotEqualTo "ARRAY") then {diag_log (text "MACP - ERROR: Save file upgrade requested but save files version is not an array"); continue;};

	//if array is the wrong size thats an issue
	if ((count _currentSaveFileVersion) isNotEqualTo (count _currentVersion)) then {diag_log (text "MACP - ERROR: Save file upgrade requested but save files version has too many elements"); continue;};

	//make sure everything in the array is a number
	private _notInts = false;
	{
		if (typeName _x isNotEqualTo "SCALAR") then
		{
			_notInts = true;
			break;
		};
	} forEach _currentVersion;

	if (_notInts) then {diag_log (text "MACP - ERROR: Save file upgrade requested but save files version does not contain only numbers"); continue;};

	//check if the version is actually higher than the current mod version
	private _tooNew = false;
	private _foundBig = false;

	{
		if ((_x > (_currentSaveFileVersion select _forEachIndex)) and (not _foundBig)) then
		{
			_tooNew = true;
			break;
		};
		if (_x < (_currentSaveFileVersion select _forEachIndex)) then
		{
			_foundBig = true;
		};
	} forEach _currentVersion;

	if (_tooNew) then {diag_log (text "MACP - ERROR: Save file upgrade requested but save files version is newer than the current mod version"); continue;};

	//error checking done, lets do this

	if (_currentVersion isEqualTo [1,0,1]) then {_currentVersion = [1,3,0]; [_workingSave] call macp_core_fnc_upgrade101To130;};
	private _changedVersion = _workingSave get "ver";
	if (_currentVersion isNotEqualTo _changedVersion) then {diag_log (text "MACP - ERROR: Save file upgrade failed, could not upgrade 1.0.1 to 1.3.0"); continue;};

	if (_currentVersion isEqualTo [1,3,0]) then {_currentVersion = [1,4,0]; [_workingSave] call macp_core_fnc_upgrade130To140;};
	_changedVersion = _workingSave get "ver";
	if (_currentVersion isNotEqualTo _changedVersion) then {diag_log (text "MACP - ERROR: Save file upgrade failed, could not upgrade 1.3.0 to 1.4.0"); continue;};

	if (_currentVersion isEqualTo [1,4,0]) then {_currentVersion = [1,5,0]; [_workingSave] call macp_core_fnc_upgrade140To150;};
	_changedVersion = _workingSave get "ver";
	if (_currentVersion isNotEqualTo _changedVersion) then {diag_log (text "MACP - ERROR: Save file upgrade failed, could not upgrade 1.4.0 to 1.5.0"); continue;};

} forEach _workingSaves;

saveProfileNamespace;
