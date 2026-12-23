/*
	Author: Mallen

	Description:
		Updates the Garage GUI details panel, preview viewport, and footer buttons for the selected vehicle

	Parameter(s):
		0: DISPLAY - The Garage GUI display

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updateGarageDetails;
*/
params [["_display", displayNull, [displayNull]]];

if (isNull _display) exitWith {};

private _listBox = _display displayCtrl 6104;
private _detailsText = _display displayCtrl 6110;
private _btnRetrieve = _display displayCtrl 6111;
private _btnTransfer = _display displayCtrl 6112;
private _btnDelete = _display displayCtrl 6113;

private _selIdx = lbCurSel _listBox;
private _garageData = _display getVariable ["macp_garageData", createHashMap];

if ((_selIdx isEqualTo -1) or ((lbSize _listBox) isEqualTo 0)) exitWith
{
	_btnRetrieve ctrlEnable false;
	_btnTransfer ctrlEnable false;
	_btnDelete ctrlEnable false;
	_detailsText ctrlSetStructuredText parseText "<t color='#AAAAAA' size='0.95'>No vehicle selected.</t>";
	[_display, createHashMap] call macp_core_fnc_garagePreviewUpdate;
};

private _vehicleId = _listBox lbData _selIdx;
private _vehicleData = _garageData getOrDefault [_vehicleId, createHashMap];

if ((count _vehicleData) isEqualTo 0) exitWith
{
	_btnRetrieve ctrlEnable false;
	_btnTransfer ctrlEnable false;
	_btnDelete ctrlEnable false;
	_detailsText ctrlSetStructuredText parseText "<t color='#AAAAAA' size='0.95'>Vehicle data unavailable.</t>";
	[_display, createHashMap] call macp_core_fnc_garagePreviewUpdate;
};

private _classname = _vehicleData getOrDefault ["classname", ""];
private _cfg = configFile >> "CfgVehicles" >> _classname;
private _isValidClass = (_classname isNotEqualTo "") and (isClass _cfg);
private _displayName = "[MISSING MOD] " + _classname;

if (_isValidClass) then
{
	private _dn = getText (_cfg >> "displayName");
	if (_dn isEqualTo "") then
	{
		_displayName = _classname;
	} else {
		_displayName = _dn;
	};
};

//update button availability
_btnRetrieve ctrlEnable _isValidClass;
_btnTransfer ctrlEnable true;
_btnDelete ctrlEnable true;

//update 3D RTT or static preview
[_display, _vehicleData] call macp_core_fnc_garagePreviewUpdate;

//helper to escape XML special characters before inserting dynamic text into parseText
private _escapeXml = {
	params ["_text"];
	((_text regexReplace ["&/g", "&amp;"]) regexReplace ["</g", "&lt;"]) regexReplace [">/g", "&gt;"];
};

//helper to colorize a percentage (high = green, mid = yellow, low = red)
private _colorForPct = {
	params ["_pct"];
	if (_pct >= 70) exitWith {"#77DD77";};
	if (_pct >= 35) exitWith {"#FFD166";};
	"#FF6B6B";
};

//build structured details markup
private _lines = [];
_lines pushBack format ["<t size='1.15' color='#FFFFFF'>%1</t> <t size='0.85' color='#999999'>(%2)</t>", [_displayName] call _escapeXml, [_classname] call _escapeXml];

//fuel & overall integrity
private _fuelPct = round ((_vehicleData getOrDefault ["fuel", 1]) * 100);
private _healthPct = round ((1 - (_vehicleData getOrDefault ["damage", 0])) * 100);
_lines pushBack format [
	"<t size='0.92'>Fuel: <t color='%1'>%2%%</t>   |   Hull Integrity: <t color='%3'>%4%%</t></t>",
	[_fuelPct] call _colorForPct,
	_fuelPct,
	[_healthPct] call _colorForPct,
	_healthPct
];

//support truck cargo (if applicable)
private _supportCargo = _vehicleData getOrDefault ["supportCargo", [-1, -1, -1, -1, -1]];
_supportCargo params ["_fuelCargo", "_ammoCargo", "_repairCargo", "_aceFuelCargo", "_aceRearmSupply"];

private _supportParts = [];
if (_aceFuelCargo >= 0) then
{
	_supportParts pushBack format ["ACE Fuel Cargo: %1 L", round _aceFuelCargo];
} else {
	if (_fuelCargo >= 0) then {_supportParts pushBack format ["Fuel Cargo: %1%%", round (_fuelCargo * 100)];};
};
if (_aceRearmSupply >= 0) then
{
	_supportParts pushBack format ["ACE Rearm Supply: %1", round _aceRearmSupply];
} else {
	if (_ammoCargo >= 0) then {_supportParts pushBack format ["Ammo Cargo: %1%%", round (_ammoCargo * 100)];};
};
if (_repairCargo >= 0) then {_supportParts pushBack format ["Repair Cargo: %1%%", round (_repairCargo * 100)];};
if (_supportParts isNotEqualTo []) then
{
	_lines pushBack format ["<t size='0.88' color='#90D5FF'>Support: %1</t>", _supportParts joinString " | "];
};

//damaged hitpoints breakdown
private _hitPoints = _vehicleData getOrDefault ["hitPoints", []];
private _damagedHPs = [];
{
	_x params ["_hpIdx", "_hpName", "_hpDmg"];
	if (_hpDmg > 0.01) then
	{
		private _label = _hpName;
		if (_hpName isEqualTo "") then {_label = format ["Part #%1", _hpIdx];};

		private _dmgPct = round (_hpDmg * 100);

		private _hpCol = [100 - _dmgPct] call _colorForPct;
		_damagedHPs pushBack format ["<t color='%1'>%2: %3%% dmg</t>", _hpCol, [_label] call _escapeXml, _dmgPct];
	};
} forEach _hitPoints;

if (_damagedHPs isEqualTo []) then
{
	_lines pushBack "<t size='0.88' color='#77DD77'>Damage: No component damage</t>";
} else {
	_lines pushBack format ["<t size='0.88' color='#DDDDDD'>Damaged Parts:</t> <t size='0.85'>%1</t>", _damagedHPs joinString ", "];
};

private _usedMagNames = [];

//pylons breakdown
private _pylons = _vehicleData getOrDefault ["pylons", []];
if (_pylons isNotEqualTo []) then
{
	private _pylonLines = [];
	{
		_x params ["_pylonIdx", "_turretPath", "_magName", "_ammoCount"];
		private _ownerLabel = format ["Turret %1", _turretPath];
		if (_turretPath isEqualTo []) then {_ownerLabel = "Pilot";};

		if (_magName isEqualTo "") then
		{
			_pylonLines pushBack format ["P%1 (%2): Empty", _pylonIdx, _ownerLabel];
		} else {
			private _magDisp = getText (configFile >> "CfgMagazines" >> _magName >> "displayName");
			if (_magDisp isEqualTo "") then {_magDisp = _magName;};
			_pylonLines pushBack format ["P%1 (%2): %3 (%4)", _pylonIdx, _ownerLabel, [_magDisp] call _escapeXml, _ammoCount];
			_usedMagNames pushBack [_magName, _turretPath, _ammoCount];
		};
	} forEach _pylons;
	_lines pushBack format ["<t size='0.88' color='#DDDDDD'>Pylons:</t> <t size='0.84' color='#CCCCCC'>%1</t>", _pylonLines joinString " | "];
};

private _turretAmmo = _vehicleData getOrDefault ["turretAmmo", []];

//remove mags shown in the pylon section, no repeats
{
	private _idx = _turretAmmo find _x;
	if (_idx isNotEqualTo -1) then
	{
		_turretAmmo set [_idx, objNull];
	};
} forEach _usedMagNames;
_turretAmmo = _turretAmmo - [objNull];

//turret ammo summary (grouped by magazine class)
if (_turretAmmo isNotEqualTo []) then
{
	private _ammoGrouped = createHashMap;
	{
		_x params ["_magClass", "_turretPath", "_ammoCount"];
		private _prev = _ammoGrouped getOrDefault [_magClass, [0, 0]];
		_ammoGrouped set [_magClass, [(_prev select 0) + 1, (_prev select 1) + _ammoCount]];
	} forEach _turretAmmo;

	private _ammoParts = [];
	{
		private _magDisp = getText (configFile >> "CfgMagazines" >> _x >> "displayName");
		if (_magDisp isEqualTo "") then {_magDisp = _x;};
		private _trailingS = "s";
		if ((_y select 0) isEqualTo 1) then {_trailingS = "";};
		_ammoParts pushBack format ["%1 (%2 rds in %3 mag%4)", [_magDisp] call _escapeXml, _y select 1, _y select 0, _trailingS];
	} forEach _ammoGrouped;
	_lines pushBack format ["<t size='0.88' color='#DDDDDD'>Turret Ammo:</t> <t size='0.84' color='#CCCCCC'>%1</t>", _ammoParts joinString ", "];
};

//inventory cargo summary
private _inventory = _vehicleData getOrDefault ["inventory", [[], [], [], []]];
_inventory params [["_containers", []], ["_weapons", []], ["_mags", []], ["_items", []]];
private _totalInvCount = (count _containers) + (count _weapons) + (count _mags) + (count _items);
if (_totalInvCount isEqualTo 0) then
{
	_lines pushBack "<t size='0.88' color='#AAAAAA'>Inventory: Empty</t>";
} else
{
	_lines pushBack format [
		"<t size='0.88' color='#DDDDDD'>Inventory:</t> <t size='0.84' color='#CCCCCC'>%1 Weapons, %2 Magazines, %3 Items, %4 Containers</t>",
		count _weapons,
		count _mags,
		count _items,
		count _containers
	];

	//list up to 12 summarized cargo item names for quick inspection
	private _cargoCounts = createHashMap;
	{
		private _cls = _x select 0;
		_cargoCounts set [_cls, (_cargoCounts getOrDefault [_cls, 0]) + 1];
	} forEach _weapons;
	{
		private _cls = _x select 0;
		_cargoCounts set [_cls, (_cargoCounts getOrDefault [_cls, 0]) + 1];
	} forEach _mags;
	{
		_cargoCounts set [_x, (_cargoCounts getOrDefault [_x, 0]) + 1];
	} forEach _items;
	{
		private _cls = _x select 0;
		_cargoCounts set [_cls, (_cargoCounts getOrDefault [_cls, 0]) + 1];
	} forEach _containers;

	private _itemSnippets = [];
	private _shown = 0;
	{
		if (_shown >= 12) then {break;};

		private _itemName = getText (configFile >> "CfgWeapons" >> _x >> "displayName");
		if (_itemName isEqualTo "") then {_itemName = getText (configFile >> "CfgMagazines" >> _x >> "displayName");};
		if (_itemName isEqualTo "") then {_itemName = getText (configFile >> "CfgVehicles" >> _x >> "displayName");};
		if (_itemName isEqualTo "") then {_itemName = _x;};
		_itemSnippets pushBack format ["%1x %2", _y, [_itemName] call _escapeXml];
		_shown = _shown + 1;
	} forEach _cargoCounts;
	if ((count _cargoCounts) > 12) then
	{
		_itemSnippets pushBack format ["+%1 more items types...", (count _cargoCounts) - 12];
	};
	_lines pushBack format ["<t size='0.82' color='#B5B5B5'>  %1</t>", _itemSnippets joinString ", "];
};

//ACE Cargo summary
private _aceCargo = _vehicleData getOrDefault ["aceCargo", []];
if (_aceCargo isNotEqualTo []) then
{
	private _cargoNames = createHashMap;
	{
		private _cls = _x param [1, ""];
		if (_cls isNotEqualTo "") then
		{
			private _dn = getText (configFile >> "CfgVehicles" >> _cls >> "displayName");
			if (_dn isEqualTo "") then {_dn = _cls;};
			_cargoNames set [_dn, (_cargoNames getOrDefault [_dn, 0]) + 1];
		};
	} forEach _aceCargo;

	private _aceParts = [];
	{
		_aceParts pushBack format ["%1x %2", _y, [_x] call _escapeXml];
	} forEach _cargoNames;
	_lines pushBack format ["<t size='0.88' color='#DDDDDD'>ACE Cargo:</t> <t size='0.84' color='#CCCCCC'>%1</t>", _aceParts joinString ", "];
};

//UAV indicator
private _uavData = _vehicleData getOrDefault ["uavData", [false, ""]];
if (_uavData param [0, false]) then
{
	_lines pushBack format ["<t size='0.85' color='#90D5FF'>UAV AI Crew Active (%1)</t>", _uavData param [1, "Default"]];
};

_detailsText ctrlSetStructuredText parseText (_lines joinString "<br/>");

//resize structured text height dynamically for smooth scrollbar support
private _pos = ctrlPosition _detailsText;
private _neededH = (ctrlTextHeight _detailsText) max 0.05;
_detailsText ctrlSetPosition [_pos select 0, _pos select 1, _pos select 2, _neededH + 0.02];
_detailsText ctrlCommit 0;
