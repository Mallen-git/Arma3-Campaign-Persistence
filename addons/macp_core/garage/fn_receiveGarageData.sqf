/*
	Author: Mallen

	Description:
		Client receiver for garage data pushed from the server; opens or refreshes the Garage GUI

	Parameter(s):
		0: HASHMAP - Garage vehicle entries hashmap (vehicleId -> vehicleData)
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - Target owner UID (for PERSONAL garage)
		3: STRING - Owner display name
		4: BOOLEAN - Whether opened in Admin management mode
		5: SCALAR - Garage capacity limit (0 = unlimited)
		6: ARRAY - List of [uid, name] pairs for Admin transfer targets
		7: BOOLEAN - (Optional, default false) If true, only refresh an already open matching GUI

	Returns:
		None

	Examples:
		[_garageData, "PERSONAL", _uid, _name, false, 0, [], false] call macp_core_fnc_receiveGarageData;
*/
params [
	["_garageData", createHashMap, [createHashMap]],
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_ownerDisplayName", "", [""]],
	["_isAdminMode", false, [false]],
	["_limit", 0, [0]],
	["_allPlayersList", [], [[]]],
	["_refreshOnly", false, [false]]
];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_receiveGarageData ran on server, not client");};

private _existingDisplay = findDisplay 61000;

//if this is a live push refresh, ignore if the dialog is closed or viewing a different garage
if (_refreshOnly) exitWith
{
	//check display exists
	if (isNull _existingDisplay) exitWith {};

	//check data recieved is same as what we are viewing
	private _openType = _existingDisplay getVariable ["macp_garageType", ""];
	private _openTargetUID = _existingDisplay getVariable ["macp_garageTargetUID", ""];
	if ((_openType isNotEqualTo _garageType) or {(_garageType isEqualTo "PERSONAL") and {_openTargetUID isNotEqualTo _targetUID}}) exitWith {};

	_existingDisplay setVariable ["macp_garageData", _garageData];
	_existingDisplay setVariable ["macp_garageLimit", _limit];
	if (_allPlayersList isNotEqualTo []) then
	{
		_existingDisplay setVariable ["macp_garageAllPlayers", _allPlayersList];
	};

	//update header count
	private _headerCtrl = _existingDisplay displayCtrl 6101;
	private _countText = if (_limit > 0) then
	{
		format ["%1 / %2", count _garageData, _limit];
	} else {
		format ["%1 stored", count _garageData];
	};
	private _baseTitle = _existingDisplay getVariable ["macp_garageBaseTitle", "MACP - Garage"];
	_headerCtrl ctrlSetText format ["%1 (%2)", _baseTitle, _countText];

	[_existingDisplay] call macp_core_fnc_updateGarageList;
};

[_garageData, _garageType, _targetUID, _ownerDisplayName, _isAdminMode, _limit, _allPlayersList] call macp_core_fnc_openGarageGUI;
