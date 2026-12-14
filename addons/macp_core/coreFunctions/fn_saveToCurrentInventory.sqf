/*
	Author: Mallen

	Description:
		Stores players inventory in currentInventory

	Parameter(s):
		0: STRING - UID of player requesting
		1: OBJECT - (Optional, default objNull) Overide the unit the loadout is grabbed from

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_saveCurrentInventory;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_saveToCurrentInventory ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested save to current inventory with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to save the current loadout from then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant save the loadout of someone without a unit, because they have no loadout
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested save to current inventory with UID that does not point to a unit")};

//do not overwrite current inventory with a dead or uninitialized unit
if ((not (alive _requestedUIDUnit)) or (not (_requestedUIDUnit getVariable ["macp_initialized", false]))) exitWith {};

//get players profile
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {};

//get players inventory
private _inventoryToStore = getUnitLoadout _requestedUIDUnit;

private _playerProfile = _allPlayerProfiles get _requestedUID;

_playerProfile set ["currentInventory", _inventoryToStore];

saveProfileNamespace;
