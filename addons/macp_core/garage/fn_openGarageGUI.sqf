/*
	Author: Mallen

	Description:
		Opens and initializes the MACP Garage GUI dialog, buttons, and preview system

	Parameter(s):
		0: HASHMAP - Garage vehicle entries hashmap
		1: STRING - Garage type ("PERSONAL" or "SHARED")
		2: STRING - Target owner UID
		3: STRING - Owner display name
		4: BOOLEAN - Whether opened in Admin management mode
		5: SCALAR - Garage capacity limit (0 = unlimited)
		6: ARRAY - List of [uid, name] pairs for Admin transfer targets

	Returns:
		None

	Examples:
		[_garageData, "PERSONAL", _uid, _name, false, 0, []] call macp_core_fnc_openGarageGUI;
*/
params [
	["_garageData", createHashMap, [createHashMap]],
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_ownerDisplayName", "", [""]],
	["_isAdminMode", false, [false]],
	["_limit", 0, [0]],
	["_allPlayersList", [], [[]]]
];

//always on client
if (not hasInterface) exitWith {};

//close map if open
if (visibleMap) then {openMap false;};

//close any previously open garage dialog cleanly
private _oldDisplay = findDisplay 61000;
if (not (isNull _oldDisplay)) then
{
	_oldDisplay closeDisplay 2;
};

private _display = createDialog ["macp_garageDialog", true];
if (isNull _display) exitWith {};

//store context on the display
_display setVariable ["macp_garageData", _garageData];
_display setVariable ["macp_garageType", _garageType];
_display setVariable ["macp_garageTargetUID", _targetUID];
_display setVariable ["macp_garageOwnerName", _ownerDisplayName];
_display setVariable ["macp_garageIsAdmin", _isAdminMode];
_display setVariable ["macp_garageLimit", _limit];
_display setVariable ["macp_garageAllPlayers", _allPlayersList];

//build header title
private _baseTitle = "MACP - Personal Garage";
if (_garageType isEqualTo "SHARED") then
{
	if (_isAdminMode) then
	{
		_baseTitle = "MACP - Admin Shared Garage";
	} else {
		_baseTitle = "MACP - Shared Garage";
	};
} else {
	if (_isAdminMode) then
	{
		_baseTitle = "MACP - Admin Garage: " + _ownerDisplayName;
	};
};
_display setVariable ["macp_garageBaseTitle", _baseTitle];

private _countText = if (_limit > 0) then
{
	format ["%1 / %2", count _garageData, _limit];
} else {
	format ["%1 stored", count _garageData];
};
(_display displayCtrl 6101) ctrlSetText format ["%1 (%2)", _baseTitle, _countText];

//configure admin-only buttons
private _btnRetrieve = _display displayCtrl 6111;
private _btnTransfer = _display displayCtrl 6112;
private _btnDelete = _display displayCtrl 6113;

_btnTransfer ctrlShow _isAdminMode;
_btnDelete ctrlShow _isAdminMode;
_btnRetrieve ctrlEnable false;
_btnTransfer ctrlEnable false;
_btnDelete ctrlEnable false;

//bind Retrieve button -> close GUI and launch ghost placement
_btnRetrieve ctrlAddEventHandler ["ButtonClick", {
	params ["_control"];
	private _display = ctrlParent _control;
	private _listBox = _display displayCtrl 6104;
	private _selIdx = lbCurSel _listBox;
	if (_selIdx isEqualTo -1) exitWith {};

	private _vehicleId = _listBox lbData _selIdx;
	if (_vehicleId isEqualTo "") exitWith {};

	private _garageData = _display getVariable ["macp_garageData", createHashMap];
	if (not (_vehicleId in _garageData)) exitWith {};

	private _vehicleData = +(_garageData get _vehicleId);
	private _classname = _vehicleData getOrDefault ["classname", ""];
	if ((_classname isEqualTo "") or (not (isClass (configFile >> "CfgVehicles" >> _classname)))) exitWith
	{
		hint "Cannot retrieve this vehicle because its mod/classname is not loaded.";
	};

	private _garageType = _display getVariable ["macp_garageType", "PERSONAL"];
	private _targetUID = _display getVariable ["macp_garageTargetUID", getPlayerUID player];
	private _isAdminMode = _display getVariable ["macp_garageIsAdmin", false];

	_display closeDisplay 1;

	[_garageType, _targetUID, _vehicleId, _vehicleData, _isAdminMode] call macp_core_fnc_startGhostPlacement;
}];

//bind Admin Transfer button
_btnTransfer ctrlAddEventHandler ["ButtonClick", {
	params ["_control"];
	private _display = ctrlParent _control;
	private _listBox = _display displayCtrl 6104;
	private _selIdx = lbCurSel _listBox;
	if (_selIdx isEqualTo -1) exitWith {};

	private _vehicleId = _listBox lbData _selIdx;
	if (_vehicleId isEqualTo "") exitWith {};

	private _sourceType = _display getVariable ["macp_garageType", "PERSONAL"];
	private _sourceUID = _display getVariable ["macp_garageTargetUID", ""];
	private _allPlayers = _display getVariable ["macp_garageAllPlayers", []];

	private _popup = _display createDisplay "macp_garageTransferPopup";
	private _combo = _popup displayCtrl 6213;

	//add Shared Garage option unless already in Shared Garage
	if (_sourceType isNotEqualTo "SHARED") then
	{
		private _idx = _combo lbAdd "Shared Garage";
		_combo lbSetData [_idx, "SHARED|"];
	};

	//add all players' personal garages sorted alphabetically by name (excluding current source personal garage)
	private _sortedPlayers = _allPlayers apply {[toLower (_x select 1), _x select 0, _x select 1]};
	_sortedPlayers sort true;
	{
		_x params ["_sortName", "_pUID", "_pName"];
		if ((_sourceType isEqualTo "PERSONAL") and (_pUID isEqualTo _sourceUID)) then {continue;};
		private _idx = _combo lbAdd _pName;
		_combo lbSetData [_idx, "PERSONAL|" + _pUID];
	} forEach _sortedPlayers;

	if ((lbSize _combo) > 0) then
	{
		_combo lbSetCurSel 0;
	};

	_popup setVariable ["macp_transferSource", [_sourceType, _sourceUID, _vehicleId]];
	_popup displayAddEventHandler ["Unload", {
		params ["_popupDisplay", "_exitCode"];
		if (_exitCode isNotEqualTo 1) exitWith {};

		private _combo = _popupDisplay displayCtrl 6213;
		private _sel = lbCurSel _combo;
		if (_sel isEqualTo -1) exitWith {};

		private _destRaw = _combo lbData _sel;
		private _parts = _destRaw splitString "|";
		private _destType = _parts param [0, ""];
		private _destUID = _parts param [1, ""];
		if (_destType isEqualTo "") exitWith {};

		(_popupDisplay getVariable ["macp_transferSource", ["", "", ""]]) params ["_sourceType", "_sourceUID", "_vehicleId"];
		[getPlayerUID player, _sourceType, _sourceUID, _vehicleId, _destType, _destUID] remoteExec ["macp_core_fnc_transferGarageVehicleServer", 2];
	}];
}];

//bind Admin Delete button
_btnDelete ctrlAddEventHandler ["ButtonClick", {
	params ["_control"];
	private _display = ctrlParent _control;
	private _listBox = _display displayCtrl 6104;
	private _selIdx = lbCurSel _listBox;
	if (_selIdx isEqualTo -1) exitWith {};

	private _vehicleId = _listBox lbData _selIdx;
	if (_vehicleId isEqualTo "") exitWith {};

	private _vehLabel = _listBox lbText _selIdx;
	private _garageType = _display getVariable ["macp_garageType", "PERSONAL"];
	private _targetUID = _display getVariable ["macp_garageTargetUID", ""];

	private _popup = _display createDisplay "macp_garageConfirmPopup";
	(_popup displayCtrl 6202) ctrlSetText format ["Permanently delete ""%1"" from this garage?", _vehLabel];
	_popup setVariable ["macp_deleteTarget", [_garageType, _targetUID, _vehicleId]];
	_popup displayAddEventHandler ["Unload", {
		params ["_popupDisplay", "_exitCode"];
		if (_exitCode isNotEqualTo 1) exitWith {};

		(_popupDisplay getVariable ["macp_deleteTarget", ["", "", ""]]) params ["_garageType", "_targetUID", "_vehicleId"];
		[getPlayerUID player, _garageType, _targetUID, _vehicleId] remoteExec ["macp_core_fnc_deleteGarageVehicleServer", 2];
	}];
}];

//initialize preview system (RTT 3D or static fallback)
[_display] call macp_core_fnc_garagePreviewCreate;

//cleanup preview and unregister live viewer on dialog unload
_display displayAddEventHandler ["Unload", {
	params ["_display"];
	[_display] call macp_core_fnc_garagePreviewDestroy;

	private _garageType = _display getVariable ["macp_garageType", "PERSONAL"];
	private _targetUID = _display getVariable ["macp_garageTargetUID", ""];
	[getPlayerUID player, _garageType, _targetUID] remoteExec ["macp_core_fnc_unregisterGarageViewer", 2];
}];

//populate initial vehicle list
[_display] call macp_core_fnc_updateGarageList;
