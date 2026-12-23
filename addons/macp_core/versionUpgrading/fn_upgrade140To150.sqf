/*
	Author: Mallen

	Description:
		Upgrades campaign data of version 1.4.0 to 1.5.0

	Parameter(s):
		0: HASHMAP - Hashmap of campaign data

	Returns:
		None

	Examples:
		[_hashmap] call macp_core_fnc_upgrade140To150;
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

//add personalGarage for each player
{
	if (not ("personalGarage" in _y)) then
	{
		_y set ["personalGarage", createHashMap];
	};
} forEach _playerList;

//set new version and sharedGarage at root
_saveFile set ["ver", [1,5,0]];
if (not ("sharedGarage" in _saveFile)) then
{
	_saveFile set ["sharedGarage", createHashMap];
};
