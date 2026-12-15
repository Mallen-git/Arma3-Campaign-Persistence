/*
	Author: Mallen

	Description:
		Starts up client services etc as needed

	Parameter(s):
		0: HASHMAP - All current campaign data

	Returns:
		None

	Examples:
		[macp_currentCampaignDataServer] call macp_core_fnc_clientInit;
*/
params [["_campaignManagerModule", "NOTSUPPLIED", [objNull]]];

//if not a dedi server dont need to pickup loadouts
if (not hasInterface) exitWith {};

//if no campaign data is sent from server something is wrong, lets wait it out
if (_campaignManagerModule isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Client init started with no campaign data sent")};

//get the raw campaign data assigned to variable
private _rawCampaignData = _campaignManagerModule getVariable ["macp_campaignData", "NOCAMPAIGNSFOUNDRIP"];

//upgrade save if needed, if upgrade failed abort
[_rawCampaignData] call macp_core_fnc_checkAndUpgradeSave;

//save data to global variable on local
macp_currentCampaignDataClient = +_rawCampaignData;
if ([] call macp_core_fnc_canSaveCampaignData) then
{
	private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
	if (_allCampaignData isEqualTo createHashMap) then
	{
		profileNamespace setVariable ["macp_clientAllCampaignData", _allCampaignData];
	};
	private _key = macp_currentCampaignDataClient get "key";
	_allCampaignData set [_key, macp_currentCampaignDataClient];
	saveProfileNamespace;
};

//wait until player unit and UID are available before initializing client services
[{
	(not (isNull player)) and { (getPlayerUID player) isNotEqualTo "" }
}, {
	//used to check if player is respawning on start (dont give default kit)
	mcap_initialRespawn = false;

	//create player profile if it doesnt exist
	[getPlayerUID player] remoteExec ["macp_core_fnc_createPlayerProfile", 2];

	//request server to give me loadout i should have
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentLoadout", 2];

	//request server to give me engineer and medic levels i should have
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEngineerLevel", 2];
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentMedicalLevel", 2];
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEODStatus", 2];

	//request server to give me medical status from last Op
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentMedicalStatus", 2];

	//request server to give me ration values from last Op
	[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentRationValues", 2];

	//init personal vault
	[getPlayerUID player] remoteExec ["macp_core_fnc_initPersonalVault", 2];

	//refresh local data if JIP as it will be old
	if (didJIP) then {[getPlayerUID player, "PLAYER"] remoteExec ["macp_core_fnc_sendUpdatedData", 2];};

	//init custom values
	[getPlayerUID player] remoteExec ["macp_core_fnc_initCustomValues", 2];

	//if admin, show admin menu
	if (((call BIS_fnc_admin) > 0) or isServer) then
	{
		[] call macp_core_fnc_showAdminMenu;
	};

	//add ace interaction to open Personal Vault
	private _condition =
	{
		private _result = false;
		if (isNil "macp_restrictPersonalVaultAreas") then
		{
			_result = true;
		} else {
			if (macp_restrictPersonalVaultAreas isEqualTo []) then
			{
				_result = true;
			} else {
				{
					private _area = _x getVariable ["objectArea", [100, 100, 0, false, 100]];
					//x,y,rot,whether its a rectangle,z

					private _areaPos = getPosASL _x;
					private _playerPos = getPosASL _player;
					private _arguments = [_areaPos];
					_arguments append _area;
					if (_playerPos inArea _arguments) then
					{
						_result = true;
					};
				} forEach macp_restrictPersonalVaultAreas;
			};
		};
		([_player, _target, []] call ace_common_fnc_canInteractWith) and (isNull objectParent _player) and (_result)
	};
	private _statement =
	{
		[getPlayerUID player] remoteExec ["macp_core_fnc_accessPersonalVault", 2];
	};
	private _action = ["openPersonalVault", "Open Personal Vault", "\a3\ui_f\data\igui\cfg\simpletasks\types\Container_ca.paa", _statement, _condition] call ace_interact_menu_fnc_createAction;
	[player, 1, ["ACE_SelfActions"], _action] call ace_interact_menu_fnc_addActionToObject;

	//set kit to default on respawn
	player addEventHandler ["Respawn", {
		params ["_unit", "_corpse"];
		if (mcap_initialRespawn) then
		{
			mcap_initialRespawn = false;
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentLoadout", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEngineerLevel", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentMedicalLevel", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEODStatus", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentMedicalStatus", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentRationValues", 2];
		} else {
			//request server to give me loadout i should have
			if (macp_defaultKit) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentLoadout", 2];
			} else {
				_unit setVariable ["macp_initialized", true, true];
			};

			//request server to give me engineer and medic levels i should have
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEngineerLevel", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentMedicalLevel", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentEODStatus", 2];
		};
	}];

	macp_initialStartTime = serverTime;

	//save kit to previous inventorys when killed
	player addEventHandler ["Killed", {
		params ["_unit", "_killer", "_instigator", "_useEffects", "_shot", "_real"];
		if (serverTime > (5 + macp_initialStartTime)) then
		{
			[{
				params ["_unit"];
				[getPlayerUID player, "DEATH", _unit] remoteExec ["macp_core_fnc_saveToPreviousInventorys", 2];
			}, [_unit], 0.1] call CBA_fnc_waitAndExecute;

			if (macp_defaultKit) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultLoadout", 2];
			};
			if (macp_setDefaultEngineerLevel) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultEngineerLevel", 2];
			};
			if (macp_setDefaultMedicalLevel) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultMedicalLevel", 2];
			};
			if (macp_setDefaultEOD) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultEODStatus", 2];
			};

			[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultMedicalStatus", 2];
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultRationValues", 2];

		} else {
			mcap_initialRespawn = true;
			macp_initialStartTime = -5;
		};
	}];

	//setup client to ask for data on autosave +/- 2 seconds to space out saves between players
	[{
		if (not ([] call macp_core_fnc_canSaveCampaignData)) exitWith {};
		[getPlayerUID player, "SAVER"] remoteExec ["macp_core_fnc_sendUpdatedData", 2];
	}, (macp_autoSaveTime - 2 + (random 4))] call CBA_fnc_addPerFrameHandler;
}, []] call CBA_fnc_waitUntilAndExecute;
