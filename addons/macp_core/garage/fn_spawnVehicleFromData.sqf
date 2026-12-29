/*
	Author: Mallen

	Description:
		Spawns a vehicle on the server from serialized garage data and restores all tracked state

	Parameter(s):
		0: HASHMAP - Serialized vehicle data
		1: ARRAY - Target world position in ASL format [x, y, z]
		2: ARRAY - Target vectorDir [x, y, z]
		3: ARRAY - Target vectorUp [x, y, z]

	Returns:
		OBJECT - The spawned vehicle (or objNull on failure)

	Examples:
		[_vehicleData, _posWorld, _vectorDir, _vectorUp] call macp_core_fnc_spawnVehicleFromData;
*/
params [
	["_vehicleData", createHashMap, [createHashMap]],
	["_posWorld", [0, 0, 0], [[]]],
	["_vectorDir", [0, 1, 0], [[]]],
	["_vectorUp", [0, 0, 1], [[]]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_spawnVehicleFromData ran on client, not server"); objNull;};

private _classname = _vehicleData getOrDefault ["classname", ""];
if ((_classname isEqualTo "") or (not (isClass (configFile >> "CfgVehicles" >> _classname)))) exitWith
{
	diag_log (text ("MACP - ERROR: Cannot spawn vehicle, classname missing from config: " + _classname));
	objNull;
};

//spawn safely in the sky first to avoid physics collisions during state restoration
private _veh = createVehicle [_classname, [0, 0, 1000], [], 0, "CAN_COLLIDE"];
if (isNull _veh) exitWith
{
	diag_log (text ("MACP - ERROR: createVehicle failed for classname: " + _classname));
	objNull;
};

_veh setVariable ["BIS_enableRandomization", false, true];
_veh setVehicleLock "LOCKEDPLAYER";
_veh allowDamage false;
_veh enableSimulationGlobal false;

//helper to apply animations, textures, and materials (re-applied post-init so vehicle init scripts cannot overwrite them)
private _animations = _vehicleData getOrDefault ["animations", []];
private _textures = _vehicleData getOrDefault ["textures", []];
private _materials = _vehicleData getOrDefault ["materials", []];

private _applyCustomization = {
	params ["_targetVeh", "_anims", "_texs", "_mats"];
	if (isNull _targetVeh) exitWith {};

	//build flat array for BIS_fnc_initVehicle (only valid binary config sources so forceAnimate, mass, and lockCargo apply cleanly)
	private _animSourcesCfg = configFile >> "CfgVehicles" >> (typeOf _targetVeh) >> "AnimationSources";
	private _flatAnims = [];
	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if ((_animName isNotEqualTo "") and (isClass (_animSourcesCfg >> _animName)) and ((_animPhase isEqualTo 0) or (_animPhase isEqualTo 1))) then
		{
			_flatAnims pushBack _animName;
			_flatAnims pushBack _animPhase;
		};
	} forEach _anims;

	if (_flatAnims isNotEqualTo []) then
	{
		[_targetVeh, false, _flatAnims, true] call BIS_fnc_initVehicle;
	};

	//also explicitly set every animation source directly to cover modded user sources not listed in animationList
	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if (_animName isNotEqualTo "") then
		{
			_targetVeh animateSource [_animName, _animPhase, true];
		};
	} forEach _anims;

	//restore textures and materials
	{
		if (_x isNotEqualTo "") then
		{
			_targetVeh setObjectTextureGlobal [_forEachIndex, _x];
		};
	} forEach _texs;

	{
		if (_x isNotEqualTo "") then
		{
			_targetVeh setObjectMaterialGlobal [_forEachIndex, _x];
		};
	} forEach _mats;
};

[_veh, _animations, _textures, _materials] call _applyCustomization;

//clear default cargo and restore saved inventory
private _inventory = _vehicleData getOrDefault ["inventory", [[], [], [], []]];
[_veh, _inventory] call macp_core_fnc_deserializeInventory;

//strip default pylon weapons
{
	_x params ["_defPylonIdx", "_defPylonName", "_defTurret", "_defMag"];
	if (_defMag isEqualTo "") then {continue;};

	private _pylonWeapon = getText (configFile >> "CfgMagazines" >> _defMag >> "pylonWeapon");
	if (_pylonWeapon isEqualTo "") then {continue;};

	_veh removeWeaponTurret [_pylonWeapon, _defTurret];
} forEach (getAllPylonsInfo _veh);

//clear all default turret magazines before restoring pylons and ammo
private _defaultMags = magazinesAllTurrets _veh;
{
	_veh removeMagazineTurret [_x select 0, _x select 1];
} forEach _defaultMags;

//restore pylon loadouts and ammo counts
private _pylons = _vehicleData getOrDefault ["pylons", []];
{
	_x params [["_pylonIndex", 1, [0]], ["_turretPath", [], [[]]], ["_magName", "", [""]], ["_ammoCount", 0, [0]]];
	_veh setPylonLoadout [_pylonIndex, _magName, true, _turretPath];
	if (_magName isNotEqualTo "") then
	{
		_veh setAmmoOnPylon [_pylonIndex, _ammoCount];
	};
} forEach _pylons;

//restore non-pylon turret magazines with exact ammo counts
private _turretAmmo = _vehicleData getOrDefault ["turretAmmo", []];
{
	_x params [["_magClass", "", [""]], ["_turretPath", [], [[]]], ["_ammoCount", 0, [0]]];
	if (_magClass isNotEqualTo "") then
	{
		_veh addMagazineTurret [_magClass, _turretPath, _ammoCount];
	};
} forEach _turretAmmo;

//restore fuel and vanilla support cargo
private _fuel = _vehicleData getOrDefault ["fuel", 1];
_veh setFuel _fuel;

private _supportCargo = _vehicleData getOrDefault ["supportCargo", [-1, -1, -1, -1, -1]];
_supportCargo params [
	["_fuelCargo", -1, [0]],
	["_ammoCargo", -1, [0]],
	["_repairCargo", -1, [0]],
	["_aceFuelCargo", -1, [0]],
	["_aceRearmSupply", -1, [0]]
];

if (_fuelCargo >= 0) then {_veh setFuelCargo _fuelCargo;};
if (_ammoCargo >= 0) then {_veh setAmmoCargo _ammoCargo;};
if (_repairCargo >= 0) then {_veh setRepairCargo _repairCargo;};

//restore UAV crew if it was stored crewed
private _uavData = _vehicleData getOrDefault ["uavData", [false, ""]];
_uavData params [["_isUAVCrewed", false, [false]], ["_uavSideStr", "", [""]]];
if (_isUAVCrewed and (unitIsUAV _veh)) then
{
	createVehicleCrew _veh;
	private _targetSide = sideUnknown;
	switch (_uavSideStr) do
	{
		case "WEST": {_targetSide = west;};
		case "EAST": {_targetSide = east;};
		case "INDEPENDENT": {_targetSide = independent;};
		case "CIVILIAN": {_targetSide = civilian;};
	};
	if ((_targetSide isNotEqualTo sideUnknown) and ((side _veh) isNotEqualTo _targetSide)) then
	{
		private _grp = createGroup [_targetSide, true];
		(crew _veh) joinSilent _grp;
	};
};

//move vehicle into placed transform and enable simulation
_veh setPosWorld _posWorld;
_veh setVectorDirAndUp [_vectorDir, _vectorUp];
_veh setVelocity [0, 0, 0];
_veh enableSimulationGlobal true;

private _damage = _vehicleData getOrDefault ["damage", 0];
private _hitPoints = _vehicleData getOrDefault ["hitPoints", []];

//re-apply customization and apply damage once vehicle init and initial placement frame have completed
[{
	params ["_veh", "_animations", "_textures", "_materials", "_applyCustomization", "_damage", "_hitPoints"];
	if (isNull _veh) exitWith {};

	//re-apply customization after vehicle init/randomization scripts have finished
	[_veh, _animations, _textures, _materials] call _applyCustomization;

	//apply structural and per-hitpoint damage while allowDamage is enabled (required by Arma 3 for setHitPointDamage / setHitIndex)
	_veh allowDamage true;
	_veh setDamage [_damage, false];
	{
		_x params [["_hpIndex", 0, [0]], ["_hpName", "", [""]], ["_hpDmg", 0, [0]]];
		if (_hpName isNotEqualTo "") then
		{
			_veh setHitPointDamage [_hpName, _hpDmg, false];
		} else {
			_veh setHitIndex [_hpIndex, _hpDmg, false];
		};
	} forEach _hitPoints;

	//keep protected through the remainder of the physics settle window
	_veh allowDamage false;
}, [_veh, _animations, _textures, _materials, _applyCustomization, _damage, _hitPoints], 0.25] call CBA_fnc_waitAndExecute;

//restore ACE Cargo, ACE Refuel, and ACE Rearm after ACE initPost and chained spare-part callbacks have fully completed
private _aceCargo = _vehicleData getOrDefault ["aceCargo", []];
[{
	params ["_veh", "_classname", "_aceCargo", "_aceFuelCargo", "_aceRearmSupply"];
	if (isNull _veh) exitWith {};

	if (_aceFuelCargo >= 0) then
	{
		[_veh, _aceFuelCargo] call ace_refuel_fnc_setFuel;
	};

	if (_aceRearmSupply >= 0) then
	{
		[_veh, _aceRearmSupply] call ace_rearm_fnc_setSupplyCount;
	};

	//remove any default ACE spare parts added on vehicle init (e.g. default ACE_Wheel / ACE_Track)
	private _defaultLoaded = _veh getVariable ["ace_cargo_loaded", []];
	if (_defaultLoaded isEqualType []) then
	{
		{
			if (_x isEqualType objNull) then
			{
				if (not (isNull _x)) then
				{
					deleteVehicle _x;
				};
			};
		} forEach _defaultLoaded;
	};
	_veh setVariable ["ace_cargo_loaded", [], true];

	//reset cargo space back to config default before loading saved items
	private _cfg = configFile >> "CfgVehicles" >> _classname;
	if (isNumber (_cfg >> "ace_cargo_space")) then
	{
		_veh setVariable ["ace_cargo_space", getNumber (_cfg >> "ace_cargo_space"), true];
	} else {
		_veh setVariable ["ace_cargo_space", nil, true];
	};

	//restore saved ACE Cargo entries
	{
		private _entryType = _x param [0, ""];
		if (_entryType isEqualTo "CLASS") then
		{
			private _cargoClass = _x param [1, ""];
			if ((_cargoClass isNotEqualTo "") and (isClass (configFile >> "CfgVehicles" >> _cargoClass))) then
			{
				[_cargoClass, _veh, true] call ace_cargo_fnc_loadItem;
			};
		} else {
			if (_entryType isEqualTo "OBJECT") then
			{
				private _objClass = _x param [1, ""];
				private _objInv = _x param [2, [[], [], [], []]];
				private _objDamage = _x param [3, 0];
				private _objFuel = _x param [4, 1];

				if ((_objClass isNotEqualTo "") and (isClass (configFile >> "CfgVehicles" >> _objClass))) then
				{
					private _cargoObj = createVehicle [_objClass, [0, 0, 1050], [], 0, "CAN_COLLIDE"];
					if (not (isNull _cargoObj)) then
					{
						[_cargoObj, _objInv] call macp_core_fnc_deserializeInventory;
						_cargoObj setDamage [_objDamage, false];
						_cargoObj setFuel _objFuel;
						private _result = [_cargoObj, _veh, true] call ace_cargo_fnc_loadItem;
						if (not _result) then
						{
							deleteVehicle _cargoObj;
						};
					};
				};
			};
		};
	} forEach _aceCargo;
}, [_veh, _classname, _aceCargo, _aceFuelCargo, _aceRearmSupply], 0.5] call CBA_fnc_waitAndExecute;

//re-enable damage on the vehicle's current owner after physics settle grace period
[{
	params ["_veh"];
	if (not (isNull _veh)) then
	{
		[_veh, true] remoteExecCall ["allowDamage", _veh];
		[_veh, "DEFAULT"] remoteExecCall ["setVehicleLock", _veh];
	};
}, [_veh], 1] call CBA_fnc_waitAndExecute;

_veh;
