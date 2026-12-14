/*
	Author: Mallen

	Description:
		Provides the unit requested their current loadout based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting
		1: OBJECT - (Optional, default objNull) Overide the unit the loadout is put on

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideCurrentLoadout;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideCurrentLoadout ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested current loadout with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to give the current loadout to then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant give the loadout to someone without a unit
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested current loadout with UID that does not point to a unit")};

//get players profile
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested current loadout for UID with no player profile")};

private _currentInventory = _allPlayerProfiles get _requestedUID get "currentInventory";

//set inventory locally where unit is owned and mark unit initialized
[_requestedUIDUnit, _currentInventory] remoteExec ["macp_core_fnc_applyLoadoutClient", _requestedUIDUnit];
