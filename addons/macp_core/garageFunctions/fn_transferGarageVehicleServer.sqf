/*
	Author: Mallen

	Description:
		Admin-only server handler to transfer a stored vehicle between Personal and Shared Garages

	Parameter(s):
		0: STRING - UID of admin performing the transfer
		1: STRING - Source garage type ("PERSONAL" or "SHARED")
		2: STRING - Source owner UID (used when source is PERSONAL)
		3: STRING - Vehicle ID in source garage
		4: STRING - Destination garage type ("PERSONAL" or "SHARED")
		5: STRING - Destination owner UID (used when destination is PERSONAL)

	Returns:
		None

	Examples:
		[getPlayerUID player, "PERSONAL", _srcUID, _vehId, "SHARED", ""] remoteExec ["macp_core_fnc_transferGarageVehicleServer", 2];
*/
params [
	["_requesterUID", "NOTSUPPLIED", [""]],
	["_sourceType", "PERSONAL", [""]],
	["_sourceUID", "", [""]],
	["_vehicleId", "", [""]],
	["_destType", "SHARED", [""]],
	["_destUID", "", [""]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_transferGarageVehicleServer ran on client, not server");};

if ((_requesterUID isEqualTo "NOTSUPPLIED") or {_vehicleId isEqualTo ""}) exitWith {};
if ((not (_sourceType in ["PERSONAL", "SHARED"])) or {not (_destType in ["PERSONAL", "SHARED"])}) exitWith {};

private _requesterUnit = _requesterUID call BIS_fnc_getUnitByUID;
if (isNull _requesterUnit) exitWith {};

private _isAdmin = ((admin (owner _requesterUnit)) > 0) or (hasInterface and (_requesterUnit isEqualTo player));
if (not _isAdmin) exitWith
{
	diag_log (text "MACP - ERROR: Non-admin attempted to transfer a garage vehicle");
};

//ignore transferring to the exact same garage
if ((_sourceType isEqualTo _destType) and {(_sourceType isEqualTo "SHARED") or {_sourceUID isEqualTo _destUID}}) exitWith
{
	["Source and destination garage are the same."] remoteExec ["hint", _requesterUnit];
};

private _allPlayerProfiles = macp_currentCampaignDataServer get "players";

//resolve source garage
private _sourceGarage = createHashMap;
private _sourcePath = [];
if (_sourceType isEqualTo "PERSONAL") then
{
	if (not (_sourceUID in _allPlayerProfiles)) exitWith {_sourceGarage = "NO_PROFILE";};
	_sourceGarage = _allPlayerProfiles get _sourceUID get "personalGarage";
	_sourcePath = ["players", _sourceUID, "personalGarage", _vehicleId];
} else {
	_sourceGarage = macp_currentCampaignDataServer get "sharedGarage";
	_sourcePath = ["sharedGarage", _vehicleId];
};

if (_sourceGarage isEqualTo "NO_PROFILE") exitWith {};
if (not (_vehicleId in _sourceGarage)) exitWith
{
	["Vehicle is no longer available in the source garage."] remoteExec ["hint", _requesterUnit];
};

//resolve destination garage
private _destGarage = createHashMap;
private _destLabel = "Shared Garage";
private _destLimit = 0;
if (_destType isEqualTo "PERSONAL") then
{
	if (not (_destUID in _allPlayerProfiles)) exitWith {_destGarage = "NO_PROFILE";};
	private _destProfile = _allPlayerProfiles get _destUID;
	_destGarage = _destProfile get "personalGarage";
	_destLabel = (_destProfile getOrDefault ["lastUsedName", _destUID]) + "'s Personal Garage";
	_destLimit = round (if (isNil "macp_personalGarageLimit") then {0} else {macp_personalGarageLimit});
} else {
	_destGarage = macp_currentCampaignDataServer get "sharedGarage";
	_destLimit = round (if (isNil "macp_sharedGarageLimit") then {0} else {macp_sharedGarageLimit});
};

if (_destGarage isEqualTo "NO_PROFILE") exitWith
{
	["Destination player profile not found."] remoteExec ["hint", _requesterUnit];
};

private _vehicleData = +(_sourceGarage get _vehicleId);
private _destVehicleId = _vehicleId;

//guarantee unique ID in destination garage
if (_destVehicleId in _destGarage) then
{
	if (isNil "macp_garageIdCounter") then {macp_garageIdCounter = 0;};
	while {_destVehicleId in _destGarage} do
	{
		macp_garageIdCounter = macp_garageIdCounter + 1;
		_destVehicleId = format ["%1_t%2", _vehicleId, macp_garageIdCounter];
	};
};

private _destPath = if (_destType isEqualTo "PERSONAL") then
{
	["players", _destUID, "personalGarage", _destVehicleId];
} else {
	["sharedGarage", _destVehicleId];
};

//move atomically
[_destPath, _vehicleData] call macp_core_fnc_recordDataChange;
[_sourcePath, "DELETETHISENTRY"] call macp_core_fnc_recordDataChange;

private _classname = _vehicleData getOrDefault ["classname", _vehicleId];
private _displayName = getText (configFile >> "CfgVehicles" >> _classname >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

private _overLimitNote = "";
if ((_destLimit > 0) and {(count _destGarage) > _destLimit}) then
{
	_overLimitNote = format [" (Note: %1 is now over the %2 vehicle limit)", _destLabel, _destLimit];
};

[format ["Transferred %1 to %2.%3", _displayName, _destLabel, _overLimitNote]] remoteExec ["hint", _requesterUnit];

//push live updates to viewers of both garages
[_sourceType, _sourceUID] call macp_core_fnc_notifyGarageViewers;
[_destType, _destUID] call macp_core_fnc_notifyGarageViewers;
