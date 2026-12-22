/*
	Author: Mallen

	Description:
		recieves updated data delta and applies to local data

	Parameter(s):
		0: HASHMAP - The payload sent by the server
		1: STRING - What type of data has been sent
		2: BOOLEAN - (Optional, default false) Whether the player should recieve a notification when saving data

	Returns:
		None

	Examples:
		[_payload] call macp_core_fnc_recieveUpdatedData;
*/
params [["_recievedPayload", createHashMap, [createHashMap]], ["_style", "CUSTOMVALUES", [""]], ["_notify", false, [false]]];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_recieveUpdatedData ran on server, not client")};

if ((_style in ["FULL", "DELTA"]) and _notify) then {systemChat "MACP - Saving Campaign Data...";};

if (_recievedPayload isEqualTo createHashMap) exitWith
{
	if (_notify) then
	{
		systemChat "MACP - Saved!";
	};
	["macp_recievedUpdatedData", []] call CBA_fnc_localEvent;
};

switch (_style) do {
	case "CUSTOMVALUES":
	{
		{
			macp_customValues set [_x, _y];
		} forEach _recievedPayload;
	};
	case "FULL":
	{
		macp_currentCampaignDataClient = +_recievedPayload;
	};
	case "DELTA":
	{
		{
			private _path = _x;
			private _value = _y;

			private _workingHashmap = macp_currentCampaignDataClient;

			{
				private _pathStep = _x;
				//reached value, lets go
				if (_forEachIndex isEqualTo ((count _path) - 1)) then
				{
					_workingHashmap set [_pathStep, _value];
					if (_value isEqualTo "DELETETHISENTRY") then
					{
						_workingHashmap deleteAt _pathStep;
					};
				} else {
					_workingHashmap = _workingHashmap getOrDefault [_pathStep, createHashMap, true];
				};
			} forEach _path;
		} forEach _recievedPayload;
	};
};

//should data be commited to disk?
if (([] call macp_core_fnc_canSaveCampaignData) and (_style in ["FULL", "DELTA"])) then
{
	private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
	if (_allCampaignData isEqualTo createHashMap) then
	{
		profileNamespace setVariable ["macp_clientAllCampaignData", _allCampaignData];
	};
	private _key = macp_currentCampaignDataClient get "key";
	_allCampaignData set [_key, macp_currentCampaignDataClient];
	saveProfileNamespace;
	if (_notify) then {systemChat "MACP - Saved!";};
} else {
	if ((_style in ["FULL", "DELTA"]) and _notify) then {systemChat "MACP - Saving failed, no premission";};
};

//tell anything waiting on updated data that it has been recieved
["macp_recievedUpdatedData", []] call CBA_fnc_localEvent;
