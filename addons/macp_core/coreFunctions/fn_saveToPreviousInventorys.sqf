/*
	Author: Mallen

	Description:
		Stores players inventory in previousInventorys for admin tracking

	Parameter(s):
		0: STRING - UID of player requesting
		1: STRING - (Optional, default "DEATH") the reason we are saving the inventory
		2: OBJECT - (Optional, default objNull) Overide the unit the loadout is grabbed from

	Returns:
		None

	Examples:
		["123456789", "DEATH"] call macp_core_fnc_saveToPreviousInventorys;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_storageReason", "UNKNOWN", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_saveToPreviousInventorys ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested save to previous inventorys with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to save the current loadout from then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant save the loadout of someone without a unit, because they have no loadout
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested save to previous inventorys with UID that does not point to a unit")};

//do not snapshot an uninitialized unit
if (not (_requestedUIDUnit getVariable ["macp_initialized", false])) exitWith {};

//verify player profile exists
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {};

//get players inventory
private _inventoryToStore = getUnitLoadout _requestedUIDUnit;

//get players weapons that fly off them on death and add them to inventory to store
if (_storageReason isEqualTo "DEATH") then
{
	private _weaponHolders = getCorpseWeaponholders _requestedUIDUnit;
	_weaponHolders params ["_primaryWeaponHolder", "_secondaryWeaponHolder"];
	if (not isNull _primaryWeaponHolder) then
	{
		private _primaryWeaponHolderWeapons = weaponsItemsCargo _primaryWeaponHolder;
		_inventoryToStore set [0, (_primaryWeaponHolderWeapons select 0)];
	};
	if (not isNull _secondaryWeaponHolder) then
	{
		private _secondaryWeaponHolderWeapons = weaponsItemsCargo _secondaryWeaponHolder;
		_inventoryToStore set [1, (_secondaryWeaponHolderWeapons select 0)];
	};
};

//store corpse loadout in previous deaths with zero-padded UTC timestamp
systemTimeUTC params ["_year", "_month", "_day", "_hour", "_minute", "_second"];
private _pad2 = {
	params ["_num"];
	if (_num < 10) then { "0" + str _num } else { str _num };
};
private _currentTimestamp = format [
	"%1:%2:%3, %4-%5-%6",
	[_hour] call _pad2,
	[_minute] call _pad2,
	[_second] call _pad2,
	[_day] call _pad2,
	[_month] call _pad2,
	_year
];

private _prevInventoryEntry = createHashMapFromArray [["storageReason", _storageReason], ["previousInventory", _inventoryToStore]];
[["players", _requestedUID, "previousInventorys", _currentTimestamp], _prevInventoryEntry] call macp_core_fnc_recordDataChange;

private _previousInventorys = _allPlayerProfiles get _requestedUID get "previousInventorys";

//enforce 5-kit cap by deleting oldest snapshots
if ((count _previousInventorys) > 5) then
{
	//make entries sortable
	private _sortableEntries = [];
	{
		private _parts = _x splitString ": ,-";
		if ((count _parts) >= 6) then
		{
			_sortableEntries pushBack [
				parseNumber (_parts select 5),
				parseNumber (_parts select 4),
				parseNumber (_parts select 3),
				parseNumber (_parts select 0),
				parseNumber (_parts select 1),
				parseNumber (_parts select 2),
				_x
			];
		} else {
			_sortableEntries pushBack [0, 0, 0, 0, 0, 0, _x];
		};
	} forEach _previousInventorys;

	//actually sort them
	_sortableEntries sort true;

	//delete from back to front however many is needed
	private _toDeleteCount = (count _previousInventorys) - 5;
	for "_i" from 0 to (_toDeleteCount - 1) do
	{
		[["players", _requestedUID, "previousInventorys", ((_sortableEntries select _i) select 6)], "DELETETHISENTRY"] call macp_core_fnc_recordDataChange;
	};
};

saveProfileNamespace;

