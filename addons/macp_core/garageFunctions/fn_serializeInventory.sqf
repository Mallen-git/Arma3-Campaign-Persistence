/*
	Author: Mallen

	Description:
		Serializes the cargo inventory of a vehicle or container into MACP vault format

	Parameter(s):
		0: OBJECT - Vehicle or container to serialize inventory from

	Returns:
		ARRAY - [_containers, _weapons, _mags, _items]

	Examples:
		[_vehicle] call macp_core_fnc_serializeInventory;
*/
params [["_container", objNull, [objNull]]];

if (isNull _container) exitWith {[[], [], [], []];};

private _containers = [];
private _weapons = weaponsItemsCargo _container;
private _mags = magazinesAmmoCargo _container;
private _items = itemCargo _container;
private _everyCont = everyContainer _container;

if (isNil "_weapons") then {_weapons = [];};
if (isNil "_mags") then {_mags = [];};
if (isNil "_items") then {_items = [];};
if (isNil "_everyCont") then {_everyCont = [];};

//containers, mags, and weapons show in _items as well as their own variables, track them to remove duplicates
private _classnamesToRemove = [];

{
	private _classname = _x select 0;
	private _containerObject = _x select 1;

	private _containerWeapons = weaponsItemsCargo _containerObject;
	private _containerMags = magazinesAmmoCargo _containerObject;
	private _containerItems = itemCargo _containerObject;
	private _containerBackpacks = backpackCargo _containerObject;

	if (isNil "_containerWeapons") then {_containerWeapons = [];};
	if (isNil "_containerMags") then {_containerMags = [];};
	if (isNil "_containerItems") then {_containerItems = [];};
	if (isNil "_containerBackpacks") then {_containerBackpacks = [];};

	_containerItems append _containerBackpacks;

	//same as the scope up, to remove duplicates
	private _classnamesToRemoveContainer = [];
	{
		_classnamesToRemoveContainer pushBack (_x select 0);
	} forEach _containerWeapons;
	{
		_classnamesToRemoveContainer pushBack (_x select 0);
	} forEach _containerMags;

	//remove duplicate items
	{
		private _index = _containerItems find _x;
		if (_index isNotEqualTo -1) then
		{
			_containerItems deleteAt _index;
		};
	} forEach _classnamesToRemoveContainer;

	//add container to variable and duplicate list
	_containers pushBack [_classname, [_containerWeapons, _containerMags, _containerItems]];
	_classnamesToRemove pushBack _classname;
} forEach _everyCont;

{
	_classnamesToRemove pushBack (_x select 0);
} forEach _weapons;
{
	_classnamesToRemove pushBack (_x select 0);
} forEach _mags;

//remove duplicates
{
	private _index = _items find _x;
	if (_index isNotEqualTo -1) then
	{
		_items deleteAt _index;
	};
} forEach _classnamesToRemove;

[_containers, _weapons, _mags, _items];
