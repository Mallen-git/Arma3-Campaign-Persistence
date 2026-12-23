/*
	Author: Mallen

	Description:
		Initializes the Garage GUI preview viewport (live 3D RTT camera if PiP is enabled, or static fallback)

	Parameter(s):
		0: DISPLAY - The Garage GUI display

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_garagePreviewCreate;
*/
params [["_display", displayNull, [displayNull]]];

if (isNull _display) exitWith {};

//destroy any leftover preview resources first
[_display] call macp_core_fnc_garagePreviewDestroy;

private _rttCtrl = _display displayCtrl 6105;
private _staticCtrl = _display displayCtrl 6106;
private _overlayCtrl = _display displayCtrl 6107;
private _hintCtrl = _display displayCtrl 6108;

//check whether client has Picture-in-Picture enabled
private _pipQuality = (getVideoOptions) getOrDefault ["pipQuality", 0];
private _useRTT = _pipQuality > 0;
_display setVariable ["macp_garageUseRTT", _useRTT];

if (not _useRTT) exitWith
{
	_rttCtrl ctrlShow false;
	_overlayCtrl ctrlShow false;
	_staticCtrl ctrlShow true;
	_hintCtrl ctrlSetText " Static preview (enable PiP in Video Settings for 3D preview)";
};

//compute exact pixel aspect ratio of preview viewport to prevent stretching
(ctrlPosition _rttCtrl) params ["_cx", "_cy", "_cw", "_ch"];
private _aspect = 1.6;
if ((_ch > 0) and {pixelW > 0} and {pixelH > 0}) then
{
	_aspect = (_cw / pixelW) / (_ch / pixelH);
};
_display setVariable ["macp_garageRTTAspect", _aspect];

//create local RTT camera positioned above player so lighting and LODs never distance-cull
private _playerASL = getPosASL player;
private _camBaseAGL = ASLToAGL [_playerASL select 0, _playerASL select 1, (_playerASL select 2) + 800];
macp_garagePreviewCam = "camera" camCreate _camBaseAGL;
macp_garagePreviewCam cameraEffect ["Internal", "back", "macpgaragepreview"];
macp_garagePreviewCam camSetFov 0.65;
macp_garagePreviewCam camCommit 0;

//create local lightpoint so previews remain visible even during night missions
macp_garagePreviewLight = "#lightpoint" createVehicleLocal (_camBaseAGL vectorAdd [0, 0, 5]);
macp_garagePreviewLight setLightColor [1, 1, 1];
macp_garagePreviewLight setLightUseFlare false;
macp_garagePreviewLight setLightDayLight false;
if (sunOrMoon > 0.45) then
{
	macp_garagePreviewLight setLightAmbient [0.35, 0.35, 0.35];
	macp_garagePreviewLight setLightBrightness 0.5;
} else {
	macp_garagePreviewLight setLightAmbient [0.9, 0.92, 1.0];
	macp_garagePreviewLight setLightBrightness 3.0;
};

//initialize orbit state
_display setVariable ["macp_garageOrbitYaw", 35];
_display setVariable ["macp_garageOrbitPitch", 20];
_display setVariable ["macp_garageOrbitZoom", 1.0];
_display setVariable ["macp_garageOrbitDragging", false];
_display setVariable ["macp_garageOrbitLastMouse", [0, 0]];
_display setVariable ["macp_garagePreviewTargetAGL", [0, 0, 5000]];
_display setVariable ["macp_garagePreviewBaseDist", 8];

_rttCtrl ctrlShow true;
_overlayCtrl ctrlShow true;
_staticCtrl ctrlShow false;
_rttCtrl ctrlSetText format ["#(argb,512,512,1)r2t(macpgaragepreview,%1)", _aspect];
_hintCtrl ctrlSetText " Drag to rotate  |  Scroll to zoom";

//interactive drag-to-orbit and scroll-to-zoom handlers
_overlayCtrl ctrlAddEventHandler ["MouseButtonDown", {
	params ["_control", "_button", "_xPos", "_yPos"];
	if (_button isNotEqualTo 0) exitWith {};
	private _display = ctrlParent _control;
	_display setVariable ["macp_garageOrbitDragging", true];
	_display setVariable ["macp_garageOrbitLastMouse", [_xPos, _yPos]];
}];

_overlayCtrl ctrlAddEventHandler ["MouseButtonUp", {
	params ["_control", "_button"];
	if (_button isNotEqualTo 0) exitWith {};
	private _display = ctrlParent _control;
	_display setVariable ["macp_garageOrbitDragging", false];
}];

//also stop dragging if mouse button is released outside the preview box
_display displayAddEventHandler ["MouseButtonUp", {
	params ["_display", "_button"];
	if (_button isNotEqualTo 0) exitWith {};
	_display setVariable ["macp_garageOrbitDragging", false];
}];

_overlayCtrl ctrlAddEventHandler ["MouseMoving", {
	params ["_control", "_xPos", "_yPos"];
	private _display = ctrlParent _control;
	if (not (_display getVariable ["macp_garageOrbitDragging", false])) exitWith {};

	(_display getVariable ["macp_garageOrbitLastMouse", [_xPos, _yPos]]) params ["_lastX", "_lastY"];
	private _dx = _xPos - _lastX;
	private _dy = _yPos - _lastY;
	_display setVariable ["macp_garageOrbitLastMouse", [_xPos, _yPos]];

	private _yaw = ((_display getVariable ["macp_garageOrbitYaw", 35]) + (_dx * 320)) % 360;
	private _pitch = (((_display getVariable ["macp_garageOrbitPitch", 20]) + (_dy * 200)) max 5) min 75;
	_display setVariable ["macp_garageOrbitYaw", _yaw];
	_display setVariable ["macp_garageOrbitPitch", _pitch];
}];

_overlayCtrl ctrlAddEventHandler ["MouseZChanged", {
	params ["_control", "_scroll"];
	private _display = ctrlParent _control;
	private _zoom = _display getVariable ["macp_garageOrbitZoom", 1.0];
	_zoom = ((_zoom - (_scroll * 0.1)) max 0.55) min 2.2;
	_display setVariable ["macp_garageOrbitZoom", _zoom];
}];

//per-frame orbit camera update with gentle idle turntable rotation
private _pfhID = [{
	params ["_args", "_handle"];
	_args params ["_display"];

	if ((isNull _display) or {isNil "macp_garagePreviewCam"} or {isNull macp_garagePreviewCam}) exitWith
	{
		[_handle] call CBA_fnc_removePerFrameHandler;
	};

	if ((isNil "macp_garagePreviewVeh") or {isNull macp_garagePreviewVeh}) exitWith {};

	private _dragging = _display getVariable ["macp_garageOrbitDragging", false];
	private _yaw = _display getVariable ["macp_garageOrbitYaw", 35];
	if (not _dragging) then
	{
		_yaw = (_yaw + (12 * diag_deltaTime)) % 360;
		_display setVariable ["macp_garageOrbitYaw", _yaw];
	};

	private _pitch = _display getVariable ["macp_garageOrbitPitch", 20];
	private _zoom = _display getVariable ["macp_garageOrbitZoom", 1.0];
	private _baseDist = _display getVariable ["macp_garagePreviewBaseDist", 8];
	private _targetAGL = _display getVariable ["macp_garagePreviewTargetAGL", [0, 0, 5000]];

	private _dist = (_baseDist * _zoom) max 2.2;
	private _camOffset = [
		(sin _yaw) * (cos _pitch) * _dist,
		(cos _yaw) * (cos _pitch) * _dist,
		(sin _pitch) * _dist
	];
	private _camPosAGL = _targetAGL vectorAdd _camOffset;

	macp_garagePreviewCam camSetPos _camPosAGL;
	macp_garagePreviewCam camSetTarget _targetAGL;
	macp_garagePreviewCam camCommit 0;

	if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
	{
		macp_garagePreviewLight setPos (_targetAGL vectorAdd [(_camOffset select 0) * 0.6, (_camOffset select 1) * 0.6, (_baseDist * 0.9) max 4]);
	};
}, 0, [_display]] call CBA_fnc_addPerFrameHandler;

_display setVariable ["macp_garagePreviewPFH", _pfhID];
