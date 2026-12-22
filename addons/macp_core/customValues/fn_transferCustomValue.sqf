/*
	Author: Mallen

	Description:
		Authoritatively transfers a custom value amount from one player to another on the server

	Parameter(s):
		0: STRING - UID of the giving player
		1: STRING - UID of the receiving player
		2: STRING - Name of the custom value
		3: NUMBER - Positive amount to transfer

	Returns:
		None

	Examples:
		["123456789", "987654321", "Money", 100] remoteExec ["macp_core_fnc_transferCustomValue", 2];
*/
params [
	["_giverUID", "NOTSUPPLIED", [""]],
	["_targetUID", "NOTSUPPLIED", [""]],
	["_valueName", "NOTSUPPLIED", [""]],
	["_amountToGive", 0, [0]]
];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_transferCustomValue ran on client, not server")};

if ((_giverUID isEqualTo "NOTSUPPLIED") or (_targetUID isEqualTo "NOTSUPPLIED") or (_valueName isEqualTo "NOTSUPPLIED")) exitWith
{
	diag_log (text "MACP - ERROR: macp_core_fnc_transferCustomValue missing required parameters");
};

//cant give nothing or to yourself
if ((_amountToGive <= 0) or (_giverUID isEqualTo _targetUID)) exitWith {};

//players must both be in system
private _allPlayers = macp_currentCampaignDataServer get "players";
if ((not (_giverUID in _allPlayers)) or (not (_targetUID in _allPlayers))) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_transferCustomValue could not find giver or target profile");};

private _giverUnit = _giverUID call BIS_fnc_getUnitByUID;
private _targetUnit = _targetUID call BIS_fnc_getUnitByUID;

private _giverCustomValues = _allPlayers get _giverUID get "customValues";
private _targetCustomValues = _allPlayers get _targetUID get "customValues";

//if either side doesn't have the value then we can't move it
if (not (_valueName in _giverCustomValues)) exitWith {};
if (not (_valueName in _targetCustomValues)) exitWith
{
	if (not (isNull _giverUnit)) then
	{
		[format ["Cannot give %1: recipient does not have this custom value.", _valueName]] remoteExec ["hint", _giverUnit];
	};
};

private _giverHashmap = _giverCustomValues get _valueName;
private _targetHashmap = _targetCustomValues get _valueName;

//cant give more than you got, should've been caught by client, this is a backup
private _giverCurrentValue = _giverHashmap get "value";
if (_amountToGive > _giverCurrentValue) exitWith
{
	if (not (isNull _giverUnit)) then
	{
		[format ["You cannot give %1 %2, you only have %3.", _amountToGive, _valueName, _giverCurrentValue]] remoteExec ["hint", _giverUnit];
	};
};

//update both balances on server
private _newGiverValue = _giverCurrentValue - _amountToGive;
private _newTargetValue = (_targetHashmap get "value") + _amountToGive;

[["players", _giverUID, "customValues", _valueName, "value"], _newGiverValue, false] call macp_core_fnc_recordDataChange;
[["players", _targetUID, "customValues", _valueName, "value"], _newTargetValue] call macp_core_fnc_recordDataChange;


//send updated data to both players
if (not (isNull _giverUnit)) then
{
	[_giverUID, "PLAYER", false] call macp_core_fnc_sendUpdatedData;
	[format ["Gave %1 %2, you now have %3.", _amountToGive, _valueName, _newGiverValue]] remoteExec ["hint", _giverUnit];
};
if (not (isNull _targetUnit)) then
{
	[_targetUID, "PLAYER", false] call macp_core_fnc_sendUpdatedData;
	[format ["Recieved %1 %2, you now have %3.", _amountToGive, _valueName, _newTargetValue]] remoteExec ["hint", _targetUnit];
};
