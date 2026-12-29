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
private _hintCtrl = _display displayCtrl 6108;

//check whether client has Picture-in-Picture enabled
private _pipQuality = (getVideoOptions) getOrDefault ["pipQuality", 0];
private _useRTT = _pipQuality > 0;
_display setVariable ["macp_garageUseRTT", _useRTT];

if (not _useRTT) exitWith
{
	_rttCtrl ctrlShow false;
	_staticCtrl ctrlShow true;
	_hintCtrl ctrlSetText " Static preview (enable PiP in Video Settings for 3D preview)";
};

//compute exact pixel aspect ratio of preview viewport to prevent stretching
(ctrlPosition _rttCtrl) params ["_cx", "_cy", "_cw", "_ch"];
private _aspect = 1.6;
if ((_ch > 0) and (pixelW > 0) and (pixelH > 0)) then
{
	_aspect = (_cw / pixelW) / (_ch / pixelH);
};
_display setVariable ["macp_garageRTTAspect", _aspect];

//create local RTT camera positioned above player so lighting and LODs never distance-cull
private _playerASL = getPosASL player;
private _camBaseASL = [_playerASL select 0, _playerASL select 1, (_playerASL select 2) + 800];
private _camBaseAGL = ASLToAGL _camBaseASL;
macp_garagePreviewCam = "camera" camCreate _camBaseAGL;
macp_garagePreviewCam cameraEffect ["Internal", "back", "macpgaragepreview"];
"macpgaragepreview" setPiPEffect [0];
macp_garagePreviewCam camSetFov 0.65;
macp_garagePreviewCam camCommit 0;

//create local lightpoint with exposure-adaptive night intensity so previews stay well-lit without blowing out
macp_garagePreviewLight = "#lightpoint" createVehicleLocal (_camBaseAGL vectorAdd [0, 0, 5]);
macp_garagePreviewLight setPosASL (_camBaseASL vectorAdd [0, 0, 5]);
macp_garagePreviewLight setLightColor [1, 1, 1];
macp_garagePreviewLight setLightAmbient [0.3, 0.32, 0.35];
macp_garagePreviewLight setLightUseFlare false;
macp_garagePreviewLight setLightIR false;
macp_garagePreviewLight setLightDayLight true;
macp_garagePreviewLight setLightAttenuation [15, 1, 0.25, 0.05, 22.5, 37.5];
macp_garagePreviewLight setLightIntensity 0;

//initialize orbit and lighting state
_display setVariable ["macp_garageOrbitYaw", 35];
_display setVariable ["macp_garagePreviewTargetASL", _camBaseASL];
_display setVariable ["macp_garagePreviewTargetAGL", _camBaseAGL];
_display setVariable ["macp_garagePreviewBaseDist", 8];
_display setVariable ["macp_garageNextLightUpdate", 0];
_display setVariable ["macp_garageLastLightIntensity", -1];

_rttCtrl ctrlShow true;
_staticCtrl ctrlShow false;
_rttCtrl ctrlSetText format ["#(argb,512,512,1)r2t(macpgaragepreview,%1)", _aspect];
_hintCtrl ctrlSetText " Live 3D preview";

//per-frame orbit camera update with gentle idle turntable rotation
private _pfhID = [{
	params ["_args", "_handle"];
	_args params ["_display"];

	if ((isNull _display) or {isNil "macp_garagePreviewCam"} or {isNull macp_garagePreviewCam}) exitWith
	{
		[_handle] call CBA_fnc_removePerFrameHandler;
	};

	if ((isNil "macp_garagePreviewVeh") or {isNull macp_garagePreviewVeh}) exitWith {};

	//update yaw
	private _yaw = _display getVariable ["macp_garageOrbitYaw", 35];
	_yaw = (_yaw + (12 * diag_deltaTime)) % 360;
	_display setVariable ["macp_garageOrbitYaw", _yaw];

	private _pitch = 20;
	private _baseDist = _display getVariable ["macp_garagePreviewBaseDist", 8];
	private _targetASL = _display getVariable ["macp_garagePreviewTargetASL", [0, 0, 5000]];
	private _targetAGL = _display getVariable ["macp_garagePreviewTargetAGL", ASLToAGL _targetASL];

	private _dist = _baseDist max 2.2;
	private _camOffset = [
		(sin _yaw) * (cos _pitch) * _dist,
		(cos _yaw) * (cos _pitch) * _dist,
		(sin _pitch) * _dist
	];
	private _camPosAGL = ASLToAGL (_targetASL vectorAdd _camOffset);

	macp_garagePreviewCam camSetPos _camPosAGL;
	macp_garagePreviewCam camSetTarget _targetAGL;
	macp_garagePreviewCam camCommit 0;

	if ((not (isNil "macp_garagePreviewLight")) and {not (isNull macp_garagePreviewLight)}) then
	{
		macp_garagePreviewLight setPosASL (_targetASL vectorAdd [(_camOffset select 0) * 0.6, (_camOffset select 1) * 0.6, (_baseDist * 0.9) max 4]);

		//periodically match fill-light intensity to current camera eye accommodation (aperture^2) and darkness
		private _now = diag_tickTime;
		if (_now >= (_display getVariable ["macp_garageNextLightUpdate", 0])) then
		{
			_display setVariable ["macp_garageNextLightUpdate", _now + 0.25];

			private _nightFactor = ((1 - sunOrMoon) max 0) min 1;
			private _intensity = 0;
			if (_nightFactor > 0.01) then
			{
				private _aperture = (apertureParams) # 0;
				if ((not (finite _aperture)) or {_aperture <= 0}) then {_aperture = 1;};
				_intensity = (((_aperture * _aperture) * 3.5 * _nightFactor) max 0.5) min 100000;
			};

			private _lastIntensity = _display getVariable ["macp_garageLastLightIntensity", -1];
			if (
				(_lastIntensity < 0) or
				{(_intensity isEqualTo 0) isNotEqualTo (_lastIntensity isEqualTo 0)} or
				{(abs (_intensity - _lastIntensity)) > (_lastIntensity * 0.05)}
			) then
			{
				_display setVariable ["macp_garageLastLightIntensity", _intensity];
				macp_garagePreviewLight setLightIntensity _intensity;
			};
		};
	};
}, 0, [_display]] call CBA_fnc_addPerFrameHandler;

_display setVariable ["macp_garagePreviewPFH", _pfhID];
