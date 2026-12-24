/*
	Author: Mallen

	Description:
		Enters interactive ghost vehicle placement mode for retrieving a stored vehicle without clipping

	Parameter(s):
		0: STRING - Garage type ("PERSONAL" or "SHARED")
		1: STRING - Target owner UID (for PERSONAL garage)
		2: STRING - Vehicle ID in garage storage
		3: HASHMAP - Serialized vehicle data
		4: BOOLEAN - (Optional, default false) Whether placing in Admin mode

	Returns:
		None

	Examples:
		["PERSONAL", getPlayerUID player, _vehId, _vehData, false] call macp_core_fnc_startGhostPlacement;
*/
params [
	["_garageType", "PERSONAL", [""]],
	["_targetUID", "", [""]],
	["_vehicleId", "", [""]],
	["_vehicleData", createHashMap, [createHashMap]],
	["_isAdminMode", false, [false]]
];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_startGhostPlacement ran on server, not client");};

//check if player is in zeus, if they are exit zeus and restart
private _zeusDisplay = findDisplay 312;
if (not (isNull _zeusDisplay)) exitWith
{
	_zeusDisplay closeDisplay 2;
	[{
		(isNull (findDisplay 312)) and (isNull curatorCamera)
	}, {
		_this call macp_core_fnc_startGhostPlacement;
	}, [_garageType, _targetUID, _vehicleId, _vehicleData, _isAdminMode], 2] call CBA_fnc_waitUntilAndExecute;
};

//cancel any existing placement session cleanly
if (not (isNil "macp_garagePlacementState")) then
{
	[false, ""] call macp_core_fnc_endGhostPlacement;
};

//check main display is available
private _mainDisplay = findDisplay 46;
if (isNull _mainDisplay) exitWith {};

private _classname = _vehicleData getOrDefault ["classname", ""];
if ((_classname isEqualTo "") or (not (isClass (configFile >> "CfgVehicles" >> _classname)))) exitWith
{
	hint "Cannot place vehicle: classname not loaded.";
};

private _cfg = configFile >> "CfgVehicles" >> _classname;
private _displayName = getText (_cfg >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

private _thingsToHide = ["clan"];
//check if class has simpleObject config, if not attempt to fix most issues manually
if (not (isClass (configFile >> "CfgVehicles" >> _classname >> "SimpleObject"))) then
{
	private _turretClasses = "true" configClasses (configFile >> "CfgVehicles" >> _classname >> "Turrets");
	{
		private _value = getText (_x >> "selectionFireAnim");
		if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	} forEach _turretClasses;

	private _value = getText (configFile >> "CfgVehicles" >> _classname >> "selectionHRotorMove");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	_value = getText (configFile >> "CfgVehicles" >> _classname >> "selectionVRotorMove");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	_value = getText (configFile >> "CfgVehicles" >> _classname >> "selectionFireAnim");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
};

//create local ghost object
private _ghost = createSimpleObject [_classname, [0, 0, 5000], true];
if (isNull _ghost) exitWith
{
	hint "Failed to create vehicle placement preview.";
};
[_ghost, [_classname, "", 0, 0, [], _thingsToHide]] call BIS_fnc_adjustSimpleObject;

_ghost setPhysicsCollisionFlag false;

//apply stored animation sources so bounding box and silhouette match the actual vehicle (including slat armor / camo nets)
private _animations = _vehicleData getOrDefault ["animations", []];
private _applyGhostAnims = {
	params ["_targetGhost", "_anims"];
	if (isNull _targetGhost) exitWith {};

	private _animSourcesCfg = configFile >> "CfgVehicles" >> (typeOf _targetGhost) >> "AnimationSources";
	private _flatAnims = [];
	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if ((_animName isNotEqualTo "") and (isClass (_animSourcesCfg >> _animName)) and ((_animPhase isEqualTo 0) or (_animPhase isEqualTo 1))) then
		{
			_flatAnims pushBack _animName;
			_flatAnims pushBack _animPhase;
		};
	} forEach _anims;

	if (_flatAnims isNotEqualTo []) then
	{
		[_targetGhost, false, _flatAnims, false] call BIS_fnc_initVehicle;
	};

	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if (_animName isNotEqualTo "") then
		{
			_targetGhost animateSource [_animName, _animPhase, true];
		};
	} forEach _anims;
};

[_ghost, _animations] call _applyGhostAnims;
{
	[{
		params ["_targetGhost", "_anims", "_applyFn"];
		if (isNull _targetGhost) exitWith {};
		[_targetGhost, _anims] call _applyFn;
		if (not (isNil "macp_garagePlacementState")) then
		{
			macp_garagePlacementState set ["lastTintState", -1];
		};
	}, [_ghost, _animations, _applyGhostAnims], _x] call CBA_fnc_waitAndExecute;
} forEach [0.1, 0.4];

//compute bounding box metrics
(boundingBoxReal [_ghost, "Geometry"]) params ["_bMin", "_bMax", "_bRadius"];
private _vertOffset = (_bMin select 2) * -1;

private _minDist = (_bRadius + 1.5) max 3.5;
private _cfgMaxRange = macp_garagePlaceRange;
private _maxDist = _cfgMaxRange max (_minDist + 8);
private _startDist = ((_bRadius + 3.5) max 6) min _maxDist;

private _isShip = _classname isKindOf "Ship";
private _canFloat = (getNumber (_cfg >> "canFloat")) > 0;
private _texCount = (count (getObjectTextures _ghost)) max (count (getArray (_cfg >> "hiddenSelections")));

//show non-intrusive placement HUD overlay
"macp_garagePlacementLayer" cutRsc ["macp_garagePlacementHUD", "PLAIN", -1, false];

//initialize placement state
macp_garagePlacementState = createHashMapFromArray [
	["active", true],
	["ghost", _ghost],
	["garageType", _garageType],
	["targetUID", _targetUID],
	["vehicleId", _vehicleId],
	["vehicleData", _vehicleData],
	["isAdminMode", _isAdminMode],
	["classname", _classname],
	["displayName", _displayName],
	["isShip", _isShip],
	["canFloat", _canFloat],
	["bboxMin", _bMin],
	["bboxMax", _bMax],
	["bboxRadius", _bRadius],
	["vertOffset", _vertOffset],
	["yaw", getDir player],
	["distance", _startDist],
	["minDistance", _minDist],
	["maxDistance", _maxDist],
	["isValid", false],
	["blockReason", "Positioning..."],
	["lastTintState", -1],
	["texCount", _texCount],
	["placePosWorld", [0, 0, 0]],
	["placeVectorDir", [0, 1, 0]],
	["placeVectorUp", [0, 0, 1]],
	["shiftHeld", false],
	["altHeld", false],
	["placingUnit", player],
	["startTime", diag_tickTime]
];

//register Draw3D update loop
private _draw3DEH = addMissionEventHandler ["Draw3D", {
	[] call macp_core_fnc_updateGhostPlacement;
}];
macp_garagePlacementState set ["draw3DEH", _draw3DEH];

//intercept Left-Click via ACE DefaultAction so the player never fires their weapon while placing
private _aceActionID = [player, "DefaultAction", {
	not (isNil "macp_garagePlacementState")
}, {
	if (isNil "macp_garagePlacementState") exitWith {};
	private _startTime = macp_garagePlacementState getOrDefault ["startTime", 0];
	if ((diag_tickTime - _startTime) < 0.25) exitWith {};

	[true] call macp_core_fnc_updateGhostPlacement;
	if (isNil "macp_garagePlacementState") exitWith {};

	if (macp_garagePlacementState getOrDefault ["isValid", false]) then
	{
		[true, ""] call macp_core_fnc_endGhostPlacement;
	} else {
		private _shift = macp_garagePlacementState getOrDefault ["shiftHeld", false];
		private _ctrl = macp_garagePlacementState getOrDefault ["ctrlHeld", false];
		private _alt = macp_garagePlacementState getOrDefault ["altHeld", false];
		if (_shift and _ctrl and _alt) then
		{
			private _display = findDisplay 46;
			if (isNull _display) exitWith {playSound "addItemFailed";};

			private _popUp = _display createDisplay "macp_garageConfirmPlacementPopup";
			if (isNull _popUp) exitWith {playSound "addItemFailed";};

			macp_garagePlacementState set ["shiftHeld", false];
			macp_garagePlacementState set ["ctrlHeld", false];
			macp_garagePlacementState set ["altHeld", false];

			macp_garagePlacementState set ["popUpDisplay", _popUp];

			_popup displayAddEventHandler ["Unload", {
				params ["_popupDisplay", "_exitCode"];
				if (_exitCode isNotEqualTo 1) exitWith {};

				[true, "", true] call macp_core_fnc_endGhostPlacement;
			}];
		} else {
			playSound "addItemFailed";
		};
	};
}] call ace_common_fnc_addActionEventHandler;
macp_garagePlacementState set ["aceActionID", _aceActionID];

private _keyDownEH = _mainDisplay displayAddEventHandler ["KeyDown", {
	params ["_display", "_key", "_shift", "_ctrl", "_alt"];
	if (isNil "macp_garagePlacementState") exitWith {false;};

	macp_garagePlacementState set ["shiftHeld", _shift or {_key in [42, 54]}];
	macp_garagePlacementState set ["ctrlHeld", _ctrl or {_key in [29, 157]}];
	macp_garagePlacementState set ["altHeld", _alt or {_key in [56, 184]}];

	private _handled = false;
	private _rotStep = if (_shift) then {1} else {5};
	private _distStep = if (_shift) then {0.5} else {1.5};

	switch (_key) do
	{
		//Escape -> cancel placement
		case 1:
		{
			[false, "Vehicle placement cancelled."] call macp_core_fnc_endGhostPlacement;
			_handled = true;
		};
		//Q -> rotate counter-clockwise
		case 16:
		{
			private _yaw = ((macp_garagePlacementState get "yaw") - _rotStep) % 360;
			macp_garagePlacementState set ["yaw", _yaw];
			_handled = true;
		};
		//E -> rotate clockwise
		case 18:
		{
			private _yaw = ((macp_garagePlacementState get "yaw") + _rotStep) % 360;
			macp_garagePlacementState set ["yaw", _yaw];
			_handled = true;
		};
		//R -> move ghost further away
		case 19:
		{
			private _dist = ((macp_garagePlacementState get "distance") + _distStep) min (macp_garagePlacementState get "maxDistance");
			macp_garagePlacementState set ["distance", _dist];
			_handled = true;
		};
		//F -> pull ghost closer
		case 33:
		{
			private _dist = ((macp_garagePlacementState get "distance") - _distStep) max (macp_garagePlacementState get "minDistance");
			macp_garagePlacementState set ["distance", _dist];
			_handled = true;
		};
	};
	_handled;
}];

private _keyUpEH = _mainDisplay displayAddEventHandler ["KeyUp", {
	params ["_display", "_key", "_shift", "_ctrl", "_alt"];
	if (isNil "macp_garagePlacementState") exitWith {false;};
	macp_garagePlacementState set ["shiftHeld", _shift and {not (_key in [42, 54])}];
	macp_garagePlacementState set ["ctrlHeld", _ctrl and {not (_key in [29, 157])}];
	macp_garagePlacementState set ["altHeld", _alt and {not (_key in [56, 184])}];
	false;
}];

private _mouseBtnEH = _mainDisplay displayAddEventHandler ["MouseButtonDown", {
	params ["_display", "_button"];
	if (isNil "macp_garagePlacementState") exitWith {false;};
	//Right-click cancels placement
	if (_button isEqualTo 1) exitWith
	{
		[false, "Vehicle placement cancelled."] call macp_core_fnc_endGhostPlacement;
		true;
	};
	false;
}];

private _mouseZEH = _mainDisplay displayAddEventHandler ["MouseZChanged", {
	params ["_display", "_scroll"];
	if (isNil "macp_garagePlacementState") exitWith {false;};

	private _shift = macp_garagePlacementState getOrDefault ["shiftHeld", false];
	private _ctrl = macp_garagePlacementState getOrDefault ["ctrlHeld", false];

	if (_ctrl) then
	{
		private _step = 2.0;
		if (_shift) then {_step = 0.5;};
		private _dist = (macp_garagePlacementState get "distance") + (_scroll * _step);
		_dist = (_dist max (macp_garagePlacementState get "minDistance")) min (macp_garagePlacementState get "maxDistance");
		macp_garagePlacementState set ["distance", _dist];
	} else {
		private _step = 10;
		if (_shift) then {_step = 2;};
		private _yaw = ((macp_garagePlacementState get "yaw") + (_scroll * _step)) % 360;
		macp_garagePlacementState set ["yaw", _yaw];
	};
	true;
}];

macp_garagePlacementState set ["keyDownEH", _keyDownEH];
macp_garagePlacementState set ["keyUpEH", _keyUpEH];
macp_garagePlacementState set ["mouseBtnEH", _mouseBtnEH];
macp_garagePlacementState set ["mouseZEH", _mouseZEH];

