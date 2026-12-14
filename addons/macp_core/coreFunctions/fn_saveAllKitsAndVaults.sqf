/*
	Author: Mallen

	Description:
		saves all players kits and vaults, saves to profile namespace

	Parameter(s):
		None

	Returns:
		None

	Examples:
		call macp_core_fnc_saveAllKitsAndVaults;
*/

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_saveAllKitsAndVaults ran on client, not server")};

//get all current players profiles
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";

[] call macp_core_fnc_saveSharedVault;

{
	private _playerUID = _x;
	private _playerProfile = _y;

	//save players vault (handles people not on server gracefully)
	[_playerUID] call macp_core_fnc_savePersonalVault;

	private _playerUnit = _playerUID call BIS_fnc_getUnitByUID;

	//cannot save a units loadout if not on the server, dead, or not yet initialized
	if ((isNull _playerUnit) or (not (alive _playerUnit)) or (not (_playerUnit getVariable ["macp_initialized", false]))) then {continue;};

	//update last used name
	_playerProfile set ["lastUsedName", name _playerUnit];

	//get player inventory and save
	private _playerLoadout = getUnitLoadout _playerUnit;
	_playerProfile set ["currentInventory", _playerLoadout];

	//get misc player statuses and trainings
	private _engineerLevel = _playerUnit getVariable ["ace_isEngineer", parseNumber (_playerUnit getUnitTrait "engineer")];
	private _medicLevel = _playerUnit getVariable ["ace_medical_medicClass", parseNumber (_playerUnit getUnitTrait "medic")];
	private _eodStatus = [_playerUnit] call ace_common_fnc_isEOD;
	private _medicalStatus = [_playerUnit] call ace_medical_fnc_serializeState;
	private _rationValues = [(_playerUnit getVariable ["acex_field_rations_thirst", 0]), (_playerUnit getVariable ["acex_field_rations_hunger", 0])];

	//save misc player statuses and trainings
	_playerProfile set ["playerEngineerLevel", _engineerLevel];
	_playerProfile set ["playerMedicalLevel", _medicLevel];
	_playerProfile set ["playerEODStatus", _eodStatus];
	_playerProfile set ["medicalStatus", _medicalStatus];
	_playerProfile set ["rationValues", _rationValues];

} forEach _allPlayerProfiles;

saveProfileNamespace;
