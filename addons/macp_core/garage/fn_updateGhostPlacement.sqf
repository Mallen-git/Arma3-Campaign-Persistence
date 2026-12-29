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
private _forceValidate = if (_this isEqualType false) then {_this} else {_this param [0, false, [false]]};

if (isNil "macp_garagePlacementState") exitWith {};

private _state = macp_garagePlacementState;
private _ghost = _state get "ghost";
if (isNull _ghost) exitWith
{
	[false, ""] call macp_core_fnc_endGhostPlacement;
};

private _player = player;

//auto-cancel if player is incapacitated, dead, in a vehicle, opens Zeus, or opens map
if (
	(visibleMap) or
	{not (alive _player)} or
	{not (isNull objectParent _player)} or
	{(_player getVariable "ACE_isUnconscious") isEqualTo true} or
	{not (isNull (findDisplay 312))}
) exitWith
{
	[false, "Vehicle placement cancelled."] call macp_core_fnc_endGhostPlacement;
};

private _now = diag_tickTime;
private _playerASL = getPosASL _player;

//throttle garage area check (4 Hz while moving, 1 Hz while stationary; immediate on confirm click)
private _areaCancelled = false;
if (not (_state get "isAdminMode")) then
{
	private _areaElapsed = _now - (_state get "lastAreaTime");
	if (
		_forceValidate or
		{_areaElapsed >= 1.0} or
		{(_areaElapsed >= 0.25) and {(_playerASL distanceSqr (_state get "lastAreaPos")) > 0.01}}
	) then
	{
		_state set ["lastAreaTime", _now];
		_state set ["lastAreaPos", _playerASL];
		if (not ([_state get "garageType", _player] call macp_core_fnc_isInGarageArea)) then
		{
			_areaCancelled = true;
		};
	};
};
if (_areaCancelled) exitWith
{
	[false, "Placement cancelled: you left the garage area."] call macp_core_fnc_endGhostPlacement;
};

private _distance = _state get "distance";
private _yaw = _state get "yaw";
private _popUpOpen = not (isNull (_state get "popUpDisplay"));

private _playerZ = _playerASL # 2;
private _lookVec = [0, 1, 0];
private _camStart = [];
private _hx = 0;
private _hy = 0;
private _horizMag = 0;
private _haveHoriz = false;

//distinguish position/camera changes (need surface raycast) from yaw-only rotation (skip surface raycast)
private _posInputChanged = _forceValidate;
private _yawChanged = false;

if ((not _posInputChanged) and {not _popUpOpen}) then
{
	if (not (_state get "hasTransform")) then
	{
		_posInputChanged = true;
	} else {
		_lookVec = getCameraViewDirection _player;
		if (
			((_playerASL distanceSqr (_state get "lastPlayerASL")) > 0.0004) or
			{(abs (_distance - (_state get "lastDist"))) > 0.001}
		) then
		{
			_posInputChanged = true;
		} else {
			if (_state get "hasMultiFloor") then
			{
				_camStart = AGLToASL (positionCameraToWorld [0, 0, 0]);
				if (
					((_camStart distanceSqr (_state get "lastCamStart")) > 0.0004) or
					{(_lookVec distanceSqr (_state get "lastLookVec")) > 0.00001}
				) then
				{
					_posInputChanged = true;
				};
			} else {
				//single-surface placement: fast 3D skip when steady, then ignore pitch-only look changes
				if ((_lookVec distanceSqr (_state get "lastLookVec")) > 0.00001) then
				{
					private _lx = _lookVec # 0;
					private _ly = _lookVec # 1;
					private _horizMagSqr = (_lx * _lx) + (_ly * _ly);
					if (_horizMagSqr < 0.000001) then
					{
						private _pDir = getDir _player;
						_hx = sin _pDir;
						_hy = cos _pDir;
					} else {
						_horizMag = sqrt _horizMagSqr;
						private _invMag = 1 / _horizMag;
						_hx = _lx * _invMag;
						_hy = _ly * _invMag;
					};
					_haveHoriz = true;

					private _dhx = _hx - (_state get "lastHx");
					private _dhy = _hy - (_state get "lastHy");
					if (((_dhx * _dhx) + (_dhy * _dhy)) > 0.00001) then
					{
						_posInputChanged = true;
					} else {
						_state set ["lastLookVec", _lookVec];
					};
				};
			};

			if ((not _posInputChanged) and {(abs (_yaw - (_state get "lastYaw"))) > 0.05}) then
			{
				_yawChanged = true;
			};
		};
	};
};

private _transformChanged = _posInputChanged or _yawChanged;
private _anchorX = 0;
private _anchorY = 0;
private _surfZ = 0;
private _onElevatedSurface = false;
private _placingOnWater = false;
private _finalNormal = [0, 0, 1];
private _placePosASL = [0, 0, 0];
private _placePosWorld = [0, 0, 0];
private _baseValid = true;
private _baseBlockReason = "";

if (_transformChanged) then
{
	_state set ["lastYaw", _yaw];

	if (_posInputChanged) then
	{
		if (not _haveHoriz) then
		{
			if (_forceValidate or {not (_state get "hasTransform")}) then
			{
				_lookVec = getCameraViewDirection _player;
			};
			private _lx = _lookVec # 0;
			private _ly = _lookVec # 1;
			private _horizMagSqr = (_lx * _lx) + (_ly * _ly);
			if (_horizMagSqr < 0.000001) then
			{
				private _pDir = getDir _player;
				_hx = sin _pDir;
				_hy = cos _pDir;
			} else {
				_horizMag = sqrt _horizMagSqr;
				private _invMag = 1 / _horizMag;
				_hx = _lx * _invMag;
				_hy = _ly * _invMag;
			};
		};

		_anchorX = (_playerASL # 0) + (_hx * _distance);
		_anchorY = (_playerASL # 1) + (_hy * _distance);
		private _anchorXY = [_anchorX, _anchorY];
		private _terrainZ = getTerrainHeightASL _anchorXY;
		private _isOverWater = surfaceIsWater _anchorXY;

		//update spatially cached world obstacle broadphase before surface snapping so vegetation/prop metadata is ready
		[_state, _anchorX, _anchorY, _playerZ max _terrainZ, _now, _forceValidate] call (_state get "refreshStaticCacheFn");

		private _finalZ = 0;
		private _hasMultiFloor = false;

		if (_state get "isShip") then
		{
			//ships always snap to sea level; skip downward surface raycasting and normal queries entirely
			_surfZ = 0;
			_finalZ = 0;
			_finalNormal = [0, 0, 1];
			_onElevatedSurface = false;
			_placingOnWater = true;
			if ((not _isOverWater) or {_terrainZ > -0.5}) then
			{
				_baseValid = false;
				_baseBlockReason = "Ships and boats must be placed on water";
			};
		} else {
			private _supportFilter = _state get "supportFilter";
			private _supportCache = _state get "supportCache";
			private _modelMetaFn = _state get "modelMetaFn";
			private _modelMetaCache = _state get "modelMetaCache";
			private _isValidSupportObjFn = _state get "isValidSupportObjFn";

			//tight downward ray bounds: never probe deeper than terrain or submerged cutoff
			private _rayTopZ = (_playerZ + 6) max (_terrainZ + 6);
			private _rayBotZ = (_terrainZ - 0.5) max -1.0;

			//raycast downward through all surfaces (returnUnique = false so both roof and floor of the same building are returned)
			private _surfHits = lineIntersectsSurfaces [
				[_anchorX, _anchorY, _rayTopZ],
				[_anchorX, _anchorY, _rayBotZ],
				_ghost,
				_player,
				true,
				12,
				"GEOM",
				"FIRE",
				false
			];

			private _validHits = [];
			{
				if (((_x # 1) # 2) > 0.1) then
				{
					private _hObj = _x # 2;
					if ([_hObj, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn) then
					{
						private _hPar = _x # 3;
						if ((isNull _hPar) or {_hPar isEqualTo _hObj} or {[_hPar, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn}) then
						{
							_validHits pushBack _x;
						};
					};
				};
			} forEach _surfHits;

			_surfZ = _terrainZ;
			private _surfNormal = [0, 0, 1];
			_onElevatedSurface = false;

			private _validCount = count _validHits;
			if (_validCount > 0) then
			{
				private _chosenHit = _validHits # 0;

				if (_validCount > 1) then
				{
					//stage 1 (O(N)): prune surfaces buried directly beneath another valid floor/pad/slab
					private _pool = [];
					private _k = -1;
					{
						private _candZ = (_x # 0) # 2;
						private _cutLo = _candZ + 0.01;
						while {((_k + 1) < _forEachIndex) and {(((_validHits # (_k + 1)) # 0) # 2) > _cutLo}} do
						{
							_k = _k + 1;
						};
						if ((_k < 0) or {(((_validHits # _k) # 0) # 2) >= (_candZ + 1.2)}) then
						{
							_pool pushBack _x;
						};
					} forEach _validHits;
					if (_pool isEqualTo []) then {_pool = _validHits;};

					if ((count _pool) isEqualTo 1) then
					{
						_chosenHit = _pool # 0;
					} else {
						_hasMultiFloor = true;

						//lazily compute camera origin and exact aim ray height only when multiple floors exist
						if (_camStart isEqualTo []) then
						{
							_camStart = AGLToASL (positionCameraToWorld [0, 0, 0]);
						};
						private _camToAnchorHoriz = (((_anchorX - (_camStart # 0)) * _hx) + ((_anchorY - (_camStart # 1)) * _hy)) max 0;
						private _aimZ = _playerZ;
						if (_horizMag >= 0.05) then
						{
							_aimZ = (_camStart # 2) + (((_lookVec # 2) / _horizMag) * _camToAnchorHoriz);
						};
						_aimZ = (_aimZ max _rayBotZ) min _rayTopZ;

						//stage 2+3+4 fused with priority short-circuiting:
						//partition top-to-bottom _pool by slope (>= 0.906 flat vs sloped) and aim height, then test LOS in exact winning order
						private _aimCut = _aimZ + 0.35;
						private _flatLe = [];
						private _flatGt = [];
						private _slopeLe = [];
						private _slopeGt = [];
						{
							if (((_x # 1) # 2) >= 0.906) then
							{
								if (((_x # 0) # 2) <= _aimCut) then {_flatLe pushBack _x;} else {_flatGt pushBack _x;};
							} else {
								if (((_x # 0) # 2) <= _aimCut) then {_slopeLe pushBack _x;} else {_slopeGt pushBack _x;};
							};
						} forEach _pool;
						reverse _flatGt;
						reverse _slopeGt;

						private _losLift = _state get "losLift";
						private _pickFirstLOS = {
							private _winner = [];
							{
								private _cand = _x;
								private _losHits = lineIntersectsSurfaces [
									_camStart,
									[_anchorX, _anchorY, ((_cand # 0) # 2) + _losLift],
									_ghost,
									_player,
									true,
									4,
									"GEOM",
									"FIRE"
								];
								private _blocked = false;
								{
									private _lObj = _x # 2;
									if ([_lObj, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn) then
									{
										private _lPar = _x # 3;
										if ((isNull _lPar) or {_lPar isEqualTo _lObj} or {[_lPar, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn}) exitWith
										{
											_blocked = true;
										};
									};
									if (_blocked) exitWith {};
								} forEach _losHits;
								if (not _blocked) exitWith {_winner = _cand;};
							} forEach _this;
							_winner;
						};

						private _losWinner = [];
						if (_flatLe isNotEqualTo []) then {_losWinner = _flatLe call _pickFirstLOS;};
						if ((_losWinner isEqualTo []) and {_flatGt isNotEqualTo []}) then {_losWinner = _flatGt call _pickFirstLOS;};
						if ((_losWinner isEqualTo []) and {_slopeLe isNotEqualTo []}) then {_losWinner = _slopeLe call _pickFirstLOS;};
						if ((_losWinner isEqualTo []) and {_slopeGt isNotEqualTo []}) then {_losWinner = _slopeGt call _pickFirstLOS;};

						if (_losWinner isNotEqualTo []) then
						{
							_chosenHit = _losWinner;
						} else {
							//no candidate had clear structural LOS: fall back to flat pool (if any) using aim-height rule
							if (_flatLe isNotEqualTo []) then
							{
								_chosenHit = _flatLe # 0;
							} else {
								if (_flatGt isNotEqualTo []) then
								{
									_chosenHit = _flatGt # 0;
								} else {
									if (_slopeLe isNotEqualTo []) then
									{
										_chosenHit = _slopeLe # 0;
									} else {
										_chosenHit = _slopeGt # 0;
									};
								};
							};
						};
					};
				};

				_chosenHit params ["_hitPos", "_hitNormal", "_hitObj"];
				_surfZ = _hitPos # 2;
				if ((vectorMagnitudeSqr _hitNormal) > 0.000001) then
				{
					_surfNormal = vectorNormalized _hitNormal;
				} else {
					_surfNormal = surfaceNormal _anchorXY;
				};
				if ((not (isNull _hitObj)) and {(_surfZ - _terrainZ) > 0.25}) then
				{
					_onElevatedSurface = true;
				};
			} else {
				_surfNormal = surfaceNormal _anchorXY;
			};

			//determine final surface height, normal, and base validity
			_finalZ = _surfZ + 0.05;
			_finalNormal = _surfNormal;
			_placingOnWater = false;

			if ((_state get "canFloat") and {_isOverWater} and {not _onElevatedSurface} and {_surfZ < 0}) then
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

			//slope check for non-water placement (max ~25 degrees)
			if (_baseValid and {not _placingOnWater} and {(_finalNormal # 2) < 0.906}) then
			{
				_baseValid = false;
				_baseBlockReason = "Surface slope is too steep";
			};
		};

		_finalZ = _finalZ + (_state get "vertOffset");
		_placePosASL = [_anchorX, _anchorY, _finalZ];

		_state set ["lastPlayerASL", _playerASL];
		if (_hasMultiFloor) then {_state set ["lastCamStart", _camStart];};
		_state set ["lastLookVec", _lookVec];
		_state set ["lastHx", _hx];
		_state set ["lastHy", _hy];
		_state set ["lastDist", _distance];
		_state set ["hasMultiFloor", _hasMultiFloor];
		_state set ["anchorX", _anchorX];
		_state set ["anchorY", _anchorY];
		_state set ["surfZ", _surfZ];
		_state set ["onElevatedSurface", _onElevatedSurface];
		_state set ["placingOnWater", _placingOnWater];
		_state set ["baseValid", _baseValid];
		_state set ["baseBlockReason", _baseBlockReason];
		_state set ["placePosASL", _placePosASL];
		_state set ["placePosAGL", ASLToAGL _placePosASL];
		_state set ["placeVectorUp", _finalNormal];
		_state set ["lightDownVec", _finalNormal vectorMultiply -1];
	} else {
		//yaw-only rotation: reuse cached surface height, normal, and base validity without raycasting
		_anchorX = _state get "anchorX";
		_anchorY = _state get "anchorY";
		_surfZ = _state get "surfZ";
		_onElevatedSurface = _state get "onElevatedSurface";
		_placingOnWater = _state get "placingOnWater";
		_finalNormal = _state get "placeVectorUp";
		_placePosASL = _state get "placePosASL";
		_baseValid = _state get "baseValid";
		_baseBlockReason = _state get "baseBlockReason";
	};

	//compute orthonormal vehicle basis aligned to surface normal
	private _sinYaw = sin _yaw;
	private _cosYaw = cos _yaw;
	private _dirVec = [_sinYaw, _cosYaw, 0];
	private _rightVec = _dirVec vectorCrossProduct _finalNormal;
	private _rightUnit = [_cosYaw, -_sinYaw, 0];
	private _alignedDir = _dirVec;
	if ((vectorMagnitudeSqr _rightVec) > 0.000001) then
	{
		_rightUnit = vectorNormalized _rightVec;
		_alignedDir = _finalNormal vectorCrossProduct _rightUnit;
	};

	if (_posInputChanged) then
	{
		_ghost setPosWorld _placePosASL;
	};
	_ghost setVectorDirAndUp [_alignedDir, _finalNormal];

	_placePosWorld = getPosWorld _ghost;
	_state set ["placePosWorld", _placePosWorld];
	_state set ["placeVectorDir", _alignedDir];
	_state set ["hasTransform", true];

	//batch-transform all 8 ASL corners, overhead light, and dynamic/static OBB centers in a single C++ matrixMultiply
	private _worldMat = [_rightUnit, _alignedDir, _finalNormal, _ghost modelToWorldWorld [0, 0, 0]];
	private _transformed = (_state get "cornersLightMat") matrixMultiply _worldMat;
	_state set ["worldMat", _worldMat];
	_state set ["ghostStatCenterW", _transformed deleteAt 10];
	_state set ["ghostDynCenterW", _transformed deleteAt 9];
	_state set ["lightPosWorld", _transformed deleteAt 8];
	_state set ["vCorners", _transformed];

	//invalidate per-transform derived caches (rebuilt lazily only if needed)
	_state set ["wCorners", []];
	_state set ["wireDirty", true];
	_state set ["rayArgs", []];
	_state set ["raysChecked", false];
	_state set ["staticCheckDone", false];
	_state set ["staticObsDone", false];
	_state set ["waterOverheadDone", false];
	_state set ["transformDirty", true];
} else {
	_baseValid = _state get "baseValid";
	_baseBlockReason = _state get "baseBlockReason";
};

private _ghostLight = _state get "ghostLight";
private _hasLight = (not _forceValidate) and {not (isNull _ghostLight)};

//attach #lightreflector to player and only update when player-relative position or downward direction changes noticeably
if (_hasLight) then
{
	private _relPos = _player vectorWorldToModelVisual ((_state get "lightPosWorld") vectorDiff (getPosWorldVisual _player));
	private _relDir = _player vectorWorldToModelVisual (_state get "lightDownVec");

	private _posChanged = (_relPos distanceSqr (_state get "lastLightRelPos")) > 0.0009;
	private _dirChanged = (_relDir distanceSqr (_state get "lastLightRelDir")) > 0.0002;

	if (_posChanged or _dirChanged) then
	{
		_relDir = vectorNormalized _relDir;
		private _refUp = if ((abs (_relDir # 1)) < 0.95) then {[0, 1, 0]} else {[1, 0, 0]};
		private _relUp = (vectorNormalized (_relDir vectorCrossProduct _refUp)) vectorCrossProduct _relDir;

		if (_posChanged) then
		{
			_state set ["lastLightRelPos", _relPos];
			_ghostLight attachTo [_player, _relPos];
		};
		_state set ["lastLightRelDir", _relDir];
		_ghostLight setVectorDirAndUp [_relDir, _relUp];
	};
};

//responsive rate-limited validation (~15 Hz moving, ~8 Hz stationary; immediate on confirm, base-validity recovery, or first move after idle)
private _prevBaseValid = _state get "lastBaseValid";
if (_baseValid isNotEqualTo _prevBaseValid) then
{
	_state set ["lastBaseValid", _baseValid];
};

private _validateInterval = if (_state get "transformDirty") then {0.065} else {0.12};
private _runValidation = _forceValidate or {(_now - (_state get "lastValidateTime")) >= _validateInterval} or {_baseValid and {not _prevBaseValid}};

private _isValid = _baseValid;
private _blockReason = _baseBlockReason;

if (_baseValid and {not _runValidation}) then
{
	_isValid = _state get "isValid";
	_blockReason = _state get "blockReason";
};

if (_baseValid and _runValidation) then
{
	_state set ["lastValidateTime", _now];
	_state set ["transformDirty", false];

	if (not _transformChanged) then
	{
		_anchorX = _state get "anchorX";
		_anchorY = _state get "anchorY";
		_surfZ = _state get "surfZ";
		_onElevatedSurface = _state get "onElevatedSurface";
		_placingOnWater = _state get "placingOnWater";
		_placePosWorld = _state get "placePosWorld";
	};

	(_state get "vCorners") params ["_v000", "_v100", "_v110", "_v010", "_v001", "_v101", "_v111", "_v011"];

	//check 1 (water only, cached per transform): overhead pier, bridge, or deck clearance
	if (_placingOnWater) then
	{
		if (_state get "waterOverheadDone") then
		{
			if (not (_state get "waterOverheadValid")) then
			{
				_isValid = false;
				_blockReason = "Blocked by overhead pier, bridge, or deck";
			};
		} else {
			private _overheadZ = (_playerZ + 1.5) max ((_v001 # 2) + 1.0);
			private _waterCheckCols = [
				[_anchorX, _anchorY],
				[_v001 # 0, _v001 # 1],
				[_v101 # 0, _v101 # 1],
				[_v111 # 0, _v111 # 1],
				[_v011 # 0, _v011 # 1]
			];
			private _modelMetaFn = _state get "modelMetaFn";
			private _modelMetaCache = _state get "modelMetaCache";
			private _firstSolidHitFn = _state get "firstSolidHitFn";
			private _lastWaterIdx = _state get "lastFailWaterIdx";
			if (_lastWaterIdx >= 0) then
			{
				private _wc = _waterCheckCols # _lastWaterIdx;
				private _wh = lineIntersectsSurfaces [[_wc # 0, _wc # 1, _overheadZ], [_wc # 0, _wc # 1, 0.05], _ghost, _player, true, 4, "GEOM", "FIRE"];
				if ((_wh isNotEqualTo []) and {(([_wh, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn) isNotEqualTo [])}) then
				{
					_isValid = false;
					_blockReason = "Blocked by overhead pier, bridge, or deck";
				};
			};
			if (_isValid) then
			{
				private _newWaterIdx = -1;
				{
					if (_forEachIndex isEqualTo _lastWaterIdx) then {continue;};
					private _wh = lineIntersectsSurfaces [[_x # 0, _x # 1, _overheadZ], [_x # 0, _x # 1, 0.05], _ghost, _player, true, 4, "GEOM", "FIRE"];
					if ((_wh isNotEqualTo []) and {(([_wh, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn) isNotEqualTo [])}) exitWith
					{
						_isValid = false;
						_blockReason = "Blocked by overhead pier, bridge, or deck";
						_newWaterIdx = _forEachIndex;
					};
				} forEach _waterCheckCols;
				_state set ["lastFailWaterIdx", _newWaterIdx];
			};
			_state set ["waterOverheadDone", true];
			_state set ["waterOverheadValid", _isValid];
		};
	};

	//check 2 (non-water, cheap/cached per transform): terrain penetration or elevated footprint support
	if (_isValid and {not _placingOnWater}) then
	{
		if (_state get "staticCheckDone") then
		{
			if (not (_state get "staticValid")) then
			{
				_isValid = false;
				_blockReason = _state get "staticBlockReason";
			};
		} else {
			if (not _onElevatedSurface) then
			{
				//check already-computed corners first (zero allocations); only transform midpoints if corners pass
				if (
					((getTerrainHeightASL _v000) > ((_v000 # 2) + 0.35)) or
					{(getTerrainHeightASL _v100) > ((_v100 # 2) + 0.35)} or
					{(getTerrainHeightASL _v110) > ((_v110 # 2) + 0.35)} or
					{(getTerrainHeightASL _v010) > ((_v010 # 2) + 0.35)}
				) then
				{
					_isValid = false;
					_blockReason = "Clipping into uneven terrain";
				} else {
					((_state get "footMidPtsMat") matrixMultiply (_state get "worldMat")) params ["_fm0", "_fm1", "_fm2", "_fm3"];
					if (
						((getTerrainHeightASL _fm0) > ((_fm0 # 2) + 0.35)) or
						{(getTerrainHeightASL _fm1) > ((_fm1 # 2) + 0.35)} or
						{(getTerrainHeightASL _fm2) > ((_fm2 # 2) + 0.35)} or
						{(getTerrainHeightASL _fm3) > ((_fm3 # 2) + 0.35)}
					) then
					{
						_isValid = false;
						_blockReason = "Clipping into uneven terrain";
					};
				};
			} else {
				private _supportWorld = (_state get "supportPtsMat") matrixMultiply (_state get "worldMat");
				private _bottomOffset = _surfZ - ((_supportWorld # 0) # 2);
				private _supportFilter = _state get "supportFilter";
				private _supportCache = _state get "supportCache";
				private _modelMetaFn = _state get "modelMetaFn";
				private _modelMetaCache = _state get "modelMetaCache";
				private _isValidSupportObjFn = _state get "isValidSupportObjFn";
				private _supOrder = (_state get "supportOrders") # (_state get "lastFailSupportIdx");

				{
					private _pt = _supportWorld # _x;
					private _px = _pt # 0;
					private _py = _pt # 1;
					private _expectedZ = (_pt # 2) + _bottomOffset;
					private _maxSupZ = _expectedZ + 0.35;
					private _ptHits = lineIntersectsSurfaces [
						[_px, _py, _expectedZ + 0.6],
						[_px, _py, _expectedZ - 0.75],
						_ghost,
						_player,
						true,
						6,
						"GEOM",
						"FIRE",
						false
					];
					private _hasSupport = false;
					{
						if ((((_x # 1) # 2) > 0.1) and {((_x # 0) # 2) <= _maxSupZ}) then
						{
							private _hObj = _x # 2;
							if ([_hObj, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn) then
							{
								private _hPar = _x # 3;
								if ((isNull _hPar) or {_hPar isEqualTo _hObj} or {[_hPar, _supportFilter, _supportCache, _modelMetaFn, _modelMetaCache] call _isValidSupportObjFn}) exitWith
								{
									_hasSupport = true;
								};
							};
							if (_hasSupport) exitWith {};
						};
					} forEach _ptHits;
					if (not _hasSupport) exitWith
					{
						_isValid = false;
						_blockReason = "Surface does not support full vehicle footprint";
						_state set ["lastFailSupportIdx", _x - 1];
					};
				} forEach _supOrder;
			};

			_state set ["staticCheckDone", true];
			_state set ["staticValid", _isValid];
			_state set ["staticBlockReason", _blockReason];
		};
	};

	//check 3 (dynamic, live broadphase + exact 3D OBB SAT): living units and nearby vehicles
	if (_isValid) then
	{
		private _nearby = (_state get "placePosAGL") nearEntities [_state get "nearClasses", _state get "nearSearchRadius"];
		if (_nearby isNotEqualTo []) then
		{
			private _gDynC = _state get "ghostDynCenterW";
			private _gDynRad = _state get "ghostDynRadius";
			(_state get "ghostDynHalf") params ["_gdhx", "_gdhy", "_gdhz"];
			(_state get "worldMat") params ["_gX", "_gY", "_gZ"];
			private _otherBboxCache = _state get "otherBboxCache";
			private _objWorldOBBFn = _state get "objWorldOBBFn";
			private _obbOverlapFn = _state get "obbOverlapFn";

			{
				if ((isNull _x) or {isObjectHidden _x}) then {continue;};
				private _other = _x;
				private _otherType = typeOf _other;
				private _cachedBox = _otherBboxCache get _otherType;
				if (isNil "_cachedBox") then
				{
					(boundingBoxReal [_other, "Geometry"]) params ["_obMin", "_obMax", "_obRadius"];
					if (_obRadius <= 0.05) then
					{
						(0 boundingBoxReal _other) params ["_vMin", "_vMax", "_vRadius"];
						_obMin = _vMin;
						_obMax = _vMax;
						_obRadius = _vRadius;
					};
					_cachedBox = [_obMin, _obMax, _obRadius];
					_otherBboxCache set [_otherType, _cachedBox];
				};
				_cachedBox params ["_obMin", "_obMax", "_obRadius"];
				private _maxD = _gDynRad + _obRadius + 1.0;
				if ((_gDynC distanceSqr (getPosWorld _other)) > (_maxD * _maxD)) then {continue;};

				private _oOBB = [_other, _obMin, _obMax, 0.2, 0.2] call _objWorldOBBFn;
				if (_oOBB isEqualTo []) then {continue;};
				_oOBB params ["_oC", "_oX", "_oY", "_oZ", "_ohx", "_ohy", "_ohz", "_oRad"];
				private _tightD = _gDynRad + _oRad;
				if ((_gDynC distanceSqr _oC) > (_tightD * _tightD)) then {continue;};

				if (([_gDynC, _gX, _gY, _gZ, _gdhx, _gdhy, _gdhz, _oC, _oX, _oY, _oZ, _ohx, _ohy, _ohz] call _obbOverlapFn) isNotEqualTo []) exitWith
				{
					_isValid = false;
					_blockReason = "Blocked by a unit or vehicle inside placement area";
				};
			} forEach _nearby;
		};
	};

	//check 4 (general world & terrain obstacles): spatially cached broadphase + exact 3D OBB SAT + merged Tier-2 sub-box ray sweep
	if (_isValid) then
	{
		//refresh spatial bubble if stale (1.5 s) or on confirm click when anchor hasn't moved
		if (not _posInputChanged) then
		{
			[_state, _anchorX, _anchorY, _playerZ max _surfZ, _now, _forceValidate] call (_state get "refreshStaticCacheFn");
		};

		//if previously blocked by a collapsible object (tree/bush/fence/sign), re-validate immediately if it was felled or hidden
		if ((_state get "staticObsDone") and {not (_state get "staticObsValid")}) then
		{
			private _lastBlk = _state get "lastBlockStaticObj";
			if ((not (isNull _lastBlk)) and {(isObjectHidden _lastBlk) or {(_state get "lastBlockStaticCollapse") and {(damage _lastBlk) >= 0.95}}}) then
			{
				_state set ["staticObsDone", false];
			};
		};

		private _missionObjs = _state get "staticMissionObjs";
		private _needTerrainCheck = _forceValidate or {not (_state get "staticObsDone")};
		private _needMissionCheck = _missionObjs isNotEqualTo [];

		if ((not _needTerrainCheck) and {not (_state get "staticObsValid")}) then
		{
			_isValid = false;
			_blockReason = _state get "staticObsBlockReason";
		};

		if (_isValid and {_needTerrainCheck or _needMissionCheck}) then
		{
			private _gStatC = _state get "ghostStatCenterW";
			private _gStatRad = _state get "ghostStatRadius";
			(_state get "ghostStatHalf") params ["_gshx", "_gshy", "_gshz"];
			(_state get "ghostStatBounds") params ["_gx0", "_gx1", "_gy0", "_gy1", "_zRayLow", "_gz1", "_gMidX", "_gMidY", "_gStatMidZ"];
			private _worldMat = _state get "worldMat";
			_worldMat params ["_gX", "_gY", "_gZ"];
			private _obbOverlapFn = _state get "obbOverlapFn";
			private _objWorldOBBFn = _state get "objWorldOBBFn";
			private _modelMetaFn = _state get "modelMetaFn";
			private _modelMetaCache = _state get "modelMetaCache";
			private _firstSolidHitFn = _state get "firstSolidHitFn";

			private _hasTier2Overlap = false;
			private _hasMissionTier2 = false;
			private _blockedByMission = false;
			private _ux0 = 1e6;
			private _ux1 = -1e6;
			private _uy0 = 1e6;
			private _uy1 = -1e6;
			private _uz0 = 1e6;
			private _uz1 = -1e6;
			private _vegCenterPts = [];
			private _blockObj = objNull;
			private _blockCollapse = false;

			//4a) Static terrain objects (cached per transform)
			if (_needTerrainCheck) then
			{
				//Tier 1: compact solid terrain objects & bushes (direct 3D OBB SAT block)
				{
					_x params ["_obj", "_canCollapse", "_isVeg", "_oC", "_oX", "_oY", "_oZ", "_ohx", "_ohy", "_ohz", "_oRad"];
					if ((isNull _obj) or {isObjectHidden _obj} or {_canCollapse and {(damage _obj) >= 0.95}}) then {continue;};
					private _maxD = _gStatRad + _oRad;
					if ((_gStatC distanceSqr _oC) > (_maxD * _maxD)) then {continue;};

					if (([_gStatC, _gX, _gY, _gZ, _gshx, _gshy, _gshz, _oC, _oX, _oY, _oZ, _ohx, _ohy, _ohz] call _obbOverlapFn) isNotEqualTo []) exitWith
					{
						_isValid = false;
						_blockReason = if (_isVeg) then {"Blocked by a tree or bush"} else {"Blocked by a nearby object"};
						_blockObj = _obj;
						_blockCollapse = _canCollapse;
					};
				} forEach (_state get "staticTerrainTier1");

				//Tier 2: wide/large terrain objects (wide trees, walls, fences, large rocks, buildings/hangars)
				//collect union of 3D overlap sub-boxes for one merged GEOM/PHYSX ray sweep
				if (_isValid) then
				{
					{
						_x params ["_obj", "_canCollapse", "_isVeg", "_oC", "_oX", "_oY", "_oZ", "_ohx", "_ohy", "_ohz", "_oRad", "_trunkAnchorW"];
						if ((isNull _obj) or {isObjectHidden _obj} or {_canCollapse and {(damage _obj) >= 0.95}}) then {continue;};
						private _maxD = _gStatRad + _oRad;
						if ((_gStatC distanceSqr _oC) > (_maxD * _maxD)) then {continue;};

						private _satRes = [_gStatC, _gX, _gY, _gZ, _gshx, _gshy, _gshz, _oC, _oX, _oY, _oZ, _ohx, _ohy, _ohz] call _obbOverlapFn;
						if (_satRes isEqualTo []) then {continue;};
						_satRes params ["_dx", "_dy", "_dz", "_extX", "_extY", "_extZ"];

						private _oz1 = (_gStatMidZ + (_gshz min (_dz + _extZ))) min (_gz1 - 0.02);
						if (_oz1 < _zRayLow) then {continue;};
						private _oz0 = ((_gStatMidZ + ((-_gshz) max (_dz - _extZ))) max _zRayLow) min _oz1;
						private _ox0 = (_gMidX + ((-_gshx) max (_dx - _extX))) max (_gx0 + 0.02);
						private _ox1 = (_gMidX + (_gshx min (_dx + _extX))) min (_gx1 - 0.02);
						private _oy0 = (_gMidY + ((-_gshy) max (_dy - _extY))) max (_gy0 + 0.02);
						private _oy1 = (_gMidY + (_gshy min (_dy + _extY))) min (_gy1 - 0.02);

						if ((_ox1 - _ox0) < 0.08) then
						{
							private _mx = (_ox0 + _ox1) * 0.5;
							_ox0 = (_mx - 0.05) max (_gx0 + 0.01);
							_ox1 = (_mx + 0.05) min (_gx1 - 0.01);
						};
						if ((_oy1 - _oy0) < 0.08) then
						{
							private _my = (_oy0 + _oy1) * 0.5;
							_oy0 = (_my - 0.05) max (_gy0 + 0.01);
							_oy1 = (_my + 0.05) min (_gy1 - 0.01);
						};

						_hasTier2Overlap = true;
						if (_ox0 < _ux0) then {_ux0 = _ox0;};
						if (_ox1 > _ux1) then {_ux1 = _ox1;};
						if (_oy0 < _uy0) then {_uy0 = _oy0;};
						if (_oy1 > _uy1) then {_uy1 = _oy1;};
						if (_oz0 < _uz0) then {_uz0 = _oz0;};
						if (_oz1 > _uz1) then {_uz1 = _oz1;};

						if (_isVeg and {_trunkAnchorW isNotEqualTo []}) then
						{
							private _trunkAtGhost = _trunkAnchorW vectorAdd (_oZ vectorMultiply ((_gStatC vectorDiff _trunkAnchorW) vectorDotProduct _oZ));
							private _tdW = _trunkAtGhost vectorDiff _gStatC;
							private _tx = _gMidX + (_tdW vectorDotProduct _gX);
							private _ty = _gMidY + (_tdW vectorDotProduct _gY);
							if ((_tx >= (_gx0 - 0.35)) and {_tx <= (_gx1 + 0.35)} and {_ty >= (_gy0 - 0.35)} and {_ty <= (_gy1 + 0.35)}) then
							{
								_vegCenterPts pushBack [(_tx max (_gx0 + 0.02)) min (_gx1 - 0.02), (_ty max (_gy0 + 0.02)) min (_gy1 - 0.02)];
							};
						};
					} forEach (_state get "staticTerrainTier2");
				};
			};

			//4b) Mission/Eden/Zeus/movable static objects (crates, barrels, fortifications, wrecks, placed buildings/props)
			if (_isValid and _needMissionCheck) then
			{
				{
					_x params ["_obj", "_canCollapse", "_isVeg", "_isBush", "_hasGeom", "_isWreck", "_bMin", "_bMax"];
					if ((isNull _obj) or {isObjectHidden _obj} or {not (isNull objectParent _obj)} or {_canCollapse and {(damage _obj) >= 0.95}}) then {continue;};

					private _oOBB = [_obj, _bMin, _bMax, 0, 0] call _objWorldOBBFn;
					if (_oOBB isEqualTo []) then {continue;};
					_oOBB params ["_oC", "_oX", "_oY", "_oZ", "_ohx", "_ohy", "_ohz", "_oRad"];
					private _maxD = _gStatRad + _oRad;
					if ((_gStatC distanceSqr _oC) > (_maxD * _maxD)) then {continue;};

					private _satRes = [_gStatC, _gX, _gY, _gZ, _gshx, _gshy, _gshz, _oC, _oX, _oY, _oZ, _ohx, _ohy, _ohz] call _obbOverlapFn;
					if (_satRes isEqualTo []) then {continue;};

					private _maxH = (_ohx max _ohy) * 2;
					if (_isWreck or _isBush or {not _hasGeom} or {_maxH <= 2.4}) exitWith
					{
						_isValid = false;
						_blockedByMission = true;
						_blockReason = if (_isVeg) then {"Blocked by a tree or bush"} else {"Blocked by a nearby object"};
						_blockObj = _obj;
						_blockCollapse = _canCollapse;
					};

					//large mission object (e.g. Eden hangar, placed wide tree, wall, rock): merge into Tier-2 sub-box ray sweep
					_satRes params ["_dx", "_dy", "_dz", "_extX", "_extY", "_extZ"];
					private _oz1 = (_gStatMidZ + (_gshz min (_dz + _extZ))) min (_gz1 - 0.02);
					if (_oz1 < _zRayLow) then {continue;};
					private _oz0 = ((_gStatMidZ + ((-_gshz) max (_dz - _extZ))) max _zRayLow) min _oz1;
					private _ox0 = (_gMidX + ((-_gshx) max (_dx - _extX))) max (_gx0 + 0.02);
					private _ox1 = (_gMidX + (_gshx min (_dx + _extX))) min (_gx1 - 0.02);
					private _oy0 = (_gMidY + ((-_gshy) max (_dy - _extY))) max (_gy0 + 0.02);
					private _oy1 = (_gMidY + (_gshy min (_dy + _extY))) min (_gy1 - 0.02);

					if ((_ox1 - _ox0) < 0.08) then
					{
						private _mx = (_ox0 + _ox1) * 0.5;
						_ox0 = (_mx - 0.05) max (_gx0 + 0.01);
						_ox1 = (_mx + 0.05) min (_gx1 - 0.01);
					};
					if ((_oy1 - _oy0) < 0.08) then
					{
						private _my = (_oy0 + _oy1) * 0.5;
						_oy0 = (_my - 0.05) max (_gy0 + 0.01);
						_oy1 = (_my + 0.05) min (_gy1 - 0.01);
					};

					_hasTier2Overlap = true;
					_hasMissionTier2 = true;
					if (_ox0 < _ux0) then {_ux0 = _ox0;};
					if (_ox1 > _ux1) then {_ux1 = _ox1;};
					if (_oy0 < _uy0) then {_uy0 = _oy0;};
					if (_oy1 > _uy1) then {_uy1 = _oy1;};
					if (_oz0 < _uz0) then {_uz0 = _oz0;};
					if (_oz1 > _uz1) then {_uz1 = _oz1;};

					if (_isVeg) then
					{
						private _trunkAnchorW = _obj modelToWorldWorld [0, 0, _bMin # 2];
						private _trunkAtGhost = _trunkAnchorW vectorAdd (_oZ vectorMultiply ((_gStatC vectorDiff _trunkAnchorW) vectorDotProduct _oZ));
						private _tdW = _trunkAtGhost vectorDiff _gStatC;
						private _tx = _gMidX + (_tdW vectorDotProduct _gX);
						private _ty = _gMidY + (_tdW vectorDotProduct _gY);
						if ((_tx >= (_gx0 - 0.35)) and {_tx <= (_gx1 + 0.35)} and {_ty >= (_gy0 - 0.35)} and {_ty <= (_gy1 + 0.35)}) then
						{
							_vegCenterPts pushBack [(_tx max (_gx0 + 0.02)) min (_gx1 - 0.02), (_ty max (_gy0 + 0.02)) min (_gy1 - 0.02)];
						};
					};
				} forEach _missionObjs;
			};

			//4c) Merged Tier-2 adaptive GEOM/PHYSX ray sweep strictly inside the 3D overlap sub-box
			if (_isValid and _hasTier2Overlap and {_ux1 > _ux0} and {_uy1 > _uy0}) then
			{
				private _subW = _ux1 - _ux0;
				private _subL = _uy1 - _uy0;
				private _subH = (_uz1 - _uz0) max 0;
				private _zLo = _uz0 + ((_subH * 0.08) min 0.12);
				private _probePtsMat = [];

				//priority probes directly across any overlapping wide tree's trunk centerline
				{
					_x params ["_tx", "_ty"];
					private _ax0 = (_tx - 0.4) max _ux0;
					private _ax1 = (_tx + 0.4) min _ux1;
					if ((_ax1 - _ax0) > 0.04) then
					{
						_probePtsMat pushBack [_ax0, _ty, _zLo, 1];
						_probePtsMat pushBack [_ax1, _ty, _zLo, 1];
					};
					private _ay0 = (_ty - 0.4) max _uy0;
					private _ay1 = (_ty + 0.4) min _uy1;
					if ((_ay1 - _ay0) > 0.04) then
					{
						_probePtsMat pushBack [_tx, _ay0, _zLo, 1];
						_probePtsMat pushBack [_tx, _ay1, _zLo, 1];
					};
					if (_subH > 0.2) then
					{
						_probePtsMat pushBack [_tx, _ty, _uz1, 1];
						_probePtsMat pushBack [_tx, _ty, _uz0, 1];
					};
				} forEach _vegCenterPts;

				//dense horizontal grid stepping across shorter axis, spanning full longer axis (plus perpendicular cross-rays)
				if (_subW <= _subL) then
				{
					private _nLo = ((ceil (_subW / 0.28)) max 2) min 16;
					private _invLo = 1 / (_nLo - 1);
					for "_i" from 0 to (_nLo - 1) do
					{
						private _px = _ux0 + (_subW * (_i * _invLo));
						_probePtsMat pushBack [_px, _uy0, _zLo, 1];
						_probePtsMat pushBack [_px, _uy1, _zLo, 1];
					};

					private _nCross = ((ceil (_subL / 1.5)) max 2) min 6;
					private _invCross = 1 / (_nCross - 1);
					for "_i" from 0 to (_nCross - 1) do
					{
						private _py = _uy0 + (_subL * (_i * _invCross));
						_probePtsMat pushBack [_ux0, _py, _zLo, 1];
						_probePtsMat pushBack [_ux1, _py, _zLo, 1];
					};

					if (_subH > 0.45) then
					{
						private _zHi = _uz1 - ((_subH * 0.10) min 0.15);
						private _nHi = ((ceil (_subW / 0.70)) max 2) min 8;
						private _invHi = 1 / (_nHi - 1);
						for "_i" from 0 to (_nHi - 1) do
						{
							private _px = _ux0 + (_subW * (_i * _invHi));
							_probePtsMat pushBack [_px, _uy0, _zHi, 1];
							_probePtsMat pushBack [_px, _uy1, _zHi, 1];
						};

						if (_subH > 1.4) then
						{
							private _zMid = (_uz0 + _uz1) * 0.5;
							for "_i" from 0 to (_nHi - 1) do
							{
								private _px = _ux0 + (_subW * (_i * _invHi));
								_probePtsMat pushBack [_px, _uy0, _zMid, 1];
								_probePtsMat pushBack [_px, _uy1, _zMid, 1];
							};
						};
					};
				} else {
					private _nLo = ((ceil (_subL / 0.28)) max 2) min 16;
					private _invLo = 1 / (_nLo - 1);
					for "_i" from 0 to (_nLo - 1) do
					{
						private _py = _uy0 + (_subL * (_i * _invLo));
						_probePtsMat pushBack [_ux0, _py, _zLo, 1];
						_probePtsMat pushBack [_ux1, _py, _zLo, 1];
					};

					private _nCross = ((ceil (_subW / 1.5)) max 2) min 6;
					private _invCross = 1 / (_nCross - 1);
					for "_i" from 0 to (_nCross - 1) do
					{
						private _px = _ux0 + (_subW * (_i * _invCross));
						_probePtsMat pushBack [_px, _uy0, _zLo, 1];
						_probePtsMat pushBack [_px, _uy1, _zLo, 1];
					};

					if (_subH > 0.45) then
					{
						private _zHi = _uz1 - ((_subH * 0.10) min 0.15);
						private _nHi = ((ceil (_subL / 0.70)) max 2) min 8;
						private _invHi = 1 / (_nHi - 1);
						for "_i" from 0 to (_nHi - 1) do
						{
							private _py = _uy0 + (_subL * (_i * _invHi));
							_probePtsMat pushBack [_ux0, _py, _zHi, 1];
							_probePtsMat pushBack [_ux1, _py, _zHi, 1];
						};

						if (_subH > 1.4) then
						{
							private _zMid = (_uz0 + _uz1) * 0.5;
							for "_i" from 0 to (_nHi - 1) do
							{
								private _py = _uy0 + (_subL * (_i * _invHi));
								_probePtsMat pushBack [_ux0, _py, _zMid, 1];
								_probePtsMat pushBack [_ux1, _py, _zMid, 1];
							};
						};
					};
				};

				if (_probePtsMat isNotEqualTo []) then
				{
					private _probeW = _probePtsMat matrixMultiply _worldMat;
					private _probeLast = (count _probeW) - 2;
					for "_i" from 0 to _probeLast step 2 do
					{
						private _hits = lineIntersectsSurfaces [_probeW # _i, _probeW # (_i + 1), _ghost, objNull, true, 4, "GEOM", "PHYSX"];
						if (_hits isEqualTo []) then {continue;};
						private _solidHit = [_hits, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn;
						if (_solidHit isNotEqualTo []) exitWith
						{
							_solidHit params ["_hitObj", "_hitIsVeg", "_hitCollapse"];
							_isValid = false;
							_blockObj = _hitObj;
							_blockCollapse = _hitCollapse;
							if (isNull _hitObj) then
							{
								_blockReason = "Clipping with terrain or nearby object";
							} else {
								_blockReason = if (_hitIsVeg) then {"Blocked by a tree or bush"} else {"Blocked by a nearby object"};
							};
						};
					};
				};
			};

			//cache static terrain result per transform (never cache movable mission-object blocks as static terrain state)
			if (_needTerrainCheck and {not _blockedByMission} and {_isValid or {not _hasMissionTier2}}) then
			{
				_state set ["staticObsDone", true];
				_state set ["staticObsValid", _isValid];
				_state set ["staticObsBlockReason", _blockReason];
				_state set ["lastBlockStaticObj", _blockObj];
				_state set ["lastBlockStaticCollapse", _blockCollapse];
			};
		};
	};

	//check 5 (most expensive, runs last): 3D bounding box 18-ray mesh with last-hit-first rejection and 3 Hz stationary cadence
	if (_isValid) then
	{
		if (_forceValidate or {not (_state get "raysChecked")} or {_now >= (_state get "nextRayCheck")}) then
		{
			private _rayArgs = _state get "rayArgs";
			if (_rayArgs isEqualTo []) then
			{
				((_state get "rayPtsMat") matrixMultiply (_state get "worldMat")) params ["_r000", "_r100", "_r110", "_r010", "_mFront", "_mBack", "_mLeft", "_mRight"];
				_rayArgs = [
					[_r000, _r110, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r100, _r010, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_mFront, _mBack, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_mLeft, _mRight, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r000, _v111, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r100, _v011, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r000, _r100, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r100, _r110, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r110, _r010, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r010, _r000, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_v001, _v101, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_v101, _v111, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_v111, _v011, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_v011, _v001, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r000, _v001, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r100, _v101, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r110, _v111, _ghost, objNull, true, 4, "GEOM", "FIRE"],
					[_r010, _v011, _ghost, objNull, true, 4, "GEOM", "FIRE"]
				];
				_state set ["rayArgs", _rayArgs];
			};

			private _modelMetaFn = _state get "modelMetaFn";
			private _modelMetaCache = _state get "modelMetaCache";
			private _firstSolidHitFn = _state get "firstSolidHitFn";

			private _lastHitIdx = _state get "lastHitRayIdx";
			private _rayHit = [];
			if (_lastHitIdx >= 0) then
			{
				private _lh = lineIntersectsSurfaces (_rayArgs # _lastHitIdx);
				if (_lh isNotEqualTo []) then
				{
					_rayHit = [_lh, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn;
				};
			};

			if (_rayHit isNotEqualTo []) then
			{
				_isValid = false;
				_blockReason = if (_rayHit # 1) then {"Blocked by a tree or bush"} else {"Clipping with terrain or nearby object"};
			} else {
				private _newHitIdx = -1;
				{
					if (_forEachIndex isEqualTo _lastHitIdx) then {continue;};
					private _rh = lineIntersectsSurfaces _x;
					if (_rh isEqualTo []) then {continue;};
					private _solidHit = [_rh, _modelMetaFn, _modelMetaCache] call _firstSolidHitFn;
					if (_solidHit isNotEqualTo []) exitWith
					{
						_isValid = false;
						_blockReason = if (_solidHit # 1) then {"Blocked by a tree or bush"} else {"Clipping with terrain or nearby object"};
						_newHitIdx = _forEachIndex;
					};
				} forEach _rayArgs;
				_state set ["lastHitRayIdx", _newHitIdx];
			};

			_state set ["raysChecked", true];
			_state set ["raysValid", _isValid];
			_state set ["raysBlockReason", _blockReason];
			_state set ["nextRayCheck", _now + 0.33];
		} else {
			if (not (_state get "raysValid")) then
			{
				_isValid = false;
				_blockReason = _state get "raysBlockReason";
			};
		};
	};
};

if (_runValidation or {not _baseValid}) then
{
	_state set ["isValid", _isValid];
	_state set ["blockReason", _blockReason];
};

//skip visual rendering updates on synchronous confirm-click validation pass
if (_forceValidate) exitWith {};

//update overhead #lightreflector color (green = valid, red = blocked) and adaptive day/night light + wireframe state
if (_hasLight and {_isValid isNotEqualTo (_state get "lastLightValid")}) then
{
	_state set ["lastLightValid", _isValid];
	if (_isValid) then
	{
		_ghostLight setLightColor [0.05, 0.9, 0.1];
		_ghostLight setLightAmbient [0.02, 0.4, 0.04];
	} else {
		_ghostLight setLightColor [1, 0.06, 0.06];
		_ghostLight setLightAmbient [0.45, 0.03, 0.03];
	};
};

private _visionMode = currentVisionMode _player;
if ((_now >= (_state get "nextLightUpdate")) or {_visionMode isNotEqualTo (_state get "lastVisionMode")}) then
{
	_state set ["nextLightUpdate", _now + 0.5];
	_state set ["lastVisionMode", _visionMode];

	private _aperture = (apertureParams) # 0;
	if ((not (finite _aperture)) or {_aperture <= 0}) then {_aperture = 1;};
	private _apertureSqr = _aperture * _aperture;

	//getLighting # 1 inside Draw3D is already eye-accommodated (divided by aperture^2); undo to recover raw world ambient
	private _rawAmbient = ((getLighting) # 1) * _apertureSqr;
	if (not (finite _rawAmbient)) then {_rawAmbient = 0;};

	if (_hasLight) then
	{
		//scale to raw world ambient (~3.5x cuts through direct midday sun) while capping to current camera exposure indoors/in shade
		private _intensity = (((_rawAmbient * 3.5) min (_apertureSqr * 25)) max 80) min 10000000;
		if (_visionMode isEqualTo 1) then
		{
			_intensity = (_intensity * 0.075) max 15;
		};

		private _lastIntensity = _state get "lastLightIntensity";
		if ((_lastIntensity < 0) or {(abs (_intensity - _lastIntensity)) > (_lastIntensity * 0.05)}) then
		{
			_state set ["lastLightIntensity", _intensity];
			_ghostLight setLightIntensity _intensity;
		};
	};

	//switch wireframe between drawLine3D (crisp in daylight) and thin drawLaser (visible at night/dark interiors/NVGs) with hysteresis
	private _useLaser = _state get "useLaserWire";
	if (_useLaser) then
	{
		if ((_visionMode isEqualTo 0) and {_rawAmbient > 1800} and {_aperture > 16}) then
		{
			_useLaser = false;
			_state set ["useLaserWire", false];
			_state set ["wireDirty", true];
		};
	} else {
		if ((_visionMode isNotEqualTo 0) or {_rawAmbient < 1200} or {_aperture < 12}) then
		{
			_useLaser = true;
			_state set ["useLaserWire", true];
			_state set ["wireDirty", true];
		};
	};

	if (_useLaser) then
	{
		private _emissive = (((_rawAmbient * 0.04) min (_apertureSqr * 0.35)) max 80) min 4000;
		if (_visionMode isEqualTo 1) then
		{
			_emissive = (_emissive * 0.25) max 18;
		};

		private _lastEmissive = _state get "lastLaserEmissive";
		if ((_lastEmissive < 0) or {(abs (_emissive - _lastEmissive)) > (_lastEmissive * 0.1)}) then
		{
			_state set ["lastLaserEmissive", _emissive];
			_state set ["laserValidColor", [0, _emissive, 0]];
			_state set ["laserInvalidColor", [_emissive, 0, 0]];
			_state set ["lastWireValid", -1];
		};
	};
};

//render 3D bounding box wireframe in green (valid) or red (blocked), caching edge tuples and unrolling draw calls
private _useLaserWire = _state get "useLaserWire";
private _wireLines = _state get "wireLines";
private _wireDirty = _state get "wireDirty";
private _wireColorChanged = _isValid isNotEqualTo (_state get "lastWireValid");
if (_wireDirty) then
{
	if (_useLaserWire) then
	{
		(_state get "vCorners") params ["_v000", "_v100", "_v110", "_v010", "_v001", "_v101", "_v111", "_v011"];
		(_state get "worldMat") params ["_wxAxis", "_wyAxis", "_wzAxis"];
		private _wxNeg = _wxAxis vectorMultiply -1;
		private _wyNeg = _wyAxis vectorMultiply -1;
		private _wzNeg = _wzAxis vectorMultiply -1;
		(_state get "laserLens") params ["_lx", "_ly", "_lz"];
		private _wireColor = _state get (if (_isValid) then {"laserValidColor"} else {"laserInvalidColor"});
		//draw each edge bidirectionally (24 rays) so edges intersecting walls/terrain still draw cleanly from both exposed ends
		_wireLines = [
			[_v000, _wxAxis, _wireColor, [], 0, 0.4, _lx, false],
			[_v100, _wxNeg,  _wireColor, [], 0, 0.4, _lx, false],
			[_v010, _wxAxis, _wireColor, [], 0, 0.4, _lx, false],
			[_v110, _wxNeg,  _wireColor, [], 0, 0.4, _lx, false],
			[_v001, _wxAxis, _wireColor, [], 0, 0.4, _lx, false],
			[_v101, _wxNeg,  _wireColor, [], 0, 0.4, _lx, false],
			[_v011, _wxAxis, _wireColor, [], 0, 0.4, _lx, false],
			[_v111, _wxNeg,  _wireColor, [], 0, 0.4, _lx, false],
			[_v000, _wyAxis, _wireColor, [], 0, 0.4, _ly, false],
			[_v010, _wyNeg,  _wireColor, [], 0, 0.4, _ly, false],
			[_v100, _wyAxis, _wireColor, [], 0, 0.4, _ly, false],
			[_v110, _wyNeg,  _wireColor, [], 0, 0.4, _ly, false],
			[_v001, _wyAxis, _wireColor, [], 0, 0.4, _ly, false],
			[_v011, _wyNeg,  _wireColor, [], 0, 0.4, _ly, false],
			[_v101, _wyAxis, _wireColor, [], 0, 0.4, _ly, false],
			[_v111, _wyNeg,  _wireColor, [], 0, 0.4, _ly, false],
			[_v000, _wzAxis, _wireColor, [], 0, 0.4, _lz, false],
			[_v001, _wzNeg,  _wireColor, [], 0, 0.4, _lz, false],
			[_v100, _wzAxis, _wireColor, [], 0, 0.4, _lz, false],
			[_v101, _wzNeg,  _wireColor, [], 0, 0.4, _lz, false],
			[_v110, _wzAxis, _wireColor, [], 0, 0.4, _lz, false],
			[_v111, _wzNeg,  _wireColor, [], 0, 0.4, _lz, false],
			[_v010, _wzAxis, _wireColor, [], 0, 0.4, _lz, false],
			[_v011, _wzNeg,  _wireColor, [], 0, 0.4, _lz, false]
		];
	} else {
		private _wCorners = _state get "wCorners";
		if (_wCorners isEqualTo []) then
		{
			(_state get "vCorners") params ["_v000", "_v100", "_v110", "_v010", "_v001", "_v101", "_v111", "_v011"];
			_wCorners = [
				ASLToAGL _v000, ASLToAGL _v100, ASLToAGL _v110, ASLToAGL _v010,
				ASLToAGL _v001, ASLToAGL _v101, ASLToAGL _v111, ASLToAGL _v011
			];
			_state set ["wCorners", _wCorners];
		};
		_wCorners params ["_w000", "_w100", "_w110", "_w010", "_w001", "_w101", "_w111", "_w011"];
		private _wireColor = _state get (if (_isValid) then {"wireValidColor"} else {"wireInvalidColor"});
		_wireLines = [
			[_w000, _w100, _wireColor, 10], [_w100, _w110, _wireColor, 10], [_w110, _w010, _wireColor, 10], [_w010, _w000, _wireColor, 10],
			[_w001, _w101, _wireColor, 10], [_w101, _w111, _wireColor, 10], [_w111, _w011, _wireColor, 10], [_w011, _w001, _wireColor, 10],
			[_w000, _w001, _wireColor, 10], [_w100, _w101, _wireColor, 10], [_w110, _w111, _wireColor, 10], [_w010, _w011, _wireColor, 10]
		];
	};
	_state set ["wireLines", _wireLines];
	_state set ["wireDirty", false];
	_state set ["lastWireValid", _isValid];
} else {
	if (_wireColorChanged) then
	{
		private _wireColor = if (_useLaserWire) then
		{
			_state get (if (_isValid) then {"laserValidColor"} else {"laserInvalidColor"})
		} else {
			_state get (if (_isValid) then {"wireValidColor"} else {"wireInvalidColor"})
		};
		(_wireLines # 0) set [2, _wireColor];
		(_wireLines # 1) set [2, _wireColor];
		(_wireLines # 2) set [2, _wireColor];
		(_wireLines # 3) set [2, _wireColor];
		(_wireLines # 4) set [2, _wireColor];
		(_wireLines # 5) set [2, _wireColor];
		(_wireLines # 6) set [2, _wireColor];
		(_wireLines # 7) set [2, _wireColor];
		(_wireLines # 8) set [2, _wireColor];
		(_wireLines # 9) set [2, _wireColor];
		(_wireLines # 10) set [2, _wireColor];
		(_wireLines # 11) set [2, _wireColor];
		if (_useLaserWire) then
		{
			(_wireLines # 12) set [2, _wireColor];
			(_wireLines # 13) set [2, _wireColor];
			(_wireLines # 14) set [2, _wireColor];
			(_wireLines # 15) set [2, _wireColor];
			(_wireLines # 16) set [2, _wireColor];
			(_wireLines # 17) set [2, _wireColor];
			(_wireLines # 18) set [2, _wireColor];
			(_wireLines # 19) set [2, _wireColor];
			(_wireLines # 20) set [2, _wireColor];
			(_wireLines # 21) set [2, _wireColor];
			(_wireLines # 22) set [2, _wireColor];
			(_wireLines # 23) set [2, _wireColor];
		};
		_state set ["lastWireValid", _isValid];
	};
};

if (_useLaserWire) then
{
	drawLaser (_wireLines # 0);
	drawLaser (_wireLines # 1);
	drawLaser (_wireLines # 2);
	drawLaser (_wireLines # 3);
	drawLaser (_wireLines # 4);
	drawLaser (_wireLines # 5);
	drawLaser (_wireLines # 6);
	drawLaser (_wireLines # 7);
	drawLaser (_wireLines # 8);
	drawLaser (_wireLines # 9);
	drawLaser (_wireLines # 10);
	drawLaser (_wireLines # 11);
	drawLaser (_wireLines # 12);
	drawLaser (_wireLines # 13);
	drawLaser (_wireLines # 14);
	drawLaser (_wireLines # 15);
	drawLaser (_wireLines # 16);
	drawLaser (_wireLines # 17);
	drawLaser (_wireLines # 18);
	drawLaser (_wireLines # 19);
	drawLaser (_wireLines # 20);
	drawLaser (_wireLines # 21);
	drawLaser (_wireLines # 22);
	drawLaser (_wireLines # 23);
} else {
	drawLine3D (_wireLines # 0);
	drawLine3D (_wireLines # 1);
	drawLine3D (_wireLines # 2);
	drawLine3D (_wireLines # 3);
	drawLine3D (_wireLines # 4);
	drawLine3D (_wireLines # 5);
	drawLine3D (_wireLines # 6);
	drawLine3D (_wireLines # 7);
	drawLine3D (_wireLines # 8);
	drawLine3D (_wireLines # 9);
	drawLine3D (_wireLines # 10);
	drawLine3D (_wireLines # 11);
};

//update bottom HUD status bar only when validity or block reason changes (using cached StructuredText & control handle)
if ((_isValid isNotEqualTo (_state get "lastHudValid")) or {_blockReason isNotEqualTo (_state get "lastHudReason")}) then
{
	private _statusCtrl = _state get "hudCtrl";
	if (isNull _statusCtrl) then
	{
		private _hudDisplay = uiNamespace getVariable ["macp_garagePlacementHUD", displayNull];
		if (not (isNull _hudDisplay)) then
		{
			_statusCtrl = _hudDisplay displayCtrl 6301;
			_state set ["hudCtrl", _statusCtrl];
		};
	};
	if (not (isNull _statusCtrl)) then
	{
		_state set ["lastHudValid", _isValid];
		_state set ["lastHudReason", _blockReason];
		if (_isValid) then
		{
			_statusCtrl ctrlSetStructuredText (_state get "hudValidText");
		} else {
			private _hudCache = _state get "hudCache";
			private _cachedText = _hudCache get _blockReason;
			if (isNil "_cachedText") then
			{
				_cachedText = parseText ((_state get "hudBlockedPrefix") + _blockReason + (_state get "hudBlockedSuffix"));
				_hudCache set [_blockReason, _cachedText];
			};
			_statusCtrl ctrlSetStructuredText _cachedText;
		};
	};
};
