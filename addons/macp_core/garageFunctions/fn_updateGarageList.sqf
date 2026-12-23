/*
	Author: Mallen

	Description:
		Populates and filters the Garage GUI vehicle listbox based on category and search bar text

	Parameter(s):
		0: DISPLAY - The Garage GUI display

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updateGarageList;
*/
params [["_display", displayNull, [displayNull]]];

if (isNull _display) exitWith {};

private _categoryCombo = _display displayCtrl 6102;
private _searchBar = _display displayCtrl 6103;
private _listBox = _display displayCtrl 6104;

//preserve current selection if still present after refresh
private _prevSelectedId = "";
if ((lbCurSel _listBox) isNotEqualTo -1) then
{
	_prevSelectedId = _listBox lbData (lbCurSel _listBox);
};

private _selectedCategory = "ALL";
if ((lbCurSel _categoryCombo) isNotEqualTo -1) then
{
	_selectedCategory = _categoryCombo lbData (lbCurSel _categoryCombo);
};

private _searchTerm = toLower (ctrlText _searchBar);
if (_searchTerm isEqualTo "search...") then {_searchTerm = "";};

private _garageData = _display getVariable ["macp_garageData", createHashMap];

//build sortable list [displayNameLower, displayName, vehicleId, iconPath, isMissingMod]
private _entries = [];
{
	private _vehicleId = _x;
	private _vehicleData = _y;
	private _classname = _vehicleData getOrDefault ["classname", ""];
	private _cfg = configFile >> "CfgVehicles" >> _classname;
	private _isMissingMod = not (isClass _cfg);

	private _displayName = if (_isMissingMod) then
	{
		"[MISSING MOD] " + _classname;
	} else {
		private _dn = getText (_cfg >> "displayName");
		if (_dn isEqualTo "") then {_classname} else {_dn};
	};

	//category filtering
	if (_selectedCategory isNotEqualTo "ALL") then
	{
		if (_isMissingMod) then {continue;};

		private _matchesCat = false;
		private _isUAV = (getNumber (_cfg >> "isUav")) > 0;
		switch (_selectedCategory) do
		{
			case "CAR": { _matchesCat = (_classname isKindOf "Car") and {not _isUAV}; };
			case "TANK": { _matchesCat = (_classname isKindOf "Tank") and {not _isUAV}; };
			case "HELI": { _matchesCat = (_classname isKindOf "Helicopter") and {not _isUAV}; };
			case "PLANE": { _matchesCat = (_classname isKindOf "Plane") and {not _isUAV}; };
			case "SHIP": { _matchesCat = (_classname isKindOf "Ship") and {not _isUAV}; };
			case "STATIC": { _matchesCat = (_classname isKindOf "StaticWeapon") or _isUAV; };
		};
		if (not _matchesCat) then {continue;};
	};

	//search filter matches display name, classname, or storedBy
	if (_searchTerm isNotEqualTo "") then
	{
		private _storedBy = toLower (_vehicleData getOrDefault ["storedBy", ""]);
		if (
			((toLower _displayName) find _searchTerm isEqualTo -1) and
			{((toLower _classname) find _searchTerm) isEqualTo -1} and
			{(_storedBy find _searchTerm) isEqualTo -1}
		) then
		{
			continue;
		};
	};

	private _icon = "";
	if (not _isMissingMod) then
	{
		_icon = getText (_cfg >> "picture");
		if ((_icon isEqualTo "") or {_icon isEqualTo "pictureThing"}) then
		{
			_icon = getText (_cfg >> "icon");
		};
	};

	//append fuel & health indicator for quick scanning
	private _fuelPct = round ((_vehicleData getOrDefault ["fuel", 1]) * 100);
	private _healthPct = round ((1 - (_vehicleData getOrDefault ["damage", 0])) * 100);
	private _rowLabel = format ["%1  [HP %2%% | F %3%%]", _displayName, _healthPct, _fuelPct];

	_entries pushBack [toLower _displayName, _rowLabel, _vehicleId, _icon, _isMissingMod];
} forEach _garageData;

_entries sort true;

lbClear _listBox;

private _restoreIndex = -1;
{
	_x params ["_sortKey", "_rowLabel", "_vehicleId", "_icon", "_isMissingMod"];
	private _idx = _listBox lbAdd _rowLabel;
	_listBox lbSetData [_idx, _vehicleId];
	if (_icon isNotEqualTo "") then
	{
		_listBox lbSetPicture [_idx, _icon];
	};
	if (_isMissingMod) then
	{
		_listBox lbSetColor [_idx, [1, 0.35, 0.35, 1]];
	};
	if (_vehicleId isEqualTo _prevSelectedId) then
	{
		_restoreIndex = _idx;
	};
} forEach _entries;

if ((lbSize _listBox) > 0) then
{
	if (_restoreIndex isNotEqualTo -1) then
	{
		_listBox lbSetCurSel _restoreIndex;
	} else {
		_listBox lbSetCurSel 0;
	};
} else {
	_listBox lbSetCurSel -1;
	[_display] call macp_core_fnc_updateGarageDetails;
};
