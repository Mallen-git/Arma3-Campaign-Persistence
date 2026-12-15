/*
	Author: Mallen

	Description:
		Records data that has changed on the server in an easy to transmit version

	Parameter(s):
		0: ARRAY - What and where in the hashmap has been changed
		1: ANYTHING - The value it has been changed to
		2: BOOLEAN - (Optional, default true) Whether the changed values should be stored to disk

	Returns:
		None

	Examples:
		[["players", _UID, "lastName"], "Jim"] call macp_core_fnc_recordDataChange;
*/

params[["_path", [], [[]]], ["_newValue", "NONEGIVENTOUS", []], ["_recordChangeToDisk", true, [true]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_recordDataChange ran on client, not server")};

if (_path isEqualTo []) exitWith {diag_log (text "MACP - ERROR: Tried to record data change with no path provided")};

if (_newValue isEqualTo "NONEGIVENTOUS") exitWith {diag_log (text "MACP - ERROR: Tried to record data change with no data provided")};

//check if data is actually the same as whats already present
private _oldValue = "";
private _currentHashmap = macp_currentCampaignDataServer;
{
	if (_forEachIndex isEqualTo ((count _path) - 1)) then
	{
		_oldValue = _currentHashmap getOrDefault [_x, "NONEGIVENTOUS", true];
		if (_newValue isEqualTo "DELETETHISENTRY") then
		{
			_currentHashmap deleteAt _x;
		} else {
			private _useValue = _newValue;
			if ((_newValue isEqualType []) or (_newValue isEqualType createHashMap)) then { _useValue = +_newValue };
			_currentHashmap set [_x, _useValue];
		};
	} else {
		_currentHashmap = _currentHashmap getOrDefault [_x, createHashMap, true];
	};
} forEach _path;

if (_oldValue isEqualTo _newValue) exitWith {};

if (_recordChangeToDisk) then {saveProfileNamespace;};

//check if data is actually the same for the full data and we don't have to edit it
_oldValue = "";
_currentHashmap = macp_syncOriginalData;
{
	if (_forEachIndex isEqualTo ((count _path) - 1)) then
	{
		_oldValue = _currentHashmap getOrDefault [_x, "DELETETHISENTRY"];
	} else {
		_currentHashmap = _currentHashmap getOrDefault [_x, createHashMap];
	};
} forEach _path;

private _fullDeltaCovered = false;
if (_oldValue isEqualTo _newValue) then
{
	_fullDeltaCovered = true;
};

macp_personalSyncs merge (createHashMapFromArray [["syncFullDelta", macp_syncFullDelta]]);

//check if deltas have a path already covering requested data (such as a higher folder)
{
	private _currentSync = _y;
	private _isSyncFullDelta = false;
	private _workingPath = [];
	private _overArchingFolderFound = false;
	private _workingHashmap = objNull;

	//if this is the full delta we need to do additional checks
	if (_x isEqualTo "syncFullDelta") then
	{
		_isSyncFullDelta = true;
	};

	{
		_workingPath pushBack _x;

		//if there is an overarching folder, go down its hashmap and set the value in there
		if (_overArchingFolderFound) then
		{
			if (_workingPath isEqualTo _path) then
			{
				private _useValue = _newValue;
				if ((_newValue isEqualType []) or (_newValue isEqualType createHashMap)) then { _useValue = +_newValue };
				// sqf-disable-next-line LNT008
				_workingHashmap set [_x, _useValue];

				if (_newValue isEqualTo "DELETETHISENTRY") then
				{
					// sqf-disable-next-line LNT008
					_workingHashmap deleteAt _x;
				};
			} else {
				// sqf-disable-next-line LNT008
				_workingHashmap = _workingHashmap getOrDefault [_x, createHashMap, true];
			};
		} else {
			//otherwise keep going down the path, there may be an overarching somewhere
			if (_workingPath isEqualTo _path) then {break;};
			private _temp = _currentSync getOrDefault [_workingPath, "NONEGIVENTOUS"];

			//overarching found! move to hashmap traversal
			if (_temp isNotEqualTo "NONEGIVENTOUS") then
			{
				_overArchingFolderFound = true;
				_workingHashmap = _temp;
			};
		};
	} forEach _path;

	//if no overarching found then set the data in the path, or remove if full delta and not needed
	if (not _overArchingFolderFound) then
	{
		if (_isSyncFullDelta) then
		{
			if (not _fullDeltaCovered) then
			{
				private _useValue = _newValue;
				if ((_newValue isEqualType []) or (_newValue isEqualType createHashMap)) then { _useValue = +_newValue };
				_currentSync set [_path, _useValue];
			} else {
				if (_path in _currentSync) then
				{
					_currentSync deleteAt _path;
				};
			};
		} else {
			private _useValue = _newValue;
			if ((_newValue isEqualType []) or (_newValue isEqualType createHashMap)) then { _useValue = +_newValue };
			_currentSync set [_path, _useValue];
		};
	};

} forEach macp_personalSyncs;

//now double check for children when parents exist
{
	private _currentSync = _y;
	private _keysToDelete = [];

	{
		private _recordedPath = _x;

		if (_recordedPath isEqualTo _path) then {continue;};

		if ((count _recordedPath ) >= (count _path)) then
		{
			private _badFound = false;
			{
				if (_x isNotEqualTo (_recordedPath select _forEachIndex)) then
				{
					_badFound = true;
					break;
				};
			} forEach _path;

			if (not _badFound) then
			{
				_keysToDelete pushBack _recordedPath;
			};
		};
	} forEach _currentSync;

	{
		_currentSync deleteAt _x;
	} forEach _keysToDelete;

} forEach macp_personalSyncs;

macp_personalSyncs deleteAt "syncFullDelta";
