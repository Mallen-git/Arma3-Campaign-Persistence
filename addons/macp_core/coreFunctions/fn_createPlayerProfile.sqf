/*
	Author: Mallen

	Description:
		checks if player has a profile, if not, creates the players profile with the default kit set as their current loadout and name set

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		[player] call macp_core_fnc_createPlayerProfile;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_createPlayerProfile ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested create player profile with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//get the players hashmap, if player already has a profile update their last used name and leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (_requestedUID in _allPlayerProfiles) exitWith
{
	if (not (isNull _requestedUIDUnit)) then
	{
		[["players", _requestedUID, "lastUsedName"], name _requestedUIDUnit] call macp_core_fnc_recordDataChange;
	};
};

private _defaultEngineerLevel = macp_currentCampaignDataServer get "defaultEngineerLevel";
private _defaultMedicalLevel = macp_currentCampaignDataServer get "defaultMedicalLevel";
private _defaultEODStatus = macp_currentCampaignDataServer get "defaultEODStatus";

if (not isNull _requestedUIDUnit) then
{
	if (not macp_setEngineerLevel) then
	{
		_defaultEngineerLevel = _requestedUIDUnit getVariable ["ace_isEngineer", parseNumber (_requestedUIDUnit getUnitTrait "engineer")];
		if (_defaultEngineerLevel isEqualType true) then {_defaultEngineerLevel = parseNumber _defaultEngineerLevel};
	};
	if (not macp_setMedicalLevel) then
	{
		_defaultMedicalLevel = _requestedUIDUnit getVariable ["ace_medical_medicClass", parseNumber (_requestedUIDUnit getUnitTrait "medic")];
	};
	if (not macp_setEOD) then
	{
		_defaultEODStatus = [_requestedUIDUnit] call ace_common_fnc_isEOD;
	};
};

private _defaultKit = macp_currentCampaignDataServer get "defaultKit";

//if we are not using default kits simply get the current unit loadout
if (not macp_defaultKit) then
{
	_defaultKit = getUnitLoadout _requestedUIDUnit;
};

private _defaultCustomValues = +(macp_currentCampaignDataServer get "defaultCustomValues");

//define what the player profile looks like
private _defaultPlayerProfileArray = [
	["lastUsedName", "NONEFOUND"],
	["currentInventory", _defaultKit],
	["previousInventorys", createHashMap],
	["personalVault", [[],[],[],[]]],
	["personalGarage", createHashMap],
	["playerEngineerLevel", _defaultEngineerLevel],
	["playerMedicalLevel", _defaultMedicalLevel],
	["playerEODStatus", _defaultEODStatus],
	["medicalStatus", ""],
	["customValues", _defaultCustomValues],
	["rationValues", [0, 0]]
];
private _playerProfile = createHashMapFromArray _defaultPlayerProfileArray;

//if no unit assigned to UID throw warning, otherwise get the players name
if (isNull _requestedUIDUnit) then
{
	diag_log (text "MACP - Warning: Requested new player profile without a player object, name will not be correct")
} else {
	_playerProfile set ["lastUsedName", name _requestedUIDUnit];
};

//save the new player profile
[["players", _requestedUID], _playerProfile] call macp_core_fnc_recordDataChange;

//send updated campaign data to the new player so client has their profile
if (not (isNull _requestedUIDUnit)) then
{
	[_requestedUID, "PLAYER", false] call macp_core_fnc_sendUpdatedData;
};
