/*
	Author: Mallen

	Description:
		Cleans up the Garage GUI preview camera, local preview vehicle, lighting, and per-frame handler

	Parameter(s):
		0: DISPLAY - (Optional) The Garage GUI display

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_garagePreviewDestroy;
*/
params [["_display", displayNull, [displayNull]]];

if (not (isNull _display)) then
{
	private _pfhID = _display getVariable ["macp_garagePreviewPFH", -1];
	if (_pfhID isNotEqualTo -1) then
	{
		[_pfhID] call CBA_fnc_removePerFrameHandler;
		_display setVariable ["macp_garagePreviewPFH", -1];
	};
};

if (not (isNil "macp_garagePreviewVeh")) then
{
	if (not (isNull macp_garagePreviewVeh)) then
	{
		deleteVehicle macp_garagePreviewVeh;
	};
};
macp_garagePreviewVeh = nil;

if (not (isNil "macp_garagePreviewLight")) then
{
	if (not (isNull macp_garagePreviewLight)) then
	{
		deleteVehicle macp_garagePreviewLight;
	};
};
macp_garagePreviewLight = nil;

if (not (isNil "macp_garagePreviewCam")) then
{
	if (not (isNull macp_garagePreviewCam)) then
	{
		macp_garagePreviewCam cameraEffect ["terminate", "back", "macpgaragepreview"];
		camDestroy macp_garagePreviewCam;
	};
};
macp_garagePreviewCam = nil;
