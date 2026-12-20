/*
	Author: Mallen

	Description:
		Provides the unit requested their current medical status based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting
		1: OBJECT - (Optional, default objNull) Overide the unit the level is put on

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideCurrentMedicalStatus;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]], ["_overideUnit", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideCurrentMedicalStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested current medical status with no supplied UID")};

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;

//if we are overriding the unit to give the current medical status to then do so
if (not isNull _overideUnit) then
{
	_requestedUIDUnit = _overideUnit;
};

//cant give the medical status to someone without a unit
if (isNull _requestedUIDUnit) exitWith {diag_log (text "MACP - ERROR: Requested current medical status with UID that does not point to a unit")};

//if player has no profile leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested current medical status for player without a profile")};

//get current medical status
private _currentMedicalStatus = _allPlayerProfiles get _requestedUID get "medicalStatus";

//if allowed, tell player to set their own medical status (must be local)
if (macp_saveMedicalStatus) then
{
	//if medical status is empty, full heal them
	if (_currentMedicalStatus isEqualTo "") then
	{
		[_requestedUIDUnit] remoteExec ["ace_medical_treatment_fnc_fullHealLocal", _requestedUIDUnit];
	} else {
		[_requestedUIDUnit, _currentMedicalStatus] remoteExec ["ace_medical_fnc_deserializeState", _requestedUIDUnit];
	};
};
