/*
	Author: Mallen

	Description:
		Prompts user to propagate a default custom value or folder change to all player profiles

	Parameter(s):
		0: DISPLAY - The display used for the campaign manager
		1: HASHMAP - The campaign hashmap containing player profiles
		2: STRING - Propagation mode ("EDIT", "RENAME", or "DELETE")
		3: STRING - Key name of the custom value or folder
		4: HASHMAP - Entry hashmap for the custom value or folder
		5: STRING - (Optional, default "") Previous key name when mode is "RENAME"

	Returns:
		None

	Examples:
		[_display, _campaignHashmap, "EDIT", "Money", _workingHashmap] call macp_core_fnc_propagateCustomValue;
*/
params [
	["_display", displayNull, [displayNull]],
	["_campaignHashmap", createHashMap, [createHashMap]],
	["_mode", "", [""]],
	["_entryKey", "", [""]],
	["_entryData", createHashMap, [createHashMap]],
	["_oldKey", "", [""]]
];

//no display or key? nothing to propagate
if (isNull _display) exitWith {};
if (_entryKey isEqualTo "") exitWith {};

//create the pop-up to confirm propagation
_popUpDisplay = _display createDisplay "macp_campaignManagerConfirmPropagate";
_text = _popUpDisplay displayCtrl 5341;

//set confirmation text based on propagation action
switch (_mode) do
{
	case "EDIT":
	{
		_text ctrlSetText (format ["Propagate changes to ""%1"" to all player profiles?", _entryKey]);
	};
	case "RENAME":
	{
		_text ctrlSetText (format ["Propagate rename ""%1"" -> ""%2"" to all player profiles?", _oldKey, _entryKey]);
	};
	case "DELETE":
	{
		_text ctrlSetText (format ["Propagate deletion of ""%1"" to all player profiles?", _entryKey]);
	};
};

//use these to take advantage of default exitcodes and keep variables local
macp_globalExitCode = "NOTSET";
_popUpDisplay displayAddEventHandler ["Unload",
{
	params ["_display", "_exitCode"];
	macp_globalExitCode = _exitCode;
}];

[_campaignHashmap, _mode, _entryKey, _entryData, _oldKey] spawn {
	params ["_campaignHashmap", "_mode", "_entryKey", "_entryData", "_oldKey"];

	//wait until confirm dialog closes
	waitUntil {macp_globalExitCode isNotEqualTo "NOTSET"};

	_exitCode = macp_globalExitCode;
	macp_globalExitCode = nil;

	//if exit code is not ok then leave
	if (_exitCode isNotEqualTo 1) exitWith {};

	_players = _campaignHashmap get "players";
	_isFolder = not ("displayFormat" in _entryData);

	switch (_mode) do
	{
		case "EDIT":
		{
			//overwrite each players copy of this custom value or folder
			{
				(_y get "customValues") set [_entryKey, +_entryData];
			} forEach _players;
		};
		case "RENAME":
		{
			//move entry to the new key on each player and update folder references if needed
			{
				_playerCustomValues = _y get "customValues";
				_playerCustomValues set [_entryKey, +_entryData];
				_playerCustomValues deleteAt _oldKey;

				if (_isFolder) then
				{
					{
						if ("displayFormat" in _y) then
						{
							if ((_y get "valueParentFolder") isEqualTo _oldKey) then
							{
								_y set ["valueParentFolder", _entryKey];
							};
						};
					} forEach _playerCustomValues;
				};
			} forEach _players;
		};
		case "DELETE":
		{
			//remove entry from each player and clear parent folder references if a folder was deleted
			{
				_playerCustomValues = _y get "customValues";
				_playerCustomValues deleteAt _entryKey;

				if (_isFolder) then
				{
					{
						if ("displayFormat" in _y) then
						{
							if ((_y get "valueParentFolder") isEqualTo _entryKey) then
							{
								_y set ["valueParentFolder", ""];
							};
						};
					} forEach _playerCustomValues;
				};
			} forEach _players;
		};
	};

	saveProfileNamespace;
};
