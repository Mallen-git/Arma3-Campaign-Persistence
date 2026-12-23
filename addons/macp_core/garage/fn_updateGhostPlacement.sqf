/*
	Author: Mallen

	Description:
		Per-frame Draw3D update for ghost vehicle positioning, surface/water snapping, anti-clipping validation, and wireframe rendering

	Parameter(s):
		None

	Returns:
		None

	Examples:
		[] call macp_core_fnc_updateGhostPlacement;
*/
if (isNil "macp_garagePlacementState") exitWith {};

private _state = macp_garagePlacementState;
private _ghost = _state getOrDefault ["ghost", objNull];
if (isNull _ghost) exitWith
{
	[false, ""] call macp_core_fnc_endGhostPlacement;
};

private _garageType = _state get "garageType";
private _isAdminMode = _state get "isAdminMode";

//auto-cancel if player is incapacitated, dead, in a vehicle, or leaves the garage area
if (
	(not (alive player)) or
	(not (isNull objectParent player)) or
	(player getVariable ["ACE_isUnconscious", false]) or
	(not (isNull (findDisplay 312)))
) exitWith
{
	[false, "Vehicle placement cancelled."] call macp_core_fnc_endGhostPlacement;
};

if ((not _isAdminMode) and (not ([_garageType, player] call macp_core_fnc_isInGarageArea))) exitWith
{
	[false, "Placement cancelled: you left the garage area."] call macp_core_fnc_endGhostPlacement;
};

private _distance = _state get "distance";
private _yaw = _state get "yaw";
private _isShip = _state get "isShip";
private _canFloat = _state get "canFloat";
private _bMin = _state get "bboxMin";
private _bMax = _state get "bboxMax";
private _bRadius = _state get "bboxRadius";

//project placement anchor along horizontal camera look direction
private _camStart = AGLToASL (positionCameraToWorld [0, 0, 0]);
private _camAhead = AGLToASL (positionCameraToWorld [0, 0, 1]);
private _lookVec = _camAhead vectorDiff _camStart;
private _horizVec = [_lookVec select 0, _lookVec select 1, 0];
if ((vectorMagnitude _horizVec) < 0.001) then
{
	_horizVec = [sin (getDir player), cos (getDir player), 0];
} else {
	_horizVec = vectorNormalized _horizVec;
};

private _playerASL = getPosASL player;
private _anchorX = (_playerASL select 0) + ((_horizVec select 0) * _distance);
private _anchorY = (_playerASL select 1) + ((_horizVec select 1) * _distance);
private _terrainZ = getTerrainHeightASL [_anchorX, _anchorY];
private _isOverWater = surfaceIsWater [_anchorX, _anchorY];

//raycast downward to detect terrain, pads, hangar floors, bridges, and carrier decks
private _rayTopZ = ((_playerASL select 2) + 1.8) max (_terrainZ + 1.8);
private _rayBotZ = ((_playerASL select 2) - 25) min (_terrainZ - 2);
private _surfHits = lineIntersectsSurfaces [
	[_anchorX, _anchorY, _rayTopZ],
	[_anchorX, _anchorY, _rayBotZ],
	_ghost,
	player,
	true,
	5,
	"GEOM",
	"FIRE"
];

private _surfZ = _terrainZ;
private _surfNormal = surfaceNormal [_anchorX, _anchorY];
private _onElevatedSurface = false;

//pick the first upward-facing surface so ceiling/deck undersides straddling _rayTopZ are ignored
private _validHitIdx = _surfHits findIf { ((_x select 1) select 2) > 0.1 };
if (_validHitIdx isNotEqualTo -1) then
{
	(_surfHits select _validHitIdx) params ["_hitPos", "_hitNormal", "_hitObj"];
	_surfZ = _hitPos select 2;
	if ((vectorMagnitude _hitNormal) > 0.001) then
	{
		_surfNormal = vectorNormalized _hitNormal;
	};
	if ((not (isNull _hitObj)) and ((_surfZ - _terrainZ) > 0.25)) then
	{
		_onElevatedSurface = true;
	};
};

//determine final surface height, normal, and validity
private _isValid = true;
private _blockReason = "";
private _finalZ = _surfZ + 0.05;
private _finalNormal = _surfNormal;
private _placingOnWater = false;

if (_isShip) then
{
	_finalZ = 0;
	_finalNormal = [0, 0, 1];
	_placingOnWater = true;
	if ((not _isOverWater) or (_terrainZ > -0.5)) then
	{
		_isValid = false;
		_blockReason = "Ships and boats must be placed on water";
	};
} else {
	if (_canFloat and _isOverWater and (not _onElevatedSurface) and {_surfZ < 0}) then
	{
		_finalZ = 0;
		_finalNormal = [0, 0, 1];
		_placingOnWater = true;
	} else {
		if ((not _onElevatedSurface) and {_surfZ < -0.15}) then
		{
			_isValid = false;
			_blockReason = "Cannot place this vehicle in water";
		};
	};
};

//compute aligned forward vector orthogonal to surface normal
private _dirVec = [sin _yaw, cos _yaw, 0];
private _rightVec = _dirVec vectorCrossProduct _finalNormal;
private _alignedDir = _dirVec;
if ((vectorMagnitude _rightVec) > 0.001) then
{
	_alignedDir = vectorNormalized (_finalNormal vectorCrossProduct (vectorNormalized _rightVec));
};

private _placePosASL = [_anchorX, _anchorY, _finalZ];
_ghost setPosASL _placePosASL;
_ghost setVectorDirAndUp [_alignedDir, _finalNormal];

_state set ["placePosASL", _placePosASL];
_state set ["placeVectorDir", _alignedDir];
_state set ["placeVectorUp", _finalNormal];

//slope check for non-water placement (max ~25 degrees)
if (_isValid and (not _placingOnWater) and ((_finalNormal select 2) < 0.906)) then
{
	_isValid = false;
	_blockReason = "Surface slope is too steep";
};

//compute full 3D bounding box corners in world ASL
_bMin params ["_x0", "_y0", "_z0"];
_bMax params ["_x1", "_y1", "_z1"];
private _boxH = (_z1 - _z0) max 0.5;
//lift lower raycast plane slightly above contact base so supporting floor/deck does not false-positive
private _zRayLow = _z0 + ((_boxH * 0.14) min 0.35);

//visual wireframe corners (full bounding box)
private _v000 = _ghost modelToWorldWorld [_x0, _y0, _z0];
private _v100 = _ghost modelToWorldWorld [_x1, _y0, _z0];
private _v110 = _ghost modelToWorldWorld [_x1, _y1, _z0];
private _v010 = _ghost modelToWorldWorld [_x0, _y1, _z0];
private _v001 = _ghost modelToWorldWorld [_x0, _y0, _z1];
private _v101 = _ghost modelToWorldWorld [_x1, _y0, _z1];
private _v111 = _ghost modelToWorldWorld [_x1, _y1, _z1];
private _v011 = _ghost modelToWorldWorld [_x0, _y1, _z1];

//multi-layer clipping check 1: bounding box 3D raycast mesh
if (_isValid) then
{
	private _r000 = _ghost modelToWorldWorld [_x0, _y0, _zRayLow];
	private _r100 = _ghost modelToWorldWorld [_x1, _y0, _zRayLow];
	private _r110 = _ghost modelToWorldWorld [_x1, _y1, _zRayLow];
	private _r010 = _ghost modelToWorldWorld [_x0, _y1, _zRayLow];

	private _midX = (_x0 + _x1) * 0.5;
	private _midY = (_y0 + _y1) * 0.5;
	private _midZ = (_zRayLow + _z1) * 0.5;
	private _mFront = _ghost modelToWorldWorld [_midX, _y1, _midZ];
	private _mBack = _ghost modelToWorldWorld [_midX, _y0, _midZ];
	private _mLeft = _ghost modelToWorldWorld [_x0, _midY, _midZ];
	private _mRight = _ghost modelToWorldWorld [_x1, _midY, _midZ];

	private _raySegments = [
		[_r000, _r100], [_r100, _r110], [_r110, _r010], [_r010, _r000],
		[_v001, _v101], [_v101, _v111], [_v111, _v011], [_v011, _v001],
		[_r000, _v001], [_r100, _v101], [_r110, _v111], [_r010, _v011],
		[_r000, _v111], [_r100, _v011],
		[_mFront, _mBack], [_mLeft, _mRight]
	];

	{
		_x params ["_pA", "_pB"];
		private _hits = lineIntersectsSurfaces [_pA, _pB, _ghost, objNull, true, 1, "GEOM", "FIRE"];
		if (_hits isNotEqualTo []) exitWith
		{
			_isValid = false;
			_blockReason = "Clipping with terrain or nearby object";
		};
	} forEach _raySegments;
};

//multi-layer clipping check 2: terrain penetration across footprint corners and midpoints
if (_isValid and (not _placingOnWater) and (not _onElevatedSurface)) then
{
	private _midX = (_x0 + _x1) * 0.5;
	private _midY = (_y0 + _y1) * 0.5;
	private _footPoints = [
		_v000, _v100, _v110, _v010,
		_ghost modelToWorldWorld [_midX, _y0, _z0],
		_ghost modelToWorldWorld [_midX, _y1, _z0],
		_ghost modelToWorldWorld [_x0, _midY, _z0],
		_ghost modelToWorldWorld [_x1, _midY, _z0]
	];
	{
		private _ptTerrainZ = getTerrainHeightASL [_x select 0, _x select 1];
		if (_ptTerrainZ > ((_x select 2) + 0.35)) exitWith
		{
			_isValid = false;
			_blockReason = "Clipping into uneven terrain";
		};
	} forEach _footPoints;
};

//multi-layer clipping check 3: living units and nearby vehicles enclosed inside bounding box
if (_isValid) then
{
	private _nearby = (nearestObjects [ASLToAGL _placePosASL, ["CAManBase", "LandVehicle", "Air", "Ship"], _bRadius + 1.5]) - [_ghost];
	{
		if (isNull _x) then {continue;};
		private _objLocal = _ghost worldToModelVisual (ASLToAGL (getPosASL _x));
		_objLocal params ["_ox", "_oy", "_oz"];
		if (
			(_ox >= (_x0 - 0.5)) and {_ox <= (_x1 + 0.5)} and
			{_oy >= (_y0 - 0.5)} and {_oy <= (_y1 + 0.5)} and
			{_oz >= (_z0 - 0.3)} and {_oz <= (_z1 + 0.5)}
		) exitWith
		{
			_isValid = false;
			_blockReason = "Blocked by a unit or vehicle inside placement area";
		};
	} forEach _nearby;
};

_state set ["isValid", _isValid];
_state set ["blockReason", _blockReason];

//update semi-transparent ghost tint and neutral material only when validity state changes
private _tintState = 0;
if (_isValid) then {_tintState = 1;};
if (_tintState isNotEqualTo (_state get "lastTintState")) then
{
	_state set ["lastTintState", _tintState];
	private _tintTex = "#(argb,8,8,3)color(0.9,0,0,0.5,ca)";
	if (_isValid) then
	{
		_tintTex = "#(argb,8,8,3)color(0,0.9,0,0.5,ca)";
	};
	private _texCount = (_state get "texCount") max (count (getObjectTextures _ghost));
	_state set ["texCount", _texCount];
	for [{ private _i = 0 }, { _i < _texCount }, { _i = _i + 1 }] do
	{
		_ghost setObjectTexture [_i, _tintTex];
		_ghost setObjectMaterial [_i, "a3\data_f\default.rvmat"];
	};
};

//render 3D bounding box wireframe in green (valid) or red (blocked)
private _wireColor = if (_isValid) then {[0.15, 1, 0.25, 0.9]} else {[1, 0.15, 0.15, 0.9]};
private _w000 = ASLToAGL _v000;
private _w100 = ASLToAGL _v100;
private _w110 = ASLToAGL _v110;
private _w010 = ASLToAGL _v010;
private _w001 = ASLToAGL _v001;
private _w101 = ASLToAGL _v101;
private _w111 = ASLToAGL _v111;
private _w011 = ASLToAGL _v011;

drawLine3D [_w000, _w100, _wireColor];
drawLine3D [_w100, _w110, _wireColor];
drawLine3D [_w110, _w010, _wireColor];
drawLine3D [_w010, _w000, _wireColor];

drawLine3D [_w001, _w101, _wireColor];
drawLine3D [_w101, _w111, _wireColor];
drawLine3D [_w111, _w011, _wireColor];
drawLine3D [_w011, _w001, _wireColor];

drawLine3D [_w000, _w001, _wireColor];
drawLine3D [_w100, _w101, _wireColor];
drawLine3D [_w110, _w111, _wireColor];
drawLine3D [_w010, _w011, _wireColor];

//update bottom HUD status bar
private _hudDisplay = uiNamespace getVariable ["macp_garagePlacementHUD", displayNull];
if (not (isNull _hudDisplay)) then
{
	private _statusCtrl = _hudDisplay displayCtrl 6301;
	private _safeDisplayName = (((_state get "displayName") regexReplace ["&/g", "&amp;"]) regexReplace ["</g", "&lt;"]) regexReplace [">/g", "&gt;"];
	private _statusLine = format ["<t color='#FF5555'>BLOCKED: %1</t>", _blockReason];
	if (_isValid) then
	{
		_statusLine = "<t color='#66EE66'>VALID PLACEMENT - Left Click to Spawn</t>";
	};
	private _hudMarkup = format [
		"<t align='center' size='1.0' color='#FFFFFF'>Placing: %1</t><br/><t align='center' size='0.95'>%2</t><br/><t align='center' size='0.82' color='#CCCCCC'>Scroll / Q-E: Rotate  |  Alt+Scroll / R-F: Distance  |  Shift: Fine  |  Right-Click / Esc: Cancel</t>",
		_safeDisplayName,
		_statusLine
	];
	_statusCtrl ctrlSetStructuredText parseText _hudMarkup;
};
