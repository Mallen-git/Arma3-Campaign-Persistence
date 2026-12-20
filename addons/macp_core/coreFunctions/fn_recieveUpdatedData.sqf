/*
	Author: Mallen

	Description:
		recieves updated data delta and applies to local data

	Parameter(s):
		0: HASHMAP - A hashmap comprising of the path to a value, and what it shoulld be changed to

	Returns:
		None

	Examples:
		[_payload] call macp_core_fnc_recieveUpdatedData;
*/
params [["_recievedPayload", createHashMap, [createHashMap]], ["_level", "PLAYER", [""]], ["_style", "CUSTOMVALUES", [""]]];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_recieveUpdatedData ran on server, not client")};

if (_recievedPayload isEqualTo createHashMap) exitWith {["macp_recievedUpdatedData", []] call CBA_fnc_localEvent;};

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
if (([] call macp_core_fnc_canSaveCampaignData) and (_level isEqualTo "SAVER")) then
{
	private _allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
	if (_allCampaignData isEqualTo createHashMap) then
	{
		profileNamespace setVariable ["macp_clientAllCampaignData", _allCampaignData];
	};
	private _key = macp_currentCampaignDataClient get "key";
	_allCampaignData set [_key, macp_currentCampaignDataClient];
	saveProfileNamespace;
};

//tell anything waiting on updated data that it has been recieved
["macp_recievedUpdatedData", []] call CBA_fnc_localEvent;
