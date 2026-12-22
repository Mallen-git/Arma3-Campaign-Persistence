/*
	Author: Mallen

	Description:
		Provides the unit requested their current EOD status based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting
		1: OBJECT - (Optional, default objNull) Overide the unit the level is put on

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideCurrentEODStatus;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideCurrentEODStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested current EOD status with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to give the EOD status to then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant give the EOD status to someone without a unit
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested current EOD status with UID that does not point to a unit")};

//if player has no profile leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested current EOD status for player without a profile")};

//get current EOD status
private _currentEODStatus = _allPlayerProfiles get _requestedUID get "playerEODStatus";

//if allowed, set current EOD status on unit
if (macp_setEOD) then
{
	_requestedUIDUnit setVariable ["ACE_isEOD", _currentEODStatus, true];
	_requestedUIDUnit setUnitTrait ["explosiveSpecialist", _currentEODStatus];
};
