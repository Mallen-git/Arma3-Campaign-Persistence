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
					private _objValid = isNull _hObj;
					if (not _objValid) then
					{
						private _hType = typeOf _hObj;
						if (_hType isEqualTo "") then
						{
							_objValid = true;
						} else {
							_objValid = _supportCache get _hType;
							if (isNil "_objValid") then
							{
								_objValid = _hObj call _supportFilter;
								_supportCache set [_hType, _objValid];
							};
						};
					};
					if (_objValid) then
					{
						private _hPar = _x # 3;
						private _parValid = (isNull _hPar) or {_hPar isEqualTo _hObj};
						if (not _parValid) then
						{
							private _pType = typeOf _hPar;
							if (_pType isEqualTo "") then
							{
								_parValid = true;
							} else {
								_parValid = _supportCache get _pType;
								if (isNil "_parValid") then
								{
									_parValid = _hPar call _supportFilter;
									_supportCache set [_pType, _parValid];
								};
							};
						};
						if (_parValid) then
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
									private _objBlocks = isNull _lObj;
									if (not _objBlocks) then
									{
										private _lType = typeOf _lObj;
										if (_lType isEqualTo "") then
										{
											_objBlocks = true;
										} else {
											_objBlocks = _supportCache get _lType;
											if (isNil "_objBlocks") then
											{
												_objBlocks = _lObj call _supportFilter;
												_supportCache set [_lType, _objBlocks];
											};
										};
									};
									if (_objBlocks) then
									{
										private _lPar = _x # 3;
										if ((isNull _lPar) or {_lPar isEqualTo _lObj}) exitWith {_blocked = true;};
										private _pType = typeOf _lPar;
										if (_pType isEqualTo "") exitWith {_blocked = true;};
										private _parBlocks = _supportCache get _pType;
										if (isNil "_parBlocks") then
										{
											_parBlocks = _lPar call _supportFilter;
											_supportCache set [_pType, _parBlocks];
										};
										if (_parBlocks) exitWith {_blocked = true;};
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

	//batch-transform all 8 ASL corners and overhead light position in a single C++ matrixMultiply
	private _worldMat = [_rightUnit, _alignedDir, _finalNormal, _ghost modelToWorldWorld [0, 0, 0]];
	private _transformed = (_state get "cornersLightMat") matrixMultiply _worldMat;
	_state set ["worldMat", _worldMat];
	_state set ["lightPosWorld", _transformed deleteAt 8];
	_state set ["vCorners", _transformed];

	//invalidate per-transform derived caches (rebuilt lazily only if needed)
	_state set ["wCorners", []];
	_state set ["wireDirty", true];
	_state set ["rayArgs", []];
	_state set ["raysChecked", false];
	_state set ["staticCheckDone", false];
	_state set ["waterOverheadDone", false];
	_state set ["ghostTestPts", []];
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
			private _lastWaterIdx = _state get "lastFailWaterIdx";
			if (_lastWaterIdx >= 0) then
			{
				private _wc = _waterCheckCols # _lastWaterIdx;
				if ((lineIntersectsSurfaces [[_wc # 0, _wc # 1, _overheadZ], [_wc # 0, _wc # 1, 0.05], _ghost, _player, true, 1, "GEOM", "FIRE"]) isNotEqualTo []) then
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
					if ((lineIntersectsSurfaces [[_x # 0, _x # 1, _overheadZ], [_x # 0, _x # 1, 0.05], _ghost, _player, true, 1, "GEOM", "FIRE"]) isNotEqualTo []) exitWith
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
							private _objOk = isNull _hObj;
							if (not _objOk) then
							{
								private _hType = typeOf _hObj;
								if (_hType isEqualTo "") then
								{
									_objOk = true;
								} else {
									_objOk = _supportCache get _hType;
									if (isNil "_objOk") then
									{
										_objOk = _hObj call _supportFilter;
										_supportCache set [_hType, _objOk];
									};
								};
							};
							if (_objOk) then
							{
								private _hPar = _x # 3;
								if ((isNull _hPar) or {_hPar isEqualTo _hObj}) exitWith {_hasSupport = true;};
								private _pType = typeOf _hPar;
								if (_pType isEqualTo "") exitWith {_hasSupport = true;};
								private _parOk = _supportCache get _pType;
								if (isNil "_parOk") then
								{
									_parOk = _hPar call _supportFilter;
									_supportCache set [_pType, _parOk];
								};
								if (_parOk) exitWith {_hasSupport = true;};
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

	//check 3 (dynamic, fast broadphase): living units and nearby vehicles overlapping bounding box
	if (_isValid) then
	{
		private _nearby = (_state get "placePosAGL") nearEntities [_state get "nearClasses", _state get "nearSearchRadius"];
		if (_nearby isNotEqualTo []) then
		{
			private _bRadius = _state get "bboxRadius";
			(_state get "bboxPad") params ["_px0", "_px1", "_py0", "_py1", "_pz0", "_pz1"];
			private _otherBboxCache = _state get "otherBboxCache";
			private _ghostTestPts = _state get "ghostTestPts";
			{
				if (isNull _x) then {continue;};
				private _other = _x;
				private _otherWorldPos = getPosWorld _other;
				private _otherType = typeOf _other;
				private _cachedBox = _otherBboxCache get _otherType;
				if (isNil "_cachedBox") then
				{
					(boundingBoxReal [_other, "Geometry"]) params ["_obMin", "_obMax", "_obRadius"];
					private _maxD = _bRadius + _obRadius + 1.0;
					_cachedBox = [
						_maxD * _maxD,
						(_obMin # 0) - 0.25, (_obMax # 0) + 0.25,
						(_obMin # 1) - 0.25, (_obMax # 1) + 0.25,
						(_obMin # 2) - 0.25, (_obMax # 2) + 0.25
					];
					_otherBboxCache set [_otherType, _cachedBox];
				};
				if ((_placePosWorld distanceSqr _otherWorldPos) > (_cachedBox # 0)) then {continue;};

				(_ghost worldToModel (ASLToAGL _otherWorldPos)) params ["_ox", "_oy", "_oz"];
				private _overlaps = (
					(_ox >= _px0) and {_ox <= _px1} and
					{_oy >= _py0} and {_oy <= _py1} and
					{_oz >= _pz0} and {_oz <= _pz1}
				);

				if (not _overlaps) then
				{
					if (_ghostTestPts isEqualTo []) then
					{
						private _wCorners = _state get "wCorners";
						if (_wCorners isEqualTo []) then
						{
							_wCorners = [
								ASLToAGL _v000, ASLToAGL _v100, ASLToAGL _v110, ASLToAGL _v010,
								ASLToAGL _v001, ASLToAGL _v101, ASLToAGL _v111, ASLToAGL _v011
							];
							_state set ["wCorners", _wCorners];
						};
						_ghostTestPts = [
							ASLToAGL _placePosWorld,
							_wCorners # 0, _wCorners # 1, _wCorners # 2, _wCorners # 3,
							_wCorners # 4, _wCorners # 5, _wCorners # 6, _wCorners # 7
						];
						_state set ["ghostTestPts", _ghostTestPts];
					};
					private _ox0p = _cachedBox # 1;
					private _ox1p = _cachedBox # 2;
					private _oy0p = _cachedBox # 3;
					private _oy1p = _cachedBox # 4;
					private _oz0p = _cachedBox # 5;
					private _oz1p = _cachedBox # 6;
					{
						(_other worldToModel _x) params ["_gx", "_gy", "_gz"];
						if (
							(_gx >= _ox0p) and {_gx <= _ox1p} and
							{_gy >= _oy0p} and {_gy <= _oy1p} and
							{_gz >= _oz0p} and {_gz <= _oz1p}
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

	//check 4 (most expensive, runs last): 3D bounding box 18-ray mesh with last-hit-first rejection and 3 Hz stationary cadence
	if (_isValid) then
	{
		if (_forceValidate or {not (_state get "raysChecked")} or {_now >= (_state get "nextRayCheck")}) then
		{
			private _rayArgs = _state get "rayArgs";
			if (_rayArgs isEqualTo []) then
			{
				((_state get "rayPtsMat") matrixMultiply (_state get "worldMat")) params ["_r000", "_r100", "_r110", "_r010", "_mFront", "_mBack", "_mLeft", "_mRight"];
				_rayArgs = [
					[_r000, _r110, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r100, _r010, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_mFront, _mBack, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_mLeft, _mRight, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r000, _v111, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r100, _v011, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r000, _r100, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r100, _r110, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r110, _r010, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r010, _r000, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_v001, _v101, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_v101, _v111, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_v111, _v011, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_v011, _v001, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r000, _v001, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r100, _v101, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r110, _v111, _ghost, objNull, true, 1, "GEOM", "FIRE"],
					[_r010, _v011, _ghost, objNull, true, 1, "GEOM", "FIRE"]
				];
				_state set ["rayArgs", _rayArgs];
			};

			private _lastHitIdx = _state get "lastHitRayIdx";
			if ((_lastHitIdx >= 0) and {(lineIntersectsSurfaces (_rayArgs # _lastHitIdx)) isNotEqualTo []}) then
			{
				_isValid = false;
				_blockReason = "Clipping with terrain or nearby object";
			} else {
				private _newHitIdx = -1;
				{
					if (_forEachIndex isEqualTo _lastHitIdx) then {continue;};
					if ((lineIntersectsSurfaces _x) isNotEqualTo []) exitWith
					{
						_isValid = false;
						_blockReason = "Clipping with terrain or nearby object";
						_newHitIdx = _forEachIndex;
					};
				} forEach _rayArgs;
				_state set ["lastHitRayIdx", _newHitIdx];
			};

			_state set ["raysChecked", true];
			_state set ["raysValid", _isValid];
			_state set ["nextRayCheck", _now + 0.33];
		} else {
			if (not (_state get "raysValid")) then
			{
				_isValid = false;
				_blockReason = "Clipping with terrain or nearby object";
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
