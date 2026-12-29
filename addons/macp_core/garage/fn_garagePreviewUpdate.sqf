/*
	Author: Mallen

	Description:
		Updates the Garage GUI preview viewport to display the selected stored vehicle

	Parameter(s):
		0: DISPLAY - The Garage GUI display
		1: HASHMAP - Serialized vehicle data (empty HashMap clears preview)

	Returns:
		None

	Examples:
		[_display, _vehicleData] call macp_core_fnc_garagePreviewUpdate;
*/
params [["_display", displayNull, [displayNull]], ["_vehicleData", createHashMap, [createHashMap]]];

if (isNull _display) exitWith {};

//delete any previous local preview vehicle
if (not (isNil "macp_garagePreviewVeh")) then
{
	if (not (isNull macp_garagePreviewVeh)) then
	{
		deleteVehicle macp_garagePreviewVeh;
		macp_garagePreviewVeh = objNull;
	};
};

private _rttCtrl = _display displayCtrl 6105;
private _staticCtrl = _display displayCtrl 6106;
private _hintCtrl = _display displayCtrl 6108;

private _useRTT = _display getVariable ["macp_garageUseRTT", false];
private _classname = _vehicleData getOrDefault ["classname", ""];

//clear preview if nothing selected
if (_classname isEqualTo "") exitWith
{
	if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
	{
		macp_garagePreviewLight setLightIntensity 0;
		_display setVariable ["macp_garageLastLightIntensity", 0];
	};
	_rttCtrl ctrlShow false;
	_staticCtrl ctrlShow false;
	_hintCtrl ctrlSetText " Select a vehicle to preview";
};

private _cfg = configFile >> "CfgVehicles" >> _classname;
if (not (isClass _cfg)) exitWith
{
	if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
	{
		macp_garagePreviewLight setLightIntensity 0;
		_display setVariable ["macp_garageLastLightIntensity", 0];
	};
	_rttCtrl ctrlShow false;
	_staticCtrl ctrlShow false;
	_hintCtrl ctrlSetText " Preview unavailable (mod/classname not loaded)";
};

//static fallback mode when PiP is disabled
if (not _useRTT) exitWith
{
	_rttCtrl ctrlShow false;
	_staticCtrl ctrlShow true;

	private _previewImg = getText (_cfg >> "editorPreview");
	if (_previewImg isEqualTo "") then
	{
		_previewImg = getText (_cfg >> "picture");
	};
	_staticCtrl ctrlSetText _previewImg;
	_hintCtrl ctrlSetText " Static preview (enable PiP in Video Settings for 3D preview)";
};

//RTT 3D mode: spawn local vehicle high above player with its exact stored customization and pylons
private _playerASL = getPosASL player;
private _previewPosASL = [_playerASL select 0, _playerASL select 1, (_playerASL select 2) + 800];
private _veh = createVehicleLocal [_classname, [0, 0, 5000], [], 0, "CAN_COLLIDE"];
if (isNull _veh) exitWith
{
	if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
	{
		macp_garagePreviewLight setLightIntensity 0;
		_display setVariable ["macp_garageLastLightIntensity", 0];
	};
	_rttCtrl ctrlShow false;
	_staticCtrl ctrlShow true;
	_staticCtrl ctrlSetText (getText (_cfg >> "editorPreview"));
	_hintCtrl ctrlSetText " Live 3D preview failed, using static preview fallback";
};

_veh setVariable ["BIS_enableRandomization", false];
_veh enableSimulation false;
_veh allowDamage false;
_veh setPosASL _previewPosASL;
_veh setDir 0;

//apply stored animations, textures, materials, and pylons locally (and re-apply next frame after vehicle init)
private _animations = _vehicleData getOrDefault ["animations", []];
private _textures = _vehicleData getOrDefault ["textures", []];
private _materials = _vehicleData getOrDefault ["materials", []];
private _pylons = _vehicleData getOrDefault ["pylons", []];

private _applyLocalPreview = {
	params ["_targetVeh", "_anims", "_texs", "_mats", "_pyls"];
	if (isNull _targetVeh) exitWith {};

	private _animSourcesCfg = configFile >> "CfgVehicles" >> (typeOf _targetVeh) >> "AnimationSources";
	private _flatAnims = [];
	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if ((_animName isNotEqualTo "") and {isClass (_animSourcesCfg >> _animName)} and {(_animPhase isEqualTo 0) or {_animPhase isEqualTo 1}}) then
		{
			_flatAnims pushBack _animName;
			_flatAnims pushBack _animPhase;
		};
	} forEach _anims;

	if (_flatAnims isNotEqualTo []) then
	{
		[_targetVeh, false, _flatAnims, false] call BIS_fnc_initVehicle;
	};

	{
		_x params [["_animName", "", [""]], ["_animPhase", 0, [0]]];
		if (_animName isNotEqualTo "") then
		{
			_targetVeh animateSource [_animName, _animPhase, true];
		};
	} forEach _anims;

	{
		if (_x isNotEqualTo "") then
		{
			_targetVeh setObjectTexture [_forEachIndex, _x];
		};
	} forEach _texs;

	{
		if (_x isNotEqualTo "") then
		{
			_targetVeh setObjectMaterial [_forEachIndex, _x];
		};
	} forEach _mats;

	{
		_x params [["_pylonIndex", 1, [0]], ["_turretPath", [], [[]]], ["_magName", "", [""]]];
		_targetVeh setPylonLoadout [_pylonIndex, _magName, true, _turretPath];
	} forEach _pyls;
};

[_veh, _animations, _textures, _materials, _pylons] call _applyLocalPreview;
[{
	_this call (_this select 5);
}, [_veh, _animations, _textures, _materials, _pylons, _applyLocalPreview], 0.1] call CBA_fnc_waitAndExecute;

macp_garagePreviewVeh = _veh;

//compute camera framing from real bounding box so any vehicle (drone to transport aircraft) fits cleanly
(boundingBoxReal [_veh, "Geometry"]) params ["_bMin", "_bMax", "_bRadius"];
private _centerOffset = [
	((_bMin select 0) + (_bMax select 0)) * 0.5,
	((_bMin select 1) + (_bMax select 1)) * 0.5,
	((_bMin select 2) + (_bMax select 2)) * 0.5
];
private _targetASL = _veh modelToWorldWorld _centerOffset;
private _targetAGL = ASLToAGL _targetASL;
private _baseDist = (_bRadius * 1.45) max 3.5;

_display setVariable ["macp_garagePreviewTargetASL", _targetASL];
_display setVariable ["macp_garagePreviewTargetAGL", _targetAGL];
_display setVariable ["macp_garagePreviewBaseDist", _baseDist];

//adjust light attenuation range for vehicle size and force immediate intensity refresh
if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
{
	private _attenStart = (_bRadius * 3) max 12;
	private _attenHardStart = _attenStart * 1.5;
	private _attenHardEnd = _attenStart * 2.5;
	macp_garagePreviewLight setLightAttenuation [_attenStart, 1, 0.25, 0.05, _attenHardStart, _attenHardEnd];
	_display setVariable ["macp_garageNextLightUpdate", 0];
	_display setVariable ["macp_garageLastLightIntensity", -1];
};

private _aspect = _display getVariable ["macp_garageRTTAspect", 1.6];
_staticCtrl ctrlShow false;
_rttCtrl ctrlShow true;
_rttCtrl ctrlSetText format ["#(argb,512,512,1)r2t(macpgaragepreview,%1)", _aspect];
_hintCtrl ctrlSetText " Live 3D preview";
