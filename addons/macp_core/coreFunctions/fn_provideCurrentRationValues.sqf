/*
	Author: Mallen

	Description:
		Provides the unit requested their current ration values based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting
		1: OBJECT - (Optional, default objNull) Overide the unit the level is put on

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideCurrentRationStatus;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideCurrentRationStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested current ration values with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to give the current ration values to then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant give the ration values to someone without a unit
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested current ration values with UID that does not point to a unit")};

//get current medical status
private _currentRationValues = macp_currentCampaignDataServer get "players" get _requestedUID get "rationValues";
_currentRationValues params ["_thirst", "_hunger"];

//if allowed, set players ration values
if (macp_saveRationStatus) then
{
	_requestedUIDUnit setVariable ["acex_field_rations_thirst", _thirst, true];
	_requestedUIDUnit setVariable ["acex_field_rations_hunger", _hunger, true];
};
