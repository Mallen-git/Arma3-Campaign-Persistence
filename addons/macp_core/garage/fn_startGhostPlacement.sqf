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
private _zStatLow = (_z0 + ((_boxH * 0.10) min 0.25)) min (_z1 - 0.1);
private _midZ = (_zRayLow + _z1) * 0.5;
private _dynMidZ = (_z0 + _z1) * 0.5;
private _statMidZ = (_zStatLow + _z1) * 0.5;
private _losLift = ((_boxH * 0.5) max 0.8) min 1.5;

private _ghostDynHalf = [(_boxW * 0.5) + 0.35, (_boxL * 0.5) + 0.35, (_boxH * 0.5) + 0.3];
private _ghostDynRadius = sqrt (((_ghostDynHalf # 0) * (_ghostDynHalf # 0)) + ((_ghostDynHalf # 1) * (_ghostDynHalf # 1)) + ((_ghostDynHalf # 2) * (_ghostDynHalf # 2)));
private _ghostStatHalf = [_boxW * 0.5, _boxL * 0.5, ((_z1 - _zStatLow) * 0.5) max 0.1];
private _ghostStatRadius = sqrt (((_ghostStatHalf # 0) * (_ghostStatHalf # 0)) + ((_ghostStatHalf # 1) * (_ghostStatHalf # 1)) + ((_ghostStatHalf # 2) * (_ghostStatHalf # 2)));
private _ghostStatBounds = [_x0, _x1, _y0, _y1, _zRayLow, _z1, _midX, _midY, _statMidZ];

//precompute 4-column homogeneous point matrices for single-command C++ matrixMultiply world transforms
//rows 0-7: ASL corners, row 8: overhead light, row 9: dynamic OBB center, row 10: static OBB center
private _cornersLightMat = [
	[_x0, _y0, _z0, 1], [_x1, _y0, _z0, 1], [_x1, _y1, _z0, 1], [_x0, _y1, _z0, 1],
	[_x0, _y0, _z1, 1], [_x1, _y0, _z1, 1], [_x1, _y1, _z1, 1], [_x0, _y1, _z1, 1],
	[_midX, _midY, _lightZ, 1],
	[_midX, _midY, _dynMidZ, 1],
	[_midX, _midY, _statMidZ, 1]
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
private _nearSearchRadius = (_bRadius + 25) max 30;
private _staticQueryRadius = (_horizRadius + 22) max 28;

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

//uncached filter for non-blocking mission object classes (cached per classname in staticSkipClassCache)
private _staticSkipClassFilter = {
	if (isNull _this) exitWith {true;};
	(
		(_this isKindOf "Helipad_base_F") or
		{_this isKindOf "Logic"} or
		{_this isKindOf "EmptyDetector"} or
		{_this isKindOf "Helper_Base_F"} or
		{_this isKindOf "VR_Helper_base_F"} or
		{_this isKindOf "Animal_Base_F"} or
		{_this isKindOf "GroundWeaponHolder"} or
		{_this isKindOf "WeaponHolderSimulated"} or
		{_this isKindOf "ThingEffect"} or
		{_this isKindOf "CraterLong"} or
		{_this isKindOf "Crater"}
	);
};

//reuse immutable asset caches across placement sessions (no object references stored)
if (isNil "macp_garageSupportCache") then {macp_garageSupportCache = createHashMap;};
if (isNil "macp_garageSkipClassCache") then {macp_garageSkipClassCache = createHashMap;};
if (isNil "macp_garageModelMetaCache") then {macp_garageModelMetaCache = createHashMap;};
if (isNil "macp_garageOtherBboxCache") then {macp_garageOtherBboxCache = createHashMap;};

//uncached per-.p3d model metadata inspector (invoked at most once per unique model path via macp_garageModelMetaCache)
//returns [] to ignore model, or [isVeg, isBush, hasGeom, canCollapse, nonSupport, bCenter, bHalf, bUnscaled, bMaxCornerDist, bMinZ]
private _modelMetaFn = {
	params ["_obj", "_modelPath"];
	private _propClass = "";
	private _propMap = "";
	private _propDamage = "";
	{
		switch (toLower (trim (_x # 0))) do
		{
			case "class": {_propClass = toLower (trim (_x # 1));};
			case "map": {_propMap = toLower (trim (_x # 1));};
			case "damage";
			case "dammage": {_propDamage = toLower (trim (_x # 1));};
		};
	} forEach (namedProperties _obj);

	private _isBush = (_propClass in ["bush", "bushsoft", "bushhard"]) or {_propMap isEqualTo "bush"};
	private _isVeg = _isBush or {_propClass in ["tree", "treesoft", "treehard"]} or {_propMap in ["tree", "small tree"]};

	//fallback path classification for modded vegetation lacking named properties
	if (not _isVeg) then
	{
		private _lp = toLower _modelPath;
		if ((_lp find "\bush\") isNotEqualTo -1) then
		{
			_isBush = true;
			_isVeg = true;
		} else {
			if ((_lp find "\tree\") isNotEqualTo -1) then
			{
				_isVeg = true;
			};
		};
	};

	(boundingBoxReal [_obj, "Geometry"]) params ["_bMin", "_bMax", "_bRad"];
	private _hasGeom = _bRad > 0.05;

	if ((not _hasGeom) and _isVeg) then
	{
		//soft/modded vegetation without Geometry LOD: fall back to Fire/View/Visual bounds with horizontal leaf inset
		(boundingBoxReal [_obj, "FireGeometry"]) params ["_fMin", "_fMax", "_fRad"];
		if (_fRad > 0.05) then
		{
			_bMin = _fMin;
			_bMax = _fMax;
			_bRad = _fRad;
		} else {
			(boundingBoxReal [_obj, "ViewGeometry"]) params ["_vMin", "_vMax", "_vRad"];
			if (_vRad > 0.05) then
			{
				_bMin = _vMin;
				_bMax = _vMax;
				_bRad = _vRad;
			} else {
				(0 boundingBoxReal _obj) params ["_cMin", "_cMax", "_cRad"];
				_bMin = _cMin;
				_bMax = _cMax;
				_bRad = _cRad;
			};
		};
		if (_bRad > 0.05) then
		{
			private _w = (_bMax # 0) - (_bMin # 0);
			private _l = (_bMax # 1) - (_bMin # 1);
			private _h = (_bMax # 2) - (_bMin # 2);
			//ignore tiny flat non-colliding ground ferns/tufts
			if ((_h < 0.45) and {(_w max _l) < 0.7}) then
			{
				_bRad = 0;
			} else {
				private _mx = ((_bMin # 0) + (_bMax # 0)) * 0.5;
				private _my = ((_bMin # 1) + (_bMax # 1)) * 0.5;
				private _hw = (_w * 0.39) max 0.15;
				private _hl = (_l * 0.39) max 0.15;
				_bMin = [_mx - _hw, _my - _hl, _bMin # 2];
				_bMax = [_mx + _hw, _my + _hl, _bMax # 2];
			};
		};
	};

	if (_bRad <= 0.05) exitWith {[];};

	_bMin params ["_x0", "_y0", "_z0"];
	_bMax params ["_x1", "_y1", "_z1"];
	private _bCenter = [(_x0 + _x1) * 0.5, (_y0 + _y1) * 0.5, (_z0 + _z1) * 0.5];
	private _hx = (_x1 - _x0) * 0.5;
	private _hy = (_y1 - _y0) * 0.5;
	private _hz = (_z1 - _z0) * 0.5;
	private _ohxU = _hx max 0.03;
	private _ohyU = _hy max 0.03;
	private _ohzU = _hz max 0.03;
	private _oRadU = sqrt ((_ohxU * _ohxU) + (_ohyU * _ohyU) + (_ohzU * _ohzU));
	private _maxX = (abs _x0) max (abs _x1);
	private _maxY = (abs _y0) max (abs _y1);
	private _maxZ = (abs _z0) max (abs _z1);
	private _bMaxCornerDist = sqrt ((_maxX * _maxX) + (_maxY * _maxY) + (_maxZ * _maxZ));

	private _canCollapse = _isVeg or {_propDamage in ["tree", "wall", "tent"]};
	private _nonSupport = _isVeg or {_propDamage in ["tree", "tent"]};
	[
		_isVeg,
		_isBush,
		_hasGeom,
		_canCollapse,
		_nonSupport,
		_bCenter,
		[_hx, _hy, _hz],
		[_ohxU, _ohyU, _ohzU, _oRadU],
		_bMaxCornerDist,
		_z0
	];
};

//builds world-space OBB [oC, oX, oY, oZ, ohx, ohy, ohz, oRad] using native orientation vectors + single center transform
private _objWorldOBBFn = {
	params ["_obj", "_bCenter", "_bHalf", "_bUnscaled", ["_padH", 0], ["_padV", 0]];
	private _ex = vectorSide _obj;
	private _ey = vectorDir _obj;
	private _ez = vectorUp _obj;
	private _sx2 = vectorMagnitudeSqr _ex;
	private _sy2 = vectorMagnitudeSqr _ey;
	private _sz2 = vectorMagnitudeSqr _ez;
	if ((_sx2 < 1e-8) or {_sy2 < 1e-8} or {_sz2 < 1e-8}) exitWith {[];};

	private _oC = _obj modelToWorldWorld _bCenter;

	//unscaled fast path: avoid sqrt, divisions, and normalized vector allocations
	if ((abs (_sx2 - 1) < 0.002) and {abs (_sy2 - 1) < 0.002} and {abs (_sz2 - 1) < 0.002}) exitWith
	{
		[_oC, _ex, _ey, _ez, _bUnscaled # 0, _bUnscaled # 1, _bUnscaled # 2, _bUnscaled # 3];
	};

	private _sx = sqrt _sx2;
	private _sy = sqrt _sy2;
	private _sz = sqrt _sz2;
	private _ohx = (((_bHalf # 0) * _sx) + _padH) max 0.03;
	private _ohy = (((_bHalf # 1) * _sy) + _padH) max 0.03;
	private _ohz = (((_bHalf # 2) * _sz) + _padV) max 0.03;
	private _oRad = sqrt ((_ohx * _ohx) + (_ohy * _ohy) + (_ohz * _ohz));
	[
		_oC,
		_ex vectorMultiply (1 / _sx),
		_ey vectorMultiply (1 / _sy),
		_ez vectorMultiply (1 / _sz),
		_ohx, _ohy, _ohz, _oRad
	];
};

//exact 3D OBB-vs-OBB Separating Axis Theorem (15 axes with progressive early-out)
//accepts [ghostOBB, otherOBB]; returns [] if separated, or [dx, dy, dz, extX, extY, extZ] if overlapping
private _obbOverlapFn = {
	(_this # 0) params ["_gC", "_gX", "_gY", "_gZ", "_ghx", "_ghy", "_ghz"];
	(_this # 1) params ["_oC", "_oX", "_oY", "_oZ", "_ohx", "_ohy", "_ohz"];

	private _dW = _oC vectorDiff _gC;
	private _dx = _dW vectorDotProduct _gX;
	private _r00 = _gX vectorDotProduct _oX;
	private _r01 = _gX vectorDotProduct _oY;
	private _r02 = _gX vectorDotProduct _oZ;
	private _a00 = (abs _r00) + 0.0001;
	private _a01 = (abs _r01) + 0.0001;
	private _a02 = (abs _r02) + 0.0001;
	private _extX = (_ohx * _a00) + (_ohy * _a01) + (_ohz * _a02);
	if ((abs _dx) > (_ghx + _extX)) exitWith {[];};

	private _dy = _dW vectorDotProduct _gY;
	private _r10 = _gY vectorDotProduct _oX;
	private _r11 = _gY vectorDotProduct _oY;
	private _r12 = _gY vectorDotProduct _oZ;
	private _a10 = (abs _r10) + 0.0001;
	private _a11 = (abs _r11) + 0.0001;
	private _a12 = (abs _r12) + 0.0001;
	private _extY = (_ohx * _a10) + (_ohy * _a11) + (_ohz * _a12);
	if ((abs _dy) > (_ghy + _extY)) exitWith {[];};

	private _dz = _dW vectorDotProduct _gZ;
	private _r20 = _gZ vectorDotProduct _oX;
	private _r21 = _gZ vectorDotProduct _oY;
	private _r22 = _gZ vectorDotProduct _oZ;
	private _a20 = (abs _r20) + 0.0001;
	private _a21 = (abs _r21) + 0.0001;
	private _a22 = (abs _r22) + 0.0001;
	private _extZ = (_ohx * _a20) + (_ohy * _a21) + (_ohz * _a22);
	if ((abs _dz) > (_ghz + _extZ)) exitWith {[];};

	//other box local axes oX, oY, oZ
	if ((abs ((_dx * _r00) + (_dy * _r10) + (_dz * _r20))) > (_ohx + (_ghx * _a00) + (_ghy * _a10) + (_ghz * _a20))) exitWith {[];};
	if ((abs ((_dx * _r01) + (_dy * _r11) + (_dz * _r21))) > (_ohy + (_ghx * _a01) + (_ghy * _a11) + (_ghz * _a21))) exitWith {[];};
	if ((abs ((_dx * _r02) + (_dy * _r12) + (_dz * _r22))) > (_ohz + (_ghx * _a02) + (_ghy * _a12) + (_ghz * _a22))) exitWith {[];};

	//cross-product axes gAxis_i x oAxis_j
	if ((abs ((_dz * _r10) - (_dy * _r20))) > ((_ghy * _a20) + (_ghz * _a10) + (_ohy * _a02) + (_ohz * _a01))) exitWith {[];};
	if ((abs ((_dz * _r11) - (_dy * _r21))) > ((_ghy * _a21) + (_ghz * _a11) + (_ohx * _a02) + (_ohz * _a00))) exitWith {[];};
	if ((abs ((_dz * _r12) - (_dy * _r22))) > ((_ghy * _a22) + (_ghz * _a12) + (_ohx * _a01) + (_ohy * _a00))) exitWith {[];};

	if ((abs ((_dx * _r20) - (_dz * _r00))) > ((_ghx * _a20) + (_ghz * _a00) + (_ohy * _a12) + (_ohz * _a11))) exitWith {[];};
	if ((abs ((_dx * _r21) - (_dz * _r01))) > ((_ghx * _a21) + (_ghz * _a01) + (_ohx * _a12) + (_ohz * _a10))) exitWith {[];};
	if ((abs ((_dx * _r22) - (_dz * _r02))) > ((_ghx * _a22) + (_ghz * _a02) + (_ohx * _a11) + (_ohy * _a10))) exitWith {[];};

	if ((abs ((_dy * _r00) - (_dx * _r10))) > ((_ghx * _a10) + (_ghy * _a00) + (_ohy * _a22) + (_ohz * _a21))) exitWith {[];};
	if ((abs ((_dy * _r01) - (_dx * _r11))) > ((_ghx * _a11) + (_ghy * _a01) + (_ohx * _a22) + (_ohz * _a20))) exitWith {[];};
	if ((abs ((_dy * _r02) - (_dx * _r12))) > ((_ghx * _a12) + (_ghy * _a02) + (_ohx * _a21) + (_ohy * _a20))) exitWith {[];};

	[_dx, _dy, _dz, _extX, _extY, _extZ];
};

//checks whether a raycast-hit object is a valid structural support surface (rejecting units, vehicles, props, trees, and bushes)
private _isValidSupportObjFn = {
	params ["_obj", "_supportFilter", "_supportCache", "_modelMetaFn", "_modelMetaCache"];
	if (isNull _obj) exitWith {true;};
	private _ok = true;
	private _oType = typeOf _obj;
	if (_oType isNotEqualTo "") then
	{
		private _clsOk = _supportCache get _oType;
		if (isNil "_clsOk") then
		{
			_clsOk = _obj call _supportFilter;
			_supportCache set [_oType, _clsOk];
		};
		if (not _clsOk) then {_ok = false;};
	};
	if (not _ok) exitWith {false;};
	private _modelPath = (getModelInfo _obj) # 1;
	if (_modelPath isNotEqualTo "") then
	{
		private _meta = _modelMetaCache get _modelPath;
		if (isNil "_meta") then
		{
			_meta = [_obj, _modelPath] call _modelMetaFn;
			_modelMetaCache set [_modelPath, _meta];
		};
		if ((_meta isNotEqualTo []) and {(_meta # 4) or {(_meta # 3) and {(damage _obj) >= 0.95}}}) then {_ok = false;};
	};
	_ok;
};

//finds the first physically solid hit from a lineIntersectsSurfaces result, ignoring hidden or collapsed trees/bushes/fences/props
//returns [] if clear, or [hitObj, isVeg, canCollapse]
private _firstSolidHitFn = {
	params ["_hits", "_modelMetaFn", "_modelMetaCache"];
	private _res = [];
	{
		private _hitObj = _x # 2;
		if (isNull _hitObj) exitWith
		{
			_res = [objNull, false, false];
		};
		if (isObjectHidden _hitObj) then {continue;};

		private _hPath = (getModelInfo _hitObj) # 1;
		private _hMeta = [];
		if (_hPath isNotEqualTo "") then
		{
			_hMeta = _modelMetaCache get _hPath;
			if (isNil "_hMeta") then
			{
				_hMeta = [_hitObj, _hPath] call _modelMetaFn;
				_modelMetaCache set [_hPath, _hMeta];
			};
		};

		private _isVeg = false;
		private _canCollapse = false;
		if (_hMeta isNotEqualTo []) then
		{
			_isVeg = _hMeta # 0;
			_canCollapse = _hMeta # 3;
		};

		if (_canCollapse and {(damage _hitObj) >= 0.95}) then
		{
			private _hType = typeOf _hitObj;
			private _isWreck = (_hType isNotEqualTo "") and {(_hitObj isKindOf "LandVehicle") or {_hitObj isKindOf "Air"} or {_hitObj isKindOf "Ship"} or {_hitObj isKindOf "Wreck"}};
			if (not _isWreck) then {continue;};
		};

		_res = [_hitObj, _isVeg, _canCollapse];
		break;
	} forEach _hits;
	_res;
};

//executes a batch of local Tier-2 GEOM/PHYSX ray pairs using parallel lineIntersectsSurfaces
//returns [] if clear, or [rayIndex, [hitObj, hitIsVeg, hitCollapse]]
private _runTier2RayBatchFn = {
	params ["_ptsMat", "_worldMat", "_ghost", "_firstSolidHitFn", "_modelMetaFn", "_modelMetaCache"];
	if (_ptsMat isEqualTo []) exitWith {[];};
	private _probeW = _ptsMat matrixMultiply _worldMat;
	private _probeLast = (count _probeW) - 2;
	private _queries = [];
	for "_i" from 0 to _probeLast step 2 do
	{
		_queries pushBack [_probeW # _i, _probeW # (_i + 1), _ghost, objNull, true, 4, "GEOM", "PHYSX"];
	};
	private _res = [];
	{
		if (_x isEqualTo []) then {continue;};
		private _solidHit = [_x, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn;
		if (_solidHit isNotEqualTo []) exitWith
		{
			_res = [_forEachIndex, _solidHit];
		};
	} forEach (lineIntersectsSurfaces [_queries]);
	_res;
};

//spatially cached map-baked terrain obstacle broadphase (refreshes ONLY when anchor drifts > 8 m; map terrain objects never move)
//reuses session-persistent terrainObjCache and defers OBB construction until an object actually comes near the ghost
private _refreshTerrainCacheFn = {
	params ["_state", "_anchorX", "_anchorY"];

	private _cachePos = _state get "terrainCachePos";
	private _cdx = _anchorX - (_cachePos # 0);
	private _cdy = _anchorY - (_cachePos # 1);
	if (((_cdx * _cdx) + (_cdy * _cdy)) <= 64) exitWith {false;};

	_state set ["terrainCachePos", [_anchorX, _anchorY]];
	_state set ["staticObsDone", false];

	private _queryRad = _state get "staticQueryRadius";
	private _gStatRad = _state get "ghostStatRadius";
	private _modelMetaFn = _state get "modelMetaFn";
	private _modelMetaCache = _state get "modelMetaCache";
	private _terrainObjCache = _state get "terrainObjCache";

	private _smallPos = [];
	private _smallData = [];
	private _smallMaxRad = 0;
	private _largePos = [];
	private _largeData = [];
	private _largeMaxRad = 0;

	{
		private _obj = _x;
		if ((isNull _obj) or {isObjectHidden _obj}) then {continue;};

		private _key = getObjectID _obj;
		if (_key isEqualTo "") then {_key = str _obj;};
		private _entry = _terrainObjCache get _key;

		if (isNil "_entry") then
		{
			if (((getObjectType _obj) isNotEqualTo 1) or {(getPhysicsCollisionFlag _obj) isEqualTo [false]}) then
			{
				_terrainObjCache set [_key, false];
				continue;
			};

			private _modelPath = (getModelInfo _obj) # 1;
			if (_modelPath isEqualTo "") then
			{
				_terrainObjCache set [_key, false];
				continue;
			};

			private _meta = _modelMetaCache get _modelPath;
			if (isNil "_meta") then
			{
				_meta = [_obj, _modelPath] call _modelMetaFn;
				_modelMetaCache set [_modelPath, _meta];
			};
			if (_meta isEqualTo []) then
			{
				_terrainObjCache set [_key, false];
				continue;
			};

			private _canCollapse = _meta # 3;
			private _posW = getPosWorld _obj;
			private _scale = getObjectScale _obj;
			private _looseRad = if ((abs (_scale - 1)) < 0.002) then
			{
				(_meta # 8) + 0.15
			} else {
				((_meta # 8) * ((_scale max 0.1) * 1.25)) + 0.2
			};
			private _maxD = _gStatRad + _looseRad;

			//entry: [centerW, maxDSqr, obj, canCollapse, isVeg, isBush, hasGeom, meta, obb, isTier1, trunkAnchorW, looseRad, posW]
			_entry = [_posW, _maxD * _maxD, _obj, _canCollapse, _meta # 0, _meta # 1, _meta # 2, _meta, [], false, [], _looseRad, _posW];
			_terrainObjCache set [_key, _entry];
		};

		if (_entry isEqualTo false) then {continue;};
		if ((_entry # 3) and {(damage _obj) >= 0.95}) then {continue;};

		private _looseRad = _entry # 11;
		if (_looseRad <= 6.0) then
		{
			_smallPos pushBack (_entry # 12);
			_smallData pushBack _entry;
			if (_looseRad > _smallMaxRad) then {_smallMaxRad = _looseRad;};
		} else {
			_largePos pushBack (_entry # 12);
			_largeData pushBack _entry;
			if (_looseRad > _largeMaxRad) then {_largeMaxRad = _looseRad;};
		};
	} forEach (nearestTerrainObjects [[_anchorX, _anchorY], [], _queryRad, false, true]);

	_state set ["terrainSmallPos", _smallPos];
	_state set ["terrainSmallData", _smallData];
	_state set ["terrainSmallMaxRad", _smallMaxRad];
	_state set ["terrainLargePos", _largePos];
	_state set ["terrainLargeData", _largeData];
	_state set ["terrainLargeMaxRad", _largeMaxRad];
	true;
};

//spatially cached mission/Eden/Zeus/simple object broadphase (decoupled from terrain cache; preserves cached OBBs when unchanged)
private _refreshMissionCacheFn = {
	params ["_state", "_anchorX", "_anchorY", "_refZ", "_now", "_forceRefresh"];

	private _cachePos = _state get "missionCachePos";
	private _cacheElapsed = _now - (_state get "missionCacheTime");
	private _cdx = _anchorX - (_cachePos # 0);
	private _cdy = _anchorY - (_cachePos # 1);
	private _cdz = _refZ - (_cachePos # 2);
	private _movedFar = ((_cdx * _cdx) + (_cdy * _cdy) + (_cdz * _cdz)) > 64;
	private _stale = (_cacheElapsed >= 1.5) or {_forceRefresh and {_cacheElapsed >= 0.25}};

	if ((not _movedFar) and {not _stale}) exitWith {false;};

	_state set ["missionCachePos", [_anchorX, _anchorY, _refZ]];
	_state set ["missionCacheTime", _now];

	private _ghost = _state get "ghost";
	private _ghostLight = _state get "ghostLight";
	private _player = player;
	private _queryRad = _state get "staticQueryRadius";
	private _anchorASL = [_anchorX, _anchorY, _refZ];
	private _anchorAGL = ASLToAGL _anchorASL;

	private _skipClassFilter = _state get "staticSkipClassFilter";
	private _skipClassCache = _state get "staticSkipClassCache";

	//1) Mission/Eden/Zeus entity objects (using "All" skips insects, footprints, particles, lights, and untyped terrain clutter in C++)
	private _filteredObjs = [];
	{
		private _obj = _x;
		if ((isNull _obj) or {_obj isEqualTo _ghost} or {_obj isEqualTo _ghostLight} or {_obj isEqualTo _player}) then {continue;};
		if ((isObjectHidden _obj) or {not (isNull objectParent _obj)}) then {continue;};

		private _objType = getObjectType _obj;
		if (_objType in [2, 4, 16, 32]) then {continue;};
		//map-baked terrain buildings and simple objects are handled by terrainCache and allSimpleObjects below
		if ((_objType isEqualTo 1) and {((getObjectID _obj) isNotEqualTo "") or {isSimpleObject _obj}}) then {continue;};
		if ((getPhysicsCollisionFlag _obj) isEqualTo [false]) then {continue;};

		private _oType = typeOf _obj;
		if (_oType isNotEqualTo "") then
		{
			private _skipCls = _skipClassCache get _oType;
			if (isNil "_skipCls") then
			{
				_skipCls = _obj call _skipClassFilter;
				_skipClassCache set [_oType, _skipCls];
			};
			if (_skipCls) then {continue;};

			//living units & vehicles are validated live at high cadence in Check 3; corpses do not block
			if (_obj isKindOf "CAManBase") then {continue;};
			if (((_obj isKindOf "LandVehicle") or {_obj isKindOf "Air"} or {_obj isKindOf "Ship"}) and {alive _obj}) then {continue;};
		};

		_filteredObjs pushBack _obj;
	} forEach (_anchorAGL nearObjects ["All", _queryRad]);

	//2) Simple Objects filtered in native C++ in 3D PositionWorld space via inAreaArray
	private _allSimple = allSimpleObjects [];
	if (_allSimple isNotEqualTo []) then
	{
		{
			private _obj = _x;
			if ((isNull _obj) or {_obj isEqualTo _ghost} or {isObjectHidden _obj}) then {continue;};
			if ((getPhysicsCollisionFlag _obj) isEqualTo [false]) then {continue;};

			private _oType = typeOf _obj;
			if (_oType isNotEqualTo "") then
			{
				private _skipCls = _skipClassCache get _oType;
				if (isNil "_skipCls") then
				{
					_skipCls = _obj call _skipClassFilter;
					_skipClassCache set [_oType, _skipCls];
				};
				if (_skipCls) then {continue;};
				if (_obj isKindOf "CAManBase") then {continue;};
			};

			_filteredObjs pushBack _obj;
		} forEach (_allSimple inAreaArray [_anchorASL, _queryRad, _queryRad, 0, false, _queryRad, true]);
	};

	//fast skip: when the nearby mission/simple object list has not changed, keep existing OBB caches and avoid invalidating Check 4
	if ((not _movedFar) and {not _forceRefresh} and {_filteredObjs isEqualTo (_state get "prevMissionObjList")}) exitWith {false;};

	_state set ["prevMissionObjList", _filteredObjs];
	_state set ["staticObsDone", false];

	private _modelMetaFn = _state get "modelMetaFn";
	private _modelMetaCache = _state get "modelMetaCache";
	private _prevEntryMap = _state get "missionEntryMap";
	private _newEntryMap = createHashMap;

	private _smallObjs = [];
	private _smallData = [];
	private _smallMaxRad = 0;
	private _largeData = [];

	{
		private _obj = _x;
		private _objKey = str _obj;
		private _entry = _prevEntryMap get _objKey;

		//verify exact object identity before reusing cached OBB entry
		if ((not (isNil "_entry")) and {(_entry # 0) isEqualTo _obj}) then
		{
			if ((_entry # 1) and {(damage _obj) >= 0.95}) then {continue;};
			_newEntryMap set [_objKey, _entry];
		} else {
			private _modelPath = (getModelInfo _obj) # 1;
			if (_modelPath isEqualTo "") then {continue;};

			private _meta = _modelMetaCache get _modelPath;
			if (isNil "_meta") then
			{
				_meta = [_obj, _modelPath] call _modelMetaFn;
				_modelMetaCache set [_modelPath, _meta];
			};
			if (_meta isEqualTo []) then {continue;};

			private _oType = typeOf _obj;
			private _isWreck = (_oType isNotEqualTo "") and {(_obj isKindOf "LandVehicle") or {_obj isKindOf "Air"} or {_obj isKindOf "Ship"} or {_obj isKindOf "Wreck"}};
			private _collapseCheck = (_meta # 3) and {not _isWreck};
			if (_collapseCheck and {(damage _obj) >= 0.95}) then {continue;};

			private _scale = getObjectScale _obj;
			private _looseRad = if ((abs (_scale - 1)) < 0.002) then
			{
				(_meta # 8) + 0.15
			} else {
				((_meta # 8) * ((_scale max 0.1) * 1.25)) + 0.2
			};

			//entry: [obj, collapseCheck, isVeg, isBush, hasGeom, isWreck, meta, looseRad, cachedPosW, cachedDir, cachedUp, cachedOBB, ver, trunkAnchorW]
			_entry = [_obj, _collapseCheck, _meta # 0, _meta # 1, _meta # 2, _isWreck, _meta, _looseRad, [], [], [], [], 0, []];
			_newEntryMap set [_objKey, _entry];
		};

		private _looseRad = _entry # 7;
		if (_looseRad <= 6.0) then
		{
			_smallObjs pushBack _obj;
			_smallData pushBack _entry;
			if (_looseRad > _smallMaxRad) then {_smallMaxRad = _looseRad;};
		} else {
			_largeData pushBack _entry;
		};
	} forEach _filteredObjs;

	_state set ["missionEntryMap", _newEntryMap];
	_state set ["missionSmallObjs", _smallObjs];
	_state set ["missionSmallData", _smallData];
	_state set ["missionSmallMaxRad", _smallMaxRad];
	_state set ["missionLargeData", _largeData];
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
	["ghostDynHalf", _ghostDynHalf],
	["ghostDynRadius", _ghostDynRadius],
	["ghostStatHalf", _ghostStatHalf],
	["ghostStatRadius", _ghostStatRadius],
	["ghostStatBounds", _ghostStatBounds],
	["ghostDynCenterW", [0, 0, 0]],
	["ghostStatCenterW", [0, 0, 0]],
	["ghostDynOBB", []],
	["ghostStatOBB", []],
	["nearSearchRadius", _nearSearchRadius],
	["staticQueryRadius", _staticQueryRadius],
	["nearClasses", ["CAManBase", "LandVehicle", "Air", "Ship"]],
	["cornersLightMat", _cornersLightMat],
	["rayPtsMat", _rayPtsMat],
	["footMidPtsMat", _footMidPtsMat],
	["supportPtsMat", _supportPtsMat],
	["supportOrders", [[1, 2, 3, 4], [2, 1, 3, 4], [3, 1, 2, 4], [4, 1, 2, 3]]],
	["losLift", _losLift],
	["vertOffset", _vertOffset],
	["supportFilter", _supportFilter],
	["supportCache", macp_garageSupportCache],
	["staticSkipClassFilter", _staticSkipClassFilter],
	["staticSkipClassCache", macp_garageSkipClassCache],
	["modelMetaFn", _modelMetaFn],
	["modelMetaCache", macp_garageModelMetaCache],
	["objWorldOBBFn", _objWorldOBBFn],
	["obbOverlapFn", _obbOverlapFn],
	["isValidSupportObjFn", _isValidSupportObjFn],
	["firstSolidHitFn", _firstSolidHitFn],
	["runTier2RayBatchFn", _runTier2RayBatchFn],
	["refreshTerrainCacheFn", _refreshTerrainCacheFn],
	["refreshMissionCacheFn", _refreshMissionCacheFn],
	["otherBboxCache", macp_garageOtherBboxCache],
	["terrainCachePos", [1e6, 1e6]],
	["terrainObjCache", createHashMap],
	["terrainSmallPos", []],
	["terrainSmallData", []],
	["terrainSmallMaxRad", 0],
	["terrainLargePos", []],
	["terrainLargeData", []],
	["terrainLargeMaxRad", 0],
	["missionCachePos", [1e6, 1e6, 1e6]],
	["missionCacheTime", -10],
	["prevMissionObjList", []],
	["missionEntryMap", createHashMap],
	["missionSmallObjs", []],
	["missionSmallData", []],
	["missionSmallMaxRad", 0],
	["missionLargeData", []],
	["lastMissionSig", []],
	["lastTier2RayLocal", []],
	["staticObsDone", false],
	["staticObsValid", true],
	["staticObsBlockReason", ""],
	["lastBlockStaticObj", objNull],
	["lastBlockStaticHadObj", false],
	["lastBlockStaticCollapse", false],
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
	["raysBlockReason", ""],
	["nextRayCheck", 0],
	["lastHitRayIdx", -1],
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

//register Draw3D update loop directly without per-frame wrapper closure
private _draw3DEH = addMissionEventHandler ["Draw3D", macp_core_fnc_updateGhostPlacement];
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
