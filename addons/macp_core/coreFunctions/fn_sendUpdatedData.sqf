/*
	Author: Mallen

	Description:
		Sends the requesting remotexec the latest campaign data

	Parameter(s):
		0: STRING - UID of player we're sending data to
		1: STRING - (Optional, default "PLAYER") what level of data is sent, PLAYER is only custom values, SAVER is everything
		2: BOOLEAN - (Optional, default false) Whether the player should recieve a notification when saving data

	Returns:
		None

	Examples:
		["12345678"] call macp_core_fnc_sendUpdatedData;
*/
params [["_requestingUID", "NOTSUPPLIED", [""]], ["_level", "PLAYER", [""]], ["_notify", false, [false]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_sendUpdatedData ran on client, not server")};

if (_requestingUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_sendUpdatedData was called with no UID requesting it")};


private _target = _requestingUID call BIS_fnc_getUnitByUID;
if ((isNull _target) and isRemoteExecuted) then
{
	_target = remoteExecutedOwner;
};

if ((_target isEqualTo objNull) or (_target isEqualTo 0)) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_sendUpdatedData was called with no target to send to")};

private _payload = createHashMap;
private _style = "CUSTOMVALUES";
private _issue = false;

switch (_level) do
{
	//players only need to know about their custom values
	case "PLAYER": {
		//simply send the values of each of the custom values assigned to the player, its small so should be easy on the network
		private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
		if (not (_requestingUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested updated data for UID with no player profile"); _issue = true;};

		private _customValues = _allPlayerProfiles get _requestingUID get "customValues";

		{
			private _key = _x;

			private _displayFormatChecker = _y getOrDefault ["displayFormat", "NONEFOUND"];
			if (_displayFormatChecker isEqualTo "NONEFOUND") then {continue;};

			private _value = _y get "value";

			_payload set [_key, _value];
		} forEach _customValues;
	};

	//anyone wanting to save the data
	case "SAVER": {
		if (_requestingUID in macp_personalSyncs) then
		{
			_style = "DELTA";
			_payload = macp_personalSyncs get _requestingUID;
		} else {
			_style = "FULL";
			_payload = +macp_currentCampaignDataServer;
		};
		macp_personalSyncs set [_requestingUID, createHashMap];
	};
};

if (not _issue) then
{
	[_payload, _style, _notify] remoteExec ["macp_core_fnc_recieveUpdatedData", _target];
};
