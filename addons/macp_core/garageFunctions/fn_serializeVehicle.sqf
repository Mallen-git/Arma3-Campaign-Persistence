/*
	Author: Mallen

	Description:
		Serializes a vehicle and all tracked properties into a campaign-safe HashMap

	Parameter(s):
		0: OBJECT - The vehicle to serialize
		1: STRING - (Optional, default "UNKNOWN") Display name of the player storing the vehicle

	Returns:
		HASHMAP - Serialized vehicle data

	Examples:
		[_vehicle, name player] call macp_core_fnc_serializeVehicle;
*/
params [["_vehicle", objNull, [objNull]], ["_storedBy", "UNKNOWN", [""]]];

if (isNull _vehicle) exitWith {createHashMap;};

private _classname = typeOf _vehicle;
private _fuel = fuel _vehicle;
if (not (finite _fuel)) then {_fuel = 1;};

private _damage = damage _vehicle;
if (not (finite _damage)) then {_damage = 0;};

//capture hitpoint damage
private _hitPoints = [];
private _allHP = getAllHitPointsDamage _vehicle;
if ((_allHP isEqualType []) and {(count _allHP) >= 3}) then
{
	private _hpNames = _allHP select 0;
	private _hpDamages = _allHP select 2;
	{
		private _hpDmg = _hpDamages param [_forEachIndex, 0];
		if (not (finite _hpDmg)) then {_hpDmg = 0;};
		_hitPoints pushBack [_forEachIndex, _x, _hpDmg];
	} forEach _hpNames;
};

//capture pylon loadouts first and track their magazine IDs to avoid double-saving in turretAmmo
private _pylons = [];
private _pylonMagIDs = [];
private _rawPylons = getAllPylonsInfo _vehicle;
if (isNil "_rawPylons") then {_rawPylons = [];};
{
	_x params ["_pylonIndex", "_pylonName", "_turretPath", "_magName", "_ammoCount", "_magID"];
	_pylons pushBack [_pylonIndex, _turretPath, _magName, _ammoCount];
	if ((_magName isNotEqualTo "") and {_magID isNotEqualTo -1}) then
	{
		_pylonMagIDs pushBack _magID;
	};
} forEach _rawPylons;

//capture non-pylon turret magazines (stripping non-serializable creator object)
private _turretAmmo = [];
private _rawTurretMags = magazinesAllTurrets _vehicle;
if (isNil "_rawTurretMags") then {_rawTurretMags = [];};
{
	_x params ["_magClass", "_turretPath", "_ammoCount", "_magID"];
	if (not (_magID in _pylonMagIDs)) then
	{
		_turretAmmo pushBack [_magClass, _turretPath, _ammoCount];
	};
} forEach _rawTurretMags;

//capture vehicle cargo inventory
private _inventory = [_vehicle] call macp_core_fnc_serializeInventory;

//capture visual customization: textures, materials, and animation sources
private _textures = getObjectTextures _vehicle;
if (isNil "_textures") then {_textures = [];};

private _materials = getObjectMaterials _vehicle;
if (isNil "_materials") then {_materials = [];};

private _animations = [];
private _animMap = createHashMap;

//first capture animation sources reported by BIS_fnc_getVehicleCustomization
private _customization = [_vehicle] call BIS_fnc_getVehicleCustomization;
if ((_customization isEqualType []) and {(count _customization) >= 2}) then
{
	private _rawAnims = _customization select 1;
	if (_rawAnims isEqualType []) then
	{
		for [{ private _i = 0 }, { (_i + 1) < (count _rawAnims) }, { _i = _i + 2 }] do
		{
			private _animName = _rawAnims select _i;
			private _animPhase = _rawAnims select (_i + 1);
			if ((_animName isEqualType "") and {_animPhase isEqualType 0} and {finite _animPhase}) then
			{
				_animMap set [toLower _animName, [_animName, _animPhase]];
			};
		};
	};
};

//also capture all config user AnimationSources (e.g. slat armor, camo nets, plates, bags, doors, mod parts)
private _animSourcesCfg = configFile >> "CfgVehicles" >> _classname >> "AnimationSources";
if (isClass _animSourcesCfg) then
{
	{
		if ((toLower (getText (_x >> "source"))) isEqualTo "user") then
		{
			private _srcName = configName _x;
			private _phase = _vehicle animationSourcePhase _srcName;
			if ((not (isNil "_phase")) and {_phase isEqualType 0} and {finite _phase}) then
			{
				_animMap set [toLower _srcName, [_srcName, _phase]];
			};
		};
	} forEach (configProperties [_animSourcesCfg, "isClass _x", true]);
};

{
	_animations pushBack _y;
} forEach _animMap;

//capture ACE Cargo loaded items (both virtual classnames and physical objects)
private _aceCargo = [];
private _loadedCargo = _vehicle getVariable ["ace_cargo_loaded", []];
if (_loadedCargo isEqualType []) then
{
	{
		if (_x isEqualType "") then
		{
			_aceCargo pushBack ["CLASS", _x];
		} else {
			if ((_x isEqualType objNull) and {not (isNull _x)}) then
			{
				private _objClass = typeOf _x;
				private _objInv = [_x] call macp_core_fnc_serializeInventory;
				private _objDamage = damage _x;
				if (not (finite _objDamage)) then {_objDamage = 0;};
				private _objFuel = fuel _x;
				if (not (finite _objFuel)) then {_objFuel = 1;};
				_aceCargo pushBack ["OBJECT", _objClass, _objInv, _objDamage, _objFuel];
			};
		};
	} forEach _loadedCargo;
};

//capture support truck cargos (vanilla + ACE Refuel/Rearm)
private _fuelCargo = getFuelCargo _vehicle;
if ((isNil "_fuelCargo") or {not (finite _fuelCargo)}) then {_fuelCargo = -1;};

private _ammoCargo = getAmmoCargo _vehicle;
if ((isNil "_ammoCargo") or {not (finite _ammoCargo)}) then {_ammoCargo = -1;};

private _repairCargo = getRepairCargo _vehicle;
if ((isNil "_repairCargo") or {not (finite _repairCargo)}) then {_repairCargo = -1;};

private _aceFuelCargo = _vehicle getVariable ["ace_refuel_currentFuelCargo", -1];
if ((not (_aceFuelCargo isEqualType 0)) or {not (finite _aceFuelCargo)}) then {_aceFuelCargo = -1;};

private _aceRearmSupply = _vehicle getVariable ["ace_rearm_currentSupply", -1];
if ((not (_aceRearmSupply isEqualType 0)) or {not (finite _aceRearmSupply)}) then {_aceRearmSupply = -1;};

private _supportCargo = [_fuelCargo, _ammoCargo, _repairCargo, _aceFuelCargo, _aceRearmSupply];

//capture UAV crew status so drones/UGVs restore with AI crew ready for terminal connection
private _isUAVCrewed = false;
private _uavSideStr = "";
if (unitIsUAV _vehicle) then
{
	private _livingCrew = (crew _vehicle) select {alive _x};
	if (_livingCrew isNotEqualTo []) then
	{
		_isUAVCrewed = true;
		private _uavSide = side (_livingCrew select 0);
		switch (_uavSide) do
		{
			case west: {_uavSideStr = "WEST";};
			case east: {_uavSideStr = "EAST";};
			case independent: {_uavSideStr = "INDEPENDENT";};
			case civilian: {_uavSideStr = "CIVILIAN";};
			default {_uavSideStr = "";};
		};
	};
};
private _uavData = [_isUAVCrewed, _uavSideStr];

//format zero-padded UTC timestamp
systemTimeUTC params ["_year", "_month", "_day", "_hour", "_minute", "_second"];
private _pad2 = {
	params ["_num"];
	if (_num < 10) then { "0" + str _num } else { str _num };
};
private _storedTime = format [
	"%1:%2:%3, %4-%5-%6",
	[_hour] call _pad2,
	[_minute] call _pad2,
	[_second] call _pad2,
	[_day] call _pad2,
	[_month] call _pad2,
	_year
];

createHashMapFromArray [
	["classname", _classname],
	["fuel", _fuel],
	["damage", _damage],
	["hitPoints", _hitPoints],
	["turretAmmo", _turretAmmo],
	["pylons", _pylons],
	["inventory", _inventory],
	["textures", _textures],
	["materials", _materials],
	["animations", _animations],
	["aceCargo", _aceCargo],
	["supportCargo", _supportCargo],
	["uavData", _uavData],
	["storedBy", _storedBy],
	["storedTime", _storedTime]
];
