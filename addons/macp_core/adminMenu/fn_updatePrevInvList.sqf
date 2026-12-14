/*
	Author: Mallen

	Description:
		Updates the previous inventories list based on player selected

	Parameter(s):
		0: DISPLAY - The display used for the admin menu

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updatePrevInvList;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _playerListBox = _display displayCtrl 1500;
private _prevInvListBox = _display displayCtrl 1501;

//get player profile
private _ourPlayerProfile = macp_currentCampaignDataClient get "players" getOrDefault [(_playerListBox lbData (lbCurSel _playerListBox)), "NONEFOUND"];

lbClear _prevInvListBox;

//if no valid profile found leave
if (_ourPlayerProfile isEqualTo "NONEFOUND") exitWith {};

//get previous inventories, sort newest first, and show timestamp with storage reason
private _prevInventories = _ourPlayerProfile get "previousInventorys";
private _pad2 = {
	params ["_num"];
	if (_num < 10) then { "0" + str _num } else { str _num };
};

private _sortableEntries = [];
{
	private _rawKey = _x;
	private _reason = _y getOrDefault ["storageReason", "UNKNOWN"];
	private _parts = _rawKey splitString ": ,-";

	if ((count _parts) >= 6) then
	{
		private _h = parseNumber (_parts select 0);
		private _m = parseNumber (_parts select 1);
		private _s = parseNumber (_parts select 2);
		private _d = parseNumber (_parts select 3);
		private _mo = parseNumber (_parts select 4);
		private _yNum = parseNumber (_parts select 5);
		private _displayTime = format [
			"%1:%2:%3, %4-%5-%6",
			[_h] call _pad2,
			[_m] call _pad2,
			[_s] call _pad2,
			[_d] call _pad2,
			[_mo] call _pad2,
			_yNum
		];
		_sortableEntries pushBack [_yNum, _mo, _d, _h, _m, _s, _rawKey, format ["%1 (%2)", _displayTime, _reason]];
	} else {
		_sortableEntries pushBack [0, 0, 0, 0, 0, 0, _rawKey, format ["%1 (%2)", _rawKey, _reason]];
	};
} forEach _prevInventories;

//newest first
_sortableEntries sort false;

{
	private _rawKey = _x select 6;
	private _displayText = _x select 7;
	private _lbAdd = _prevInvListBox lbAdd _displayText;
	_prevInvListBox lbSetData [_lbAdd, _rawKey];
} forEach _sortableEntries;
