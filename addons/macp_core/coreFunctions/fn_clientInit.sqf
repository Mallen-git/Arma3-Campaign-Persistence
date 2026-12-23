/*
	Author: Mallen

	Description:
		Starts up client services etc as needed

	Parameter(s):
		0: STRING - Key of the current campaign

	Returns:
		None

	Examples:
		[] call macp_core_fnc_clientInit;
*/
params[["_key", "NONE", [""]]];

//if not a dedi server dont need to pickup loadouts
if (not hasInterface) exitWith {};

//wait until player unit and UID are available before initializing client services
[{
	(not (isNull player)) and { (getPlayerUID player) isNotEqualTo "" }
}, {
	//used to check if player is respawning on start (dont give default kit)
	mcap_initialRespawn = false;

	//if a saver get the latest from the server
	if ([] call macp_core_fnc_canSaveCampaignData) then
	{
		private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
		macp_currentCampaignDataClient = _allCampaignData getOrDefault [_this, createHashMap];
		[getPlayerUID player, "SAVER", false] remoteExec ["macp_core_fnc_sendUpdatedData", 2];
	};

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

	//init custom values
	macp_customValues = createHashMap;
	[getPlayerUID player, "PLAYER", false] remoteExec ["macp_core_fnc_sendUpdatedData", 2];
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
			//check and remove null modules
			private _checkingArray = macp_restrictPersonalVaultAreas select {isNull _x};
			if (_checkingArray isNotEqualTo []) then
			{
				macp_restrictPersonalVaultAreas = macp_restrictPersonalVaultAreas - _checkingArray;
			};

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

	//register ACE garage self-actions and vehicle store actions once per client session
	if (isNil "macp_garageActionsRegistered") then
	{
		macp_garageActionsRegistered = true;

		//self-actions registered on CAManBase so they persist across player respawns
		private _personalGarageCondition =
		{
			(_player isEqualTo _target) and {[_player, _target, []] call ace_common_fnc_canInteractWith} and {isNull objectParent _player} and {isNil "macp_garagePlacementState"} and {["PERSONAL", _player] call macp_core_fnc_isInGarageArea}
		};
		private _personalGarageStatement =
		{
			[getPlayerUID player, "PERSONAL", getPlayerUID player, false] remoteExec ["macp_core_fnc_requestGarageData", 2];
		};
		private _personalGarageAction = ["openPersonalGarage", "Open Personal Garage", "\a3\ui_f\data\igui\cfg\simpletasks\types\car_ca.paa", _personalGarageStatement, _personalGarageCondition] call ace_interact_menu_fnc_createAction;
		["CAManBase", 1, ["ACE_SelfActions"], _personalGarageAction, true] call ace_interact_menu_fnc_addActionToClass;

		private _sharedGarageCondition =
		{
			(_player isEqualTo _target) and {[_player, _target, []] call ace_common_fnc_canInteractWith} and {isNull objectParent _player} and {isNil "macp_garagePlacementState"} and {["SHARED", _player] call macp_core_fnc_isInGarageArea}
		};
		private _sharedGarageStatement =
		{
			[getPlayerUID player, "SHARED", "", false] remoteExec ["macp_core_fnc_requestGarageData", 2];
		};
		private _sharedGarageAction = ["openSharedGarage", "Open Shared Garage", "\a3\ui_f\data\igui\cfg\simpletasks\types\truck_ca.paa", _sharedGarageStatement, _sharedGarageCondition] call ace_interact_menu_fnc_createAction;
		["CAManBase", 1, ["ACE_SelfActions"], _sharedGarageAction, true] call ace_interact_menu_fnc_addActionToClass;

		//vehicle interactions registered on all Arma 3 vehicle base classes
		private _storeParentCond =
		{
			(isNil "macp_garagePlacementState") and
			{(([_target, _player, "PERSONAL"] call macp_core_fnc_canStoreVehicle) select 0) or {([_target, _player, "SHARED"] call macp_core_fnc_canStoreVehicle) select 0}}
		};
		private _storeParentAction = ["macp_garageVehicleMenu", "MACP Garage", "\a3\ui_f\data\igui\cfg\simpletasks\types\car_ca.paa", {}, _storeParentCond, {}, [], [0, 0, 0], 50] call ace_interact_menu_fnc_createAction;

		private _storePersonalCond =
		{
			(isNil "macp_garagePlacementState") and {([_target, _player, "PERSONAL"] call macp_core_fnc_canStoreVehicle) select 0}
		};
		private _storePersonalStmt =
		{
			[_target, "PERSONAL"] call macp_core_fnc_storeVehicleClient;
		};
		private _storePersonalAction = ["macp_storePersonalGarage", "Store in Personal Garage", "\a3\ui_f\data\igui\cfg\simpletasks\types\car_ca.paa", _storePersonalStmt, _storePersonalCond, {}, [], [0, 0, 0], 50] call ace_interact_menu_fnc_createAction;

		private _storeSharedCond =
		{
			(isNil "macp_garagePlacementState") and {([_target, _player, "SHARED"] call macp_core_fnc_canStoreVehicle) select 0}
		};
		private _storeSharedStmt =
		{
			[_target, "SHARED"] call macp_core_fnc_storeVehicleClient;
		};
		private _storeSharedAction = ["macp_storeSharedGarage", "Store in Shared Garage", "\a3\ui_f\data\igui\cfg\simpletasks\types\truck_ca.paa", _storeSharedStmt, _storeSharedCond, {}, [], [0, 0, 0], 50] call ace_interact_menu_fnc_createAction;

		{
			[_x, 0, ["ACE_MainActions"], _storeParentAction, true] call ace_interact_menu_fnc_addActionToClass;
			[_x, 0, ["ACE_MainActions", "macp_garageVehicleMenu"], _storePersonalAction, true] call ace_interact_menu_fnc_addActionToClass;
			[_x, 0, ["ACE_MainActions", "macp_garageVehicleMenu"], _storeSharedAction, true] call ace_interact_menu_fnc_addActionToClass;
		} forEach ["LandVehicle", "Air", "Ship"];
	};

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
			[getPlayerUID player] remoteExec ["macp_core_fnc_provideCurrentLoadout", 2];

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
		if (not (isNil "macp_garagePlacementState")) then
		{
			[false, ""] call macp_core_fnc_endGhostPlacement;
		};
		if (serverTime > (5 + macp_initialStartTime)) then
		{
			[{
				params ["_unit"];
				[getPlayerUID player, "DEATH", _unit] remoteExec ["macp_core_fnc_saveToPreviousInventorys", 2];
			}, [_unit], 0.1] call CBA_fnc_waitAndExecute;

			if (macp_defaultKit) then
			{
				[getPlayerUID player] remoteExec ["macp_core_fnc_provideDefaultLoadout", 2];
			} else {
				[getPlayerUID player, []] remoteExec ["macp_core_fnc_setCurrentLoadout", 2];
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
		[getPlayerUID player, "SAVER", true] remoteExec ["macp_core_fnc_sendUpdatedData", 2];
	}, (macp_autoSaveTime - 2 + (random 4))] call CBA_fnc_addPerFrameHandler;
}, _key] call CBA_fnc_waitUntilAndExecute;
