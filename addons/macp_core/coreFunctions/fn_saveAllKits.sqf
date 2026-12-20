/*
	Author: Mallen

	Description:
		saves all players kits, saves to profile namespace

	Parameter(s):
		None

	Returns:
		None

	Examples:
		call macp_core_fnc_saveAllKits;
*/

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_saveAllKits ran on client, not server")};

//get all current players profiles
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";

{
	private _playerUID = _x;
	private _playerProfile = _y;

	[_playerUID, false] call macp_core_fnc_savePersonalVault;

	private _playerUnit = _playerUID call BIS_fnc_getUnitByUID;

	//cannot save a units loadout if not on the server, dead, or not yet initialized
	if ((isNull _playerUnit) or (not (alive _playerUnit)) or (not (_playerUnit getVariable ["macp_initialized", false]))) then {continue;};

	//update last used name
	[["players", _playerUID, "lastUsedName"], name _playerUnit, false] call macp_core_fnc_recordDataChange;

	//get player inventory and save
	private _playerLoadout = getUnitLoadout _playerUnit;
	[["players", _playerUID, "currentInventory"], _playerLoadout, false] call macp_core_fnc_recordDataChange;

	//get misc player statuses and trainings
	private _engineerLevel = _playerUnit getVariable ["ace_isEngineer", parseNumber (_playerUnit getUnitTrait "engineer")];
	if (_engineerLevel isEqualType true) then {_engineerLevel = parseNumber _engineerLevel};
	private _medicLevel = _playerUnit getVariable ["ace_medical_medicClass", parseNumber (_playerUnit getUnitTrait "medic")];
	private _eodStatus = [_playerUnit] call ace_common_fnc_isEOD;
	private _medicalStatus = [_playerUnit] call ace_medical_fnc_serializeState;
	private _rationValues = [(_playerUnit getVariable ["acex_field_rations_thirst", 0]), (_playerUnit getVariable ["acex_field_rations_hunger", 0])];

	//save misc player statuses and trainings
	if (macp_setEngineerLevel) then
	{
		[["players", _playerUID, "playerEngineerLevel"], _engineerLevel, false] call macp_core_fnc_recordDataChange;
	};
	if (macp_setMedicalLevel) then
	{
		[["players", _playerUID, "playerMedicalLevel"], _medicLevel, false] call macp_core_fnc_recordDataChange;
	};
	if (macp_setEOD) then
	{
		[["players", _playerUID, "playerEODStatus"], _eodStatus, false] call macp_core_fnc_recordDataChange;
	};
	if (macp_saveMedicalStatus) then
	{
		[["players", _playerUID, "medicalStatus"], _medicalStatus, false] call macp_core_fnc_recordDataChange;
	};
	if (macp_saveRationStatus) then
	{
		[["players", _playerUID, "rationValues"], _rationValues, false] call macp_core_fnc_recordDataChange;
	};
} forEach _allPlayerProfiles;

[false] call macp_core_fnc_saveSharedVault;

saveProfileNamespace;
