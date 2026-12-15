/*
	Author: Mallen

	Description:
		edits the custom value for the given UID

	Parameter(s):
		0: STRING - UID of player requesting
		1: STRING - Name of the value to modify
		2: NUMBER - the new value to be assigned to the data

	Returns:
		None

	Examples:
		["123456789", "Money", 1234] call macp_core_fnc_modifyCustomValue;
*/

params [["_requestedUID", "NOTSUPPLIED", [""]], ["_valueName", "NOTSUPPLIED", [""]], ["_newValue", "NOTSUPPLIED", [0]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_modifyCustomValue ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested modify custom value with no supplied UID")};

//need a value name to work with
if (_valueName isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested modify custom value with no supplied value name")};

//need a new value to work with
if (_newValue isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested modify custom value with no new value")};

//if player has no profile leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested modify custom value for player without a profile")};

if (not (_valueName in (_allPlayerProfiles get _requestedUID get "customValues"))) exitWith {diag_log (text "MACP - ERROR: Requested modify custom value for player without the requested custom value")};

[["players", _requestedUID, "customValues", _valueName, "value"], _newValue] call macp_core_fnc_recordDataChange;

//get the unit for the UID
private _requestedUIDUnit = _requestedUID call BIS_fnc_getUnitByUID;
if (isNull _requestedUIDUnit) exitWith {};

[_requestedUID, "PLAYER"] call macp_core_fnc_sendUpdatedData;
