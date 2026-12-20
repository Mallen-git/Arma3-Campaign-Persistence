/*
	Author: Mallen

	Description:
		Upgrades campaign data of version 1.0.1 to 1.3.0

	Parameter(s):
		0: HASHMAP - Hashmap of campaign data

	Returns:
		None

	Examples:
		[_hashmap] call macp_core_fnc_upgrade101To130;
*/
params[["_saveFile", createHashMap, [createHashMap]]];

//make sure the player list is there and is a hashmap
private _playerList = _saveFile getOrDefault ["players", "NONEFOUND"];
if (_playerList isEqualTo "NONEFOUND") exitWith {};
if (typeName _playerList isNotEqualTo "HASHMAP") exitWith {};

//make sure all of the items in the player list are also hashmaps
private _anyNotHashmaps = false;
{
	if (typeName _y isNotEqualTo "HASHMAP") then
	{
		_anyNotHashmaps = true;
		break;
	};
} forEach _playerList;

if (_anyNotHashmaps) exitWith {};

//add the following for each player
{
	_y set ["playerEngineerLevel", 0];
	_y set ["playerMedicalLevel", 0];
	_y set ["playerEODStatus", false];
	_y set ["medicalStatus", ""];
	_y set ["customValues", createHashMap];
	_y set ["rationValues", [0, 0]];
} forEach _playerList;

//set new version and the following for root items
_saveFile set ["ver", [1,3,0]];
_saveFile set ["defaultEngineerLevel", 0];
_saveFile set ["defaultMedicalLevel", 0];
_saveFile set ["defaultEODStatus", false];
_saveFile set ["defaultCustomValues", createHashMap];
