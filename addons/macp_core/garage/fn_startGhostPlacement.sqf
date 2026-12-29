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
if ((_classname isEqualTo "") or {not (isClass (configFile >> "CfgVehicles" >> _classname))}) exitWith
{
	hint "Cannot place vehicle: classname not loaded.";
};

private _cfg = configFile >> "CfgVehicles" >> _classname;
private _displayName = getText (_cfg >> "displayName");
if (_displayName isEqualTo "") then {_displayName = _classname;};

private _thingsToHide = ["clan"];
//check if class has simpleObject config, if not attempt to fix most issues manually
if (not (isClass (_cfg >> "SimpleObject"))) then
{
	private _turretClasses = "true" configClasses (_cfg >> "Turrets");
	{
		private _value = getText (_x >> "selectionFireAnim");
		if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	} forEach _turretClasses;

	private _value = getText (_cfg >> "selectionHRotorMove");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	_value = getText (_cfg >> "selectionVRotorMove");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
	_value = getText (_cfg >> "selectionFireAnim");
	if (_value isNotEqualTo "") then {_thingsToHide pushBackUnique _value;};
};

//create local ghost object (simple objects do not run vehicle init or randomization scripts)
private _ghost = createSimpleObject [_classname, [0, 0, 5000], true];
if (isNull _ghost) exitWith
{
	hint "Failed to create vehicle placement preview.";
};
[_ghost, [_classname, "", 0, 0, [], _thingsToHide]] call BIS_fnc_adjustSimpleObject;

_ghost setPhysicsCollisionFlag false;

//apply stored animation sources, textures, and materials once so bounding box and appearance match the actual vehicle
private _animations = _vehicleData getOrDefault ["animations", []];
private _textures = _vehicleData getOrDefault ["textures", []];
private _materials = _vehicleData getOrDefault ["materials", []];

if (_animations isNotEqualTo []) then
{
	private _animSourcesCfg = _cfg >> "AnimationSources";
	private _flatAnims = [];
	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if (_animName isNotEqualTo "") then
		{
			if (((_animPhase isEqualTo 0) or {_animPhase isEqualTo 1}) and {isClass (_animSourcesCfg >> _animName)}) then
			{
				_flatAnims pushBack _animName;
				_flatAnims pushBack _animPhase;
			};
		};
	} forEach _animations;

	if (_flatAnims isNotEqualTo []) then
	{
		[_ghost, false, _flatAnims, false] call BIS_fnc_initVehicle;
	};

	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if (_animName isNotEqualTo "") then
		{
			_ghost animateSource [_animName, _animPhase, true];
		};
	} forEach _animations;
};

{
	if (_x isNotEqualTo "") then
	{
		_ghost setObjectTexture [_forEachIndex, _x];
	};
} forEach _textures;

{
	if (_x isNotEqualTo "") then
	{
		_ghost setObjectMaterial [_forEachIndex, _x];
	};
} forEach _materials;

//compute bounding box metrics
(boundingBoxReal [_ghost, "Geometry"]) params ["_bMin", "_bMax", "_bRadius"];
_bMin params ["_x0", "_y0", "_z0"];
_bMax params ["_x1", "_y1", "_z1"];
private _boxW = (_x1 - _x0) max 0.5;
private _boxL = (_y1 - _y0) max 0.5;
private _boxH = (_z1 - _z0) max 0.5;
private _midX = (_x0 + _x1) * 0.5;
private _midY = (_y0 + _y1) * 0.5;
private _horizRadius = (0.5 * (sqrt ((_boxW * _boxW) + (_boxL * _boxL)))) max 0.6;
private _vertOffset = _z0 * -1;

//create local overhead #lightreflector sized to tightly match the vehicle bounding box
private _lightClearance = ((_horizRadius * 2.8) max (_boxH * 5.0)) max 4.5;
private _lightZ = _z1 + _lightClearance;
private _bottomDist = _lightClearance + _boxH;

//size inner cone to the bounding box corners at ground level and outer cone to the corners at roof level
private _innerAngle = (((atan (_horizRadius / _bottomDist)) * 2) max 8) min 80;
private _outerAngle = (((atan ((_horizRadius * 1.03) / _lightClearance)) * 2) max (_innerAngle + 3)) min 95;

private _slantDist = sqrt ((_bottomDist * _bottomDist) + (_horizRadius * _horizRadius));
private _attenStart = _slantDist + 0.5;
private _attenHardStart = _slantDist + 1.0;
private _attenHardEnd = _slantDist + ((_boxH * 1.25) max 3.0);

private _ghostLight = "#lightreflector" createVehicleLocal [0, 0, 5000];
if (not (isNull _ghostLight)) then
{
	_ghostLight setLightDayLight true;
	_ghostLight setLightUseFlare false;
	_ghostLight setLightIR false;
	_ghostLight setLightConePars [_outerAngle, _innerAngle, 2.0];
	_ghostLight setLightAttenuation [_attenStart, 1, 0.25, 0.05, _attenHardStart, _attenHardEnd];
	_ghostLight setLightColor [0, 0, 0];
	_ghostLight setLightAmbient [0, 0, 0];
	_ghostLight setLightIntensity 0;
};

private _minDist = (_bRadius + 1.5) max 3.5;
private _maxDist = macp_garagePlaceRange max (_minDist + 8);
private _startDist = ((_bRadius + 3.5) max 6) min _maxDist;

private _isShip = _classname isKindOf "Ship";
private _isAir = _classname isKindOf "Air";
private _canFloat = (getNumber (_cfg >> "canFloat")) > 0;
private _zRayLow = (_z0 + ((_boxH * 0.14) min 0.35)) min _z1;
private _midZ = (_zRayLow + _z1) * 0.5;
private _losLift = ((_boxH * 0.5) max 0.8) min 1.5;

//precompute 4-column homogeneous point matrices for single-command C++ matrixMultiply world transforms
private _cornersLightMat = [
	[_x0, _y0, _z0, 1], [_x1, _y0, _z0, 1], [_x1, _y1, _z0, 1], [_x0, _y1, _z0, 1],
	[_x0, _y0, _z1, 1], [_x1, _y0, _z1, 1], [_x1, _y1, _z1, 1], [_x0, _y1, _z1, 1],
	[_midX, _midY, _lightZ, 1]
];
private _rayPtsMat = [
	[_x0, _y0, _zRayLow, 1], [_x1, _y0, _zRayLow, 1], [_x1, _y1, _zRayLow, 1], [_x0, _y1, _zRayLow, 1],
	[_midX, _y1, _midZ, 1], [_midX, _y0, _midZ, 1], [_x0, _midY, _midZ, 1], [_x1, _midY, _midZ, 1]
];
private _footMidPtsMat = [
	[_midX, _y0, _z0, 1], [_midX, _y1, _z0, 1], [_x0, _midY, _z0, 1], [_x1, _midY, _z0, 1]
];
private _inset = if (_isAir) then {0.35} else {0.65};
private _sx0 = _midX + ((_x0 - _midX) * _inset);
private _sx1 = _midX + ((_x1 - _midX) * _inset);
private _sy0 = _midY + ((_y0 - _midY) * _inset);
private _sy1 = _midY + ((_y1 - _midY) * _inset);
private _supportPtsMat = [
	[_midX, _midY, _z0, 1],
	[_sx0, _sy0, _z0, 1], [_sx1, _sy0, _z0, 1], [_sx1, _sy1, _z0, 1], [_sx0, _sy1, _z0, 1]
];
private _bboxPad = [_x0 - 0.4, _x1 + 0.4, _y0 - 0.4, _y1 + 0.4, _z0 - 0.3, _z1 + 0.4];
private _nearSearchRadius = (_bRadius + 25) max 30;

//precompute HUD markup templates and valid StructuredText once per session
private _safeDisplayName = (((_displayName regexReplace ["&/g", "&amp;"]) regexReplace ["</g", "&lt;"]) regexReplace [">/g", "&gt;"]);
private _hudPrefix = format ["<t align='center' size='1.0' color='#FFFFFF'>Placing: %1</t><br/><t align='center' size='0.95'>", _safeDisplayName];
private _hudSuffix = "</t><br/><t align='center' size='0.82' color='#CCCCCC'>Scroll / Q-E: Rotate  |  Ctrl+Scroll / R-F: Distance  |  Shift: Fine  |  Right-Click / Esc: Cancel  |  Ctrl+Shift+Alt+Left-Click: Force Place</t>";
private _hudValidText = parseText (_hudPrefix + "<t color='#66EE66'>VALID PLACEMENT - Left Click to Spawn</t>" + _hudSuffix);
private _hudBlockedPrefix = _hudPrefix + "<t color='#FF5555'>BLOCKED: ";
private _hudBlockedSuffix = "</t>" + _hudSuffix;

//uncached support class filter (invoked at most once per unique classname via supportCache)
private _supportFilter = {
	if (isNull _this) exitWith {true;};
	if (
		(_this isKindOf "CAManBase") or
		{_this isKindOf "LandVehicle"} or
		{_this isKindOf "Air"} or
		{_this isKindOf "Ship"} or
		{_this isKindOf "ReammoBox"} or
		{_this isKindOf "ThingX"} or
		{_this isKindOf "Wreck"} or
		{_this isKindOf "Wall_F"} or
		{_this isKindOf "BagFence_base_F"} or
		{_this isKindOf "HBarrier_base_F"}
	) exitWith {false;};
	true;
};

//show non-intrusive placement HUD overlay
"macp_garagePlacementLayer" cutRsc ["macp_garagePlacementHUD", "PLAIN", -1, false];

//initialize placement state
macp_garagePlacementState = createHashMapFromArray [
	["active", true],
	["ghost", _ghost],
	["ghostLight", _ghostLight],
	["lightPosWorld", [0, 0, 0]],
	["lightDownVec", [0, 0, -1]],
	["lastLightRelPos", [1e6, 1e6, 1e6]],
	["lastLightRelDir", [0, 0, 0]],
	["garageType", _garageType],
	["targetUID", _targetUID],
	["vehicleId", _vehicleId],
	["vehicleData", _vehicleData],
	["isAdminMode", _isAdminMode],
	["classname", _classname],
	["displayName", _displayName],
	["isShip", _isShip],
	["canFloat", _canFloat],
	["bboxRadius", _bRadius],
	["bboxPad", _bboxPad],
	["nearSearchRadius", _nearSearchRadius],
	["nearClasses", ["CAManBase", "LandVehicle", "Air", "Ship"]],
	["cornersLightMat", _cornersLightMat],
	["rayPtsMat", _rayPtsMat],
	["footMidPtsMat", _footMidPtsMat],
	["supportPtsMat", _supportPtsMat],
	["supportOrders", [[1, 2, 3, 4], [2, 1, 3, 4], [3, 1, 2, 4], [4, 1, 2, 3]]],
	["losLift", _losLift],
	["vertOffset", _vertOffset],
	["supportFilter", _supportFilter],
	["supportCache", createHashMap],
	["otherBboxCache", createHashMap],
	["hudValidText", _hudValidText],
	["hudBlockedPrefix", _hudBlockedPrefix],
	["hudBlockedSuffix", _hudBlockedSuffix],
	["hudCache", createHashMap],
	["hudCtrl", controlNull],
	["wireValidColor", [0, 1, 0, 1]],
	["wireInvalidColor", [1, 0, 0, 1]],
	["laserLens", [((_x1 - _x0) max 0.05) + 0.1, ((_y1 - _y0) max 0.05) + 0.1, ((_z1 - _z0) max 0.05) + 0.1]],
	["useLaserWire", false],
	["lastLaserEmissive", -1],
	["laserValidColor", [0, 80, 0]],
	["laserInvalidColor", [80, 0, 0]],
	["yaw", getDir player],
	["distance", _startDist],
	["minDistance", _minDist],
	["maxDistance", _maxDist],
	["hasTransform", false],
	["hasMultiFloor", false],
	["lastPlayerASL", [0, 0, 0]],
	["lastCamStart", [0, 0, 0]],
	["lastLookVec", [0, 0, 0]],
	["lastHx", 0],
	["lastHy", 1],
	["lastDist", -1],
	["lastYaw", -999],
	["anchorX", 0],
	["anchorY", 0],
	["surfZ", 0],
	["onElevatedSurface", false],
	["placingOnWater", false],
	["isValid", false],
	["blockReason", "Positioning..."],
	["baseValid", false],
	["baseBlockReason", "Positioning..."],
	["lastBaseValid", false],
	["worldMat", []],
	["vCorners", []],
	["wCorners", []],
	["rayArgs", []],
	["raysChecked", false],
	["raysValid", true],
	["nextRayCheck", 0],
	["lastHitRayIdx", -1],
	["ghostTestPts", []],
	["wireLines", []],
	["wireDirty", true],
	["lastWireValid", -1],
	["staticCheckDone", false],
	["staticValid", true],
	["staticBlockReason", ""],
	["lastFailSupportIdx", 0],
	["waterOverheadDone", false],
	["waterOverheadValid", true],
	["lastFailWaterIdx", -1],
	["transformDirty", true],
	["lastValidateTime", -1],
	["lastAreaTime", -10],
	["lastAreaPos", [1e6, 1e6, 1e6]],
	["nextLightUpdate", 0],
	["lastLightValid", -1],
	["lastLightIntensity", -1],
	["lastVisionMode", -1],
	["lastHudValid", -1],
	["lastHudReason", ""],
	["popUpDisplay", displayNull],
	["placePosASL", [0, 0, 0]],
	["placePosAGL", [0, 0, 0]],
	["placePosWorld", [0, 0, 0]],
	["placeVectorDir", [0, 1, 0]],
	["placeVectorUp", [0, 0, 1]],
	["shiftHeld", false],
	["ctrlHeld", false],
	["altHeld", false],
	["placingUnit", player],
	["startTime", diag_tickTime]
];

//register Draw3D update loop
private _draw3DEH = addMissionEventHandler ["Draw3D", {
	false call macp_core_fnc_updateGhostPlacement;
}];
macp_garagePlacementState set ["draw3DEH", _draw3DEH];

//intercept Left-Click via ACE DefaultAction so the player never fires their weapon while placing
private _aceActionID = [player, "DefaultAction", {
	not (isNil "macp_garagePlacementState")
}, {
	if (isNil "macp_garagePlacementState") exitWith {};
	private _state = macp_garagePlacementState;
	if ((diag_tickTime - (_state get "startTime")) < 0.25) exitWith {};

	true call macp_core_fnc_updateGhostPlacement;
	if (isNil "macp_garagePlacementState") exitWith {};

	if (_state get "isValid") then
	{
		[true, ""] call macp_core_fnc_endGhostPlacement;
	} else {
		if ((_state get "shiftHeld") and {_state get "ctrlHeld"} and {_state get "altHeld"}) then
		{
			private _display = findDisplay 46;
			if (isNull _display) exitWith {playSound "addItemFailed";};

			private _popUp = _display createDisplay "macp_garageConfirmPlacementPopup";
			if (isNull _popUp) exitWith {playSound "addItemFailed";};

			_state set ["shiftHeld", false];
			_state set ["ctrlHeld", false];
			_state set ["altHeld", false];
			_state set ["popUpDisplay", _popUp];

			_popUp displayAddEventHandler ["Unload", {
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
	private _state = macp_garagePlacementState;

	_state set ["shiftHeld", _shift or {_key in [42, 54]}];
	_state set ["ctrlHeld", _ctrl or {_key in [29, 157]}];
	_state set ["altHeld", _alt or {_key in [56, 184]}];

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
			_state set ["yaw", ((_state get "yaw") - _rotStep) % 360];
			_handled = true;
		};
		//E -> rotate clockwise
		case 18:
		{
			_state set ["yaw", ((_state get "yaw") + _rotStep) % 360];
			_handled = true;
		};
		//R -> move ghost further away
		case 19:
		{
			_state set ["distance", ((_state get "distance") + _distStep) min (_state get "maxDistance")];
			_handled = true;
		};
		//F -> pull ghost closer
		case 33:
		{
			_state set ["distance", ((_state get "distance") - _distStep) max (_state get "minDistance")];
			_handled = true;
		};
	};
	_handled;
}];

private _keyUpEH = _mainDisplay displayAddEventHandler ["KeyUp", {
	params ["_display", "_key", "_shift", "_ctrl", "_alt"];
	if (isNil "macp_garagePlacementState") exitWith {false;};
	private _state = macp_garagePlacementState;
	_state set ["shiftHeld", _shift and {not (_key in [42, 54])}];
	_state set ["ctrlHeld", _ctrl and {not (_key in [29, 157])}];
	_state set ["altHeld", _alt and {not (_key in [56, 184])}];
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
	private _state = macp_garagePlacementState;

	private _shift = _state get "shiftHeld";

	if (_state get "ctrlHeld") then
	{
		private _step = if (_shift) then {0.5} else {2.0};
		private _dist = (_state get "distance") + (_scroll * _step);
		_state set ["distance", (_dist max (_state get "minDistance")) min (_state get "maxDistance")];
	} else {
		private _step = if (_shift) then {2} else {10};
		_state set ["yaw", ((_state get "yaw") + (_scroll * _step)) % 360];
	};
	true;
}];

macp_garagePlacementState set ["keyDownEH", _keyDownEH];
macp_garagePlacementState set ["keyUpEH", _keyUpEH];
macp_garagePlacementState set ["mouseBtnEH", _mouseBtnEH];
macp_garagePlacementState set ["mouseZEH", _mouseZEH];
