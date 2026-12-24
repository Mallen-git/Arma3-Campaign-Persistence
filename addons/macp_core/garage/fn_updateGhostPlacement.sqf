/*
	Author: Mallen

	Description:
		Per-frame Draw3D update for ghost vehicle positioning, surface/water snapping, anti-clipping validation, and wireframe rendering

	Parameter(s):
		0: BOOLEAN - (Optional, default false) Force immediate full transform and collision validation (used on confirm click)

	Returns:
		None

	Examples:
		[] call macp_core_fnc_updateGhostPlacement;
*/
params [["_forceValidate", false, [false]]];

if (isNil "macp_garagePlacementState") exitWith {};

private _state = macp_garagePlacementState;
private _ghost = _state getOrDefault ["ghost", objNull];
if (isNull _ghost) exitWith
{
	[false, ""] call macp_core_fnc_endGhostPlacement;
};

private _garageType = _state get "garageType";
private _isAdminMode = _state get "isAdminMode";

//auto-cancel if player is incapacitated, dead, in a vehicle, or opens Zeus
if (
	(not (alive player)) or
	(not (isNull objectParent player)) or
	(player getVariable ["ACE_isUnconscious", false]) or
	(not (isNull (findDisplay 312))) or
	(visibleMap)
) exitWith
{
	[false, "Vehicle placement cancelled."] call macp_core_fnc_endGhostPlacement;
};

private _now = diag_tickTime;

//throttle garage area check to 4 Hz (always checked immediately on confirm click)
private _areaCancelled = false;
if ((not _isAdminMode) and (_forceValidate or (_now >= (_state getOrDefault ["nextAreaCheck", 0])))) then
{
	_state set ["nextAreaCheck", _now + 0.25];
	if (not ([_garageType, player] call macp_core_fnc_isInGarageArea)) then
	{
		_areaCancelled = true;
	};
};
if (_areaCancelled) exitWith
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

_bMin params ["_x0", "_y0", "_z0"];
_bMax params ["_x1", "_y1", "_z1"];
private _boxH = (_z1 - _z0) max 0.5;

//project placement anchor along horizontal camera look direction
private _camStart = AGLToASL (positionCameraToWorld [0, 0, 0]);
private _camAhead = AGLToASL (positionCameraToWorld [0, 0, 1]);
private _lookVec = _camAhead vectorDiff _camStart;
private _playerASL = getPosASL player;
private _playerZ = _playerASL select 2;

//check whether camera, player position, distance, or yaw changed since last transform update
private _transformChanged = _forceValidate;
if (not _transformChanged) then
{
	private _lastInput = _state getOrDefault ["lastInput", []];
	if (_lastInput isEqualTo []) then
	{
		_transformChanged = true;
	} else {
		_lastInput params ["_lPlayerASL", "_lCamStart", "_lLookVec", "_lDist", "_lYaw"];
		if (
			((_playerASL distanceSqr _lPlayerASL) > 0.0004) or
			{(_camStart distanceSqr _lCamStart) > 0.0004} or
			{(_lookVec distanceSqr _lLookVec) > 0.00001} or
			{(abs (_distance - _lDist)) > 0.001} or
			{(abs (_yaw - _lYaw)) > 0.05}
		) then
		{
			_transformChanged = true;
		};
	};
	private _popUp = _state getOrDefault ["popUpDisplay", displayNull];
	if (_popUp isNotEqualTo displayNull) then
	{
		_transformChanged = false;
	};
};

//cache support filter closure once per placement session
private _isValidSupportObj = _state getOrDefault ["supportFilter", {}];
if (_isValidSupportObj isEqualTo {}) then
{
	_isValidSupportObj = {
		params ["_obj"];
		if (isNull _obj) exitWith {true;};
		if (
			(_obj isKindOf "CAManBase") or
			{_obj isKindOf "LandVehicle"} or
			{_obj isKindOf "Air"} or
			{_obj isKindOf "Ship"} or
			{_obj isKindOf "ReammoBox"} or
			{_obj isKindOf "ThingX"} or
			{_obj isKindOf "Wreck"} or
			{_obj isKindOf "Wall_F"} or
			{_obj isKindOf "BagFence_base_F"} or
			{_obj isKindOf "HBarrier_base_F"}
		) exitWith {false;};
		true;
	};
	_state set ["supportFilter", _isValidSupportObj];
};

private _anchorX = 0;
private _anchorY = 0;
private _surfZ = 0;
private _onElevatedSurface = false;
private _placingOnWater = false;
private _placePosASL = [0, 0, 0];
private _placePosWorld = [0, 0, 0];
private _baseValid = true;
private _baseBlockReason = "";
private _vCorners = [];
private _wCorners = [];

if (_transformChanged) then
{
	_state set ["lastInput", [_playerASL, _camStart, _lookVec, _distance, _yaw]];

	private _horizVec = [_lookVec select 0, _lookVec select 1, 0];
	private _horizMag = vectorMagnitude _horizVec;
	if (_horizMag < 0.001) then
	{
		_horizVec = [sin (getDir player), cos (getDir player), 0];
	} else {
		_horizVec = _horizVec vectorMultiply (1 / _horizMag);
	};

	_anchorX = (_playerASL select 0) + ((_horizVec select 0) * _distance);
	_anchorY = (_playerASL select 1) + ((_horizVec select 1) * _distance);
	private _terrainZ = getTerrainHeightASL [_anchorX, _anchorY];
	private _isOverWater = surfaceIsWater [_anchorX, _anchorY];

	//compute exact camera aim ray height at [_anchorX, _anchorY] (accounts for 3rd-person camera offset)
	private _rayTopZ = (_playerZ + 6) max (_terrainZ + 6);
	private _rayBotZ = (_playerZ - 25) min (_terrainZ - 2);
	private _camToAnchorHoriz = (((_anchorX - (_camStart select 0)) * (_horizVec select 0)) + ((_anchorY - (_camStart select 1)) * (_horizVec select 1))) max 0;
	private _aimZ = _playerZ;
	if (_horizMag >= 0.05) then
	{
		_aimZ = (_camStart select 2) + (((_lookVec select 2) / _horizMag) * _camToAnchorHoriz);
	};
	_aimZ = (_aimZ max _rayBotZ) min _rayTopZ;

	//raycast downward through all surfaces (returnUnique = false so both roof and floor of the same building are returned)
	private _surfHits = lineIntersectsSurfaces [
		[_anchorX, _anchorY, _rayTopZ],
		[_anchorX, _anchorY, _rayBotZ],
		_ghost,
		player,
		true,
		12,
		"GEOM",
		"FIRE",
		false
	];

	private _validHits = _surfHits select {
		_x params ["_hPos", "_hNorm", "_hObj", ["_hParent", objNull]];
		((_hNorm select 2) > 0.1) and {(isNull _hObj) or {[_hObj] call _isValidSupportObj}} and {(isNull _hParent) or {[_hParent] call _isValidSupportObj}}
	};

	_surfZ = _terrainZ;
	private _surfNormal = surfaceNormal [_anchorX, _anchorY];
	_onElevatedSurface = false;

	if (_validHits isNotEqualTo []) then
	{
		//stage 1: prune surfaces buried directly beneath another valid floor/pad/slab (e.g. terrain under a hangar floor)
		private _pool = _validHits;
		if ((count _validHits) > 1) then
		{
			_pool = _validHits select {
				private _candZ = (_x select 0) select 2;
				(_validHits findIf {
					private _otherZ = (_x select 0) select 2;
					(_otherZ > (_candZ + 0.01)) and {_otherZ < (_candZ + 1.2)}
				}) isEqualTo -1
			};
			if (_pool isEqualTo []) then {_pool = _validHits;};
		};

		//stage 2: when multiple floors exist (roof + floor, carrier decks), keep ones with structural LOS from camera
		if ((count _pool) > 1) then
		{
			private _losLift = ((_boxH * 0.5) max 0.8) min 1.5;
			private _losCandidates = _pool select {
				private _candZ = (_x select 0) select 2;
				private _losHits = lineIntersectsSurfaces [
					_camStart,
					[_anchorX, _anchorY, _candZ + _losLift],
					_ghost,
					player,
					true,
					4,
					"GEOM",
					"FIRE"
				];
				(_losHits findIf {
					private _lObj = _x select 2;
					private _lPar = _x param [3, objNull];
					((isNull _lObj) or {[_lObj] call _isValidSupportObj}) and {(isNull _lPar) or {[_lPar] call _isValidSupportObj}}
				}) isEqualTo -1
			};
			if (_losCandidates isNotEqualTo []) then
			{
				_pool = _losCandidates;
			};
		};

		//stage 3: if multiple visible levels remain, prefer placeable slopes (stops pitched roofs / curved tent walls beating flat floors)
		if ((count _pool) > 1) then
		{
			private _flatPool = _pool select { ((_x select 1) select 2) >= 0.906 };
			if (_flatPool isNotEqualTo []) then
			{
				_pool = _flatPool;
			};
		};

		//stage 4: _pool is sorted top-to-bottom; pick highest level at/below aim height, or lowest level if all are above
		private _aimHitIdx = _pool findIf { ((_x select 0) select 2) <= (_aimZ + 0.35) };
		private _chosenHit = if (_aimHitIdx isNotEqualTo -1) then { _pool select _aimHitIdx } else { _pool select -1 };

		_chosenHit params ["_hitPos", "_hitNormal", "_hitObj"];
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

	//determine final surface height, normal, and base validity
	private _finalZ = _surfZ + 0.05;
	private _finalNormal = _surfNormal;
	_placingOnWater = false;

	if (_isShip) then
	{
		_finalZ = 0;
		_finalNormal = [0, 0, 1];
		_placingOnWater = true;
		if ((not _isOverWater) or (_terrainZ > -0.5)) then
		{
			_baseValid = false;
			_baseBlockReason = "Ships and boats must be placed on water";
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
				_baseValid = false;
				_baseBlockReason = "Cannot place this vehicle in water";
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

	private _vertOffset = _state get "vertOffset";
	_finalZ = _finalZ + _vertOffset;

	_placePosASL = [_anchorX, _anchorY, _finalZ];
	_ghost setPosWorld _placePosASL;
	_ghost setVectorDirAndUp [_alignedDir, _finalNormal];

	_placePosWorld = getPosWorld _ghost;

	//slope check for non-water placement (max ~25 degrees)
	if (_baseValid and (not _placingOnWater) and ((_finalNormal select 2) < 0.906)) then
	{
		_baseValid = false;
		_baseBlockReason = "Surface slope is too steep";
	};

	//compute bounding box corners once per transform update (ASL for raycasts, AGL for wireframe & Check 3)
	private _v000 = _ghost modelToWorldWorld [_x0, _y0, _z0];
	private _v100 = _ghost modelToWorldWorld [_x1, _y0, _z0];
	private _v110 = _ghost modelToWorldWorld [_x1, _y1, _z0];
	private _v010 = _ghost modelToWorldWorld [_x0, _y1, _z0];
	private _v001 = _ghost modelToWorldWorld [_x0, _y0, _z1];
	private _v101 = _ghost modelToWorldWorld [_x1, _y0, _z1];
	private _v111 = _ghost modelToWorldWorld [_x1, _y1, _z1];
	private _v011 = _ghost modelToWorldWorld [_x0, _y1, _z1];

	_vCorners = [_v000, _v100, _v110, _v010, _v001, _v101, _v111, _v011];
	_wCorners = [
		ASLToAGL _v000, ASLToAGL _v100, ASLToAGL _v110, ASLToAGL _v010,
		ASLToAGL _v001, ASLToAGL _v101, ASLToAGL _v111, ASLToAGL _v011
	];

	_state set ["placePosWorld", _placePosWorld];
	_state set ["placeVectorDir", _alignedDir];
	_state set ["placeVectorUp", _finalNormal];
	_state set ["placePosASL", _placePosASL];
	_state set ["anchorXY", [_anchorX, _anchorY]];
	_state set ["surfZ", _surfZ];
	_state set ["onElevatedSurface", _onElevatedSurface];
	_state set ["placingOnWater", _placingOnWater];
	_state set ["baseValid", _baseValid];
	_state set ["baseBlockReason", _baseBlockReason];
	_state set ["vCorners", _vCorners];
	_state set ["wCorners", _wCorners];
} else {
	(_state get "anchorXY") params ["_ax", "_ay"];
	_anchorX = _ax;
	_anchorY = _ay;
	_surfZ = _state get "surfZ";
	_onElevatedSurface = _state get "onElevatedSurface";
	_placingOnWater = _state get "placingOnWater";
	_placePosASL = _state get "placePosASL";
	_placePosWorld = _state get "placePosWorld";
	_baseValid = _state get "baseValid";
	_baseBlockReason = _state get "baseBlockReason";
	_vCorners = _state get "vCorners";
	_wCorners = _state get "wCorners";
};

_vCorners params ["_v000", "_v100", "_v110", "_v010", "_v001", "_v101", "_v111", "_v011"];
_wCorners params ["_w000", "_w100", "_w110", "_w010", "_w001", "_w101", "_w111", "_w011"];

//throttle heavy collision checks (~15 Hz moving, ~8 Hz stationary; always immediate on confirm or base-validity recovery)
private _prevBaseValid = _state getOrDefault ["lastBaseValid", false];
_state set ["lastBaseValid", _baseValid];

private _nextValidateTime = _state getOrDefault ["nextValidateTime", 0];
private _runValidation = _forceValidate or {_now >= _nextValidateTime} or {_baseValid and (not _prevBaseValid)};

private _isValid = _baseValid;
private _blockReason = _baseBlockReason;

if (_baseValid and (not _runValidation)) then
{
	_isValid = _state get "isValid";
	_blockReason = _state get "blockReason";
};

if (_baseValid and _runValidation) then
{
	_state set ["nextValidateTime", _now + (if (_transformChanged) then {0.065} else {0.12})];

	//lift lower raycast plane slightly above contact base so supporting floor/deck does not false-positive
	private _zRayLow = (_z0 + ((_boxH * 0.14) min 0.35)) min _z1;

	//overhead clearance check for water placements (cast downward to catch single-sided piers/bridges/carrier decks)
	if (_isValid and _placingOnWater) then
	{
		private _overheadZ = (_playerZ + 1.5) max ((_v001 select 2) + 1.0);
		private _waterCheckCols = [
			[_anchorX, _anchorY],
			[_v001 select 0, _v001 select 1],
			[_v101 select 0, _v101 select 1],
			[_v111 select 0, _v111 select 1],
			[_v011 select 0, _v011 select 1]
		];
		{
			_x params ["_wx", "_wy"];
			private _overheadHits = lineIntersectsSurfaces [
				[_wx, _wy, _overheadZ],
				[_wx, _wy, 0.05],
				_ghost,
				player,
				true,
				1,
				"GEOM",
				"FIRE"
			];
			if (_overheadHits isNotEqualTo []) exitWith
			{
				_isValid = false;
				_blockReason = "Blocked by overhead pier, bridge, or deck";
			};
		} forEach _waterCheckCols;
	};

	//multi-layer clipping check 1: bounding box 3D raycast mesh (interior cross/diagonal rays first for faster early-exit)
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
			[_r000, _r110], [_r100, _r010],
			[_mFront, _mBack], [_mLeft, _mRight],
			[_r000, _v111], [_r100, _v011],
			[_r000, _r100], [_r100, _r110], [_r110, _r010], [_r010, _r000],
			[_v001, _v101], [_v101, _v111], [_v111, _v011], [_v011, _v001],
			[_r000, _v001], [_r100, _v101], [_r110, _v111], [_r010, _v011]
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

	//multi-layer clipping check 2: terrain penetration (ground) or footprint support (elevated decks/pads/floors)
	if (_isValid and (not _placingOnWater)) then
	{
		private _midX = (_x0 + _x1) * 0.5;
		private _midY = (_y0 + _y1) * 0.5;

		if (not _onElevatedSurface) then
		{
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
		} else {
			//inset footprint so aircraft rotors/wings can overhang pads while wheels/skids must remain supported
			private _inset = if (_ghost isKindOf "Air") then {0.35} else {0.65};
			private _sx0 = _midX + ((_x0 - _midX) * _inset);
			private _sx1 = _midX + ((_x1 - _midX) * _inset);
			private _sy0 = _midY + ((_y0 - _midY) * _inset);
			private _sy1 = _midY + ((_y1 - _midY) * _inset);

			private _centerBottomZ = (_ghost modelToWorldWorld [_midX, _midY, _z0]) select 2;
			private _bottomOffset = _surfZ - _centerBottomZ;

			private _supportPts = [
				_ghost modelToWorldWorld [_sx0, _sy0, _z0],
				_ghost modelToWorldWorld [_sx1, _sy0, _z0],
				_ghost modelToWorldWorld [_sx1, _sy1, _z0],
				_ghost modelToWorldWorld [_sx0, _sy1, _z0]
			];
			{
				_x params ["_px", "_py", "_pz"];
				private _expectedZ = _pz + _bottomOffset;
				private _ptHits = lineIntersectsSurfaces [
					[_px, _py, _expectedZ + 0.6],
					[_px, _py, _expectedZ - 0.75],
					_ghost,
					player,
					true,
					6,
					"GEOM",
					"FIRE",
					false
				];
				private _hasSupport = (_ptHits findIf {
					_x params ["_hPos", "_hNorm", "_hObj", ["_hParent", objNull]];
					((_hNorm select 2) > 0.1) and
					{((_hPos select 2) <= (_expectedZ + 0.35))} and
					{(isNull _hObj) or {[_hObj] call _isValidSupportObj}} and
					{(isNull _hParent) or {[_hParent] call _isValidSupportObj}}
				}) isNotEqualTo -1;
				if (not _hasSupport) exitWith
				{
					_isValid = false;
					_blockReason = "Surface does not support full vehicle footprint";
				};
			} forEach _supportPts;
		};
	};

	//multi-layer clipping check 3: living units and nearby vehicles overlapping bounding box (nearEntities skips terrain/building scan & sorting)
	if (_isValid) then
	{
		private _nearby = ((ASLToAGL _placePosASL) nearEntities [["CAManBase", "LandVehicle", "Air", "Ship"], (_bRadius + 25) max 30]) - [_ghost];
		if (_nearby isNotEqualTo []) then
		{
			private _ghostTestPts = [
				ASLToAGL _placePosWorld,
				_w000, _w100, _w110, _w010,
				_w001, _w101, _w111, _w011
			];
			{
				if (isNull _x) then {continue;};
				private _other = _x;
				(boundingBoxReal [_other, "Geometry"]) params ["_obMin", "_obMax", "_obRadius"];
				private _otherWorldPos = getPosWorld _other;
				if ((_placePosWorld distance _otherWorldPos) > (_bRadius + _obRadius + 1.0)) then {continue;};

				private _objLocal = _ghost worldToModel (ASLToAGL _otherWorldPos);
				_objLocal params ["_ox", "_oy", "_oz"];
				private _overlaps = (
					(_ox >= (_x0 - 0.4)) and {_ox <= (_x1 + 0.4)} and
					{_oy >= (_y0 - 0.4)} and {_oy <= (_y1 + 0.4)} and
					{_oz >= (_z0 - 0.3)} and {_oz <= (_z1 + 0.4)}
				);

				if (not _overlaps) then
				{
					_obMin params ["_ox0", "_oy0", "_oz0"];
					_obMax params ["_ox1", "_oy1", "_oz1"];
					{
						(_other worldToModel _x) params ["_gx", "_gy", "_gz"];
						if (
							(_gx >= (_ox0 - 0.25)) and {_gx <= (_ox1 + 0.25)} and
							{_gy >= (_oy0 - 0.25)} and {_gy <= (_oy1 + 0.25)} and
							{_gz >= (_oz0 - 0.25)} and {_gz <= (_oz1 + 0.25)}
						) exitWith
						{
							_overlaps = true;
						};
					} forEach _ghostTestPts;
				};

				if (_overlaps) exitWith
				{
					_isValid = false;
					_blockReason = "Blocked by a unit or vehicle inside placement area";
				};
			} forEach _nearby;
		};
	};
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
if (not _forceValidate) then
{
	private _wireColor = if (_isValid) then {[0.15, 1, 0.25, 0.9]} else {[1, 0.15, 0.15, 0.9]};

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
};

//update bottom HUD status bar only when validity or block reason changes
private _hudDisplay = uiNamespace getVariable ["macp_garagePlacementHUD", displayNull];
if (not (isNull _hudDisplay)) then
{
	private _hudKey = [_isValid, _blockReason];
	if (_hudKey isNotEqualTo (_state getOrDefault ["lastHudKey", []])) then
	{
		_state set ["lastHudKey", _hudKey];
		private _statusCtrl = _hudDisplay displayCtrl 6301;
		private _safeDisplayName = _state getOrDefault ["safeDisplayName", ""];
		if (_safeDisplayName isEqualTo "") then
		{
			_safeDisplayName = (((_state get "displayName") regexReplace ["&/g", "&amp;"]) regexReplace ["</g", "&lt;"]) regexReplace [">/g", "&gt;"];
			_state set ["safeDisplayName", _safeDisplayName];
		};
		private _statusLine = format ["<t color='#FF5555'>BLOCKED: %1</t>", _blockReason];
		if (_isValid) then
		{
			_statusLine = "<t color='#66EE66'>VALID PLACEMENT - Left Click to Spawn</t>";
		};
		private _hudMarkup = format [
			"<t align='center' size='1.0' color='#FFFFFF'>Placing: %1</t><br/><t align='center' size='0.95'>%2</t><br/><t align='center' size='0.82' color='#CCCCCC'>Scroll / Q-E: Rotate  |  Ctrl+Scroll / R-F: Distance  |  Shift: Fine  |  Right-Click / Esc: Cancel  |  Ctrl+Shift+Alt+Left-Click: Force Place</t>",
			_safeDisplayName,
			_statusLine
		];
		_statusCtrl ctrlSetStructuredText parseText _hudMarkup;
	};
};
