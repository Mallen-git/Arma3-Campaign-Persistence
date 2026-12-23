/*
	Author: Mallen

	Description:
		Clears and restores cargo inventory onto a vehicle or container from MACP vault format

	Parameter(s):
		0: OBJECT - Vehicle or container to restore inventory onto
		1: ARRAY - Inventory data [_containers, _weapons, _mags, _items]

	Returns:
		None

	Examples:
		[_vehicle, _inventoryData] call macp_core_fnc_deserializeInventory;
*/
params [["_container", objNull, [objNull]], ["_inventoryData", [[], [], [], []], [[]]]];

if (isNull _container) exitWith {};

//clear default cargo first
clearWeaponCargoGlobal _container;
clearMagazineCargoGlobal _container;
clearItemCargoGlobal _container;
clearBackpackCargoGlobal _container;

if ((count _inventoryData) isNotEqualTo 4) exitWith {};

_inventoryData params ["_containers", "_weapons", "_mags", "_items"];

//fill with containers
{
	private _containerClass = _x select 0;
	if (isClass (configFile >> "CfgVehicles" >> _containerClass)) then
	{
		_container addBackpackCargoGlobal [_containerClass, 1];
	} else {
		_container addItemCargoGlobal [_containerClass, 1];
	};
} forEach _containers;

//populate each added container
private _containerObjects = everyContainer _container;
if (isNil "_containerObjects") then {_containerObjects = [];};
private _remainingContainers = +_containers;

{
	private _classname = _x select 0;
	private _containerObject = _x select 1;

	clearItemCargoGlobal _containerObject;
	clearMagazineCargoGlobal _containerObject;
	clearWeaponCargoGlobal _containerObject;
	clearBackpackCargoGlobal _containerObject;

	private _matchIndex = _remainingContainers findIf { (_x select 0) == _classname };
	if (_matchIndex isEqualTo -1) then {continue;};

	private _containerInventory = _remainingContainers select _matchIndex select 1;
	_containerInventory params ["_containerWeapons", "_containerMags", "_containerItems"];
	_remainingContainers deleteAt _matchIndex;

	{
		_containerObject addWeaponWithAttachmentsCargoGlobal [_x, 1];
	} forEach _containerWeapons;

	{
		_containerObject addMagazineAmmoCargo [_x select 0, 1, _x select 1];
	} forEach _containerMags;

	{
		if (isClass (configFile >> "CfgVehicles" >> _x)) then
		{
			_containerObject addBackpackCargoGlobal [_x, 1];
		} else {
			_containerObject addItemCargoGlobal [_x, 1];
		};
	} forEach _containerItems;
} forEach _containerObjects;

//add weapons
{
	_container addWeaponWithAttachmentsCargoGlobal [_x, 1];
} forEach _weapons;

//add mags
{
	_container addMagazineAmmoCargo [_x select 0, 1, _x select 1];
} forEach _mags;

//add other items
{
	_container addItemCargoGlobal [_x, 1];
} forEach _items;
