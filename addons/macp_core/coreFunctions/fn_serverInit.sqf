/*
	Author: Mallen

	Description:
		Starts up server services etc as needed

	Parameter(s):
		0: MODULE - The module containing the raw campaign data

	Returns:
		None

	Examples:
		[_module] call macp_core_fnc_serverInit;
*/
params [
	["_logic", objNull, [objNull]]
];

//only run on server
if (not isServer) exitWith {};

//get all campaign data saved on server
private _allCampaignData = profileNamespace getVariable ["macp_serverAllCampaignData", createHashMap];

if (_allCampaignData isEqualTo createHashMap) then
{
	profileNamespace setVariable ["macp_serverAllCampaignData", _allCampaignData];
};

//get the raw campaign data assigned to variable
private _rawCampaignData = _logic getVariable ["macp_campaignData", "NOCAMPAIGNSFOUNDRIP"];

//if no campaign data found throw error and tell clients not to continue init
if (_rawCampaignData isEqualTo "NOCAMPAIGNSFOUNDRIP") exitWith {diag_log (text "MACP - ERROR: No raw campaign data found, persistance is not active");};

//upgrade save if needed, if upgrade failed abort
[_rawCampaignData] call macp_core_fnc_checkAndUpgradeSave;
private _currentSaveFileVersion = [1,4,0];
private _campaignVersion = _rawCampaignData get "ver";
if (_currentSaveFileVersion isNotEqualTo _campaignVersion) exitWith {diag_log (text "MACP - ERROR: Raw campaign data cannot be updated to latest save version, persistance is not active");};

macp_currentCampaignDataServer = _rawCampaignData;
macp_syncOriginalData = +_rawCampaignData;
macp_syncFullDelta = createHashMap;
macp_personalSyncs = createHashMap;

[_logic] remoteExec ["macp_core_fnc_clientInit", 0, true];

//check if we have the current key already saved on the server
private _key = macp_currentCampaignDataServer get "key";
private _autosavedCampaignData = _allCampaignData getOrDefault [_key, macp_currentCampaignDataServer];

//if it is, save it as a backup incase data was lost on client and this is a recovery effort
if (_autosavedCampaignData isNotEqualTo macp_currentCampaignDataServer) then
{
	_allCampaignData set [(_key + ".backup"), _autosavedCampaignData];
};

_allCampaignData set [_key, macp_currentCampaignDataServer];

macp_personalVaultLists = createHashMap;
missionNamespace setVariable ["macp_sharedVaultInventory", objNull, true];
[] call macp_core_fnc_initSharedVault;

//when mission is ended make sure all data is saved and distributed to clients
addMissionEventHandler ["Ended", {
	[true] call macp_core_fnc_saveAllKits;
	{
		if ([getPlayerUID _x] call macp_core_fnc_canSaveCampaignData) then
		{
			[getPlayerUID _x, "SAVER"] call macp_core_fnc_sendUpdatedData;
		};
	} forEach allPlayers;
}];

//when a player disconnects create a snapshot of their loadout
addMissionEventHandler ["HandleDisconnect", {
	params ["_unit", "_id", "_uid", "_name"];
	private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
	if (not (_uid in _allPlayerProfiles)) exitWith {false;};
	if (_uid in macp_personalSyncs) then {macp_personalSyncs deleteAt _uid};
	[_uid, _unit] call macp_core_fnc_saveToCurrentInventory;
	[_uid, "DISCONNECT", _unit] call macp_core_fnc_saveToPreviousInventorys;
	false;
}];

//autosave after 5 seconds of grace at mission start (so we dont accidentally save the editor kit)
[{
	[{
		[false] call macp_core_fnc_saveAllKits;
	}, macp_autoSaveTime] call CBA_fnc_addPerFrameHandler;
}, [], 4.2649] call CBA_fnc_waitAndExecute;

//if player is server then autosave isnt needed, simply link the data correctly and go from there
if (hasInterface) then
{
	_allCampaignData = profileNamespace getVariable ["macp_clientAllCampaignData", createHashMap];
	if (_allCampaignData isEqualTo createHashMap) then
	{
		profileNamespace setVariable ["macp_clientAllCampaignData", _allCampaignData];
	};
	_allCampaignData set [_key, macp_currentCampaignDataServer];
	saveProfileNamespace;
};

//when an admin logs in or logs out tell them to either show or hide the admin menu
addMissionEventHandler ["OnUserAdminStateChanged", {
	params ["_networkId", "_loggedIn", "_votedIn"];
	private _userInfo = getUserInfo _networkId;
	if (_userInfo isEqualTo []) exitWith {};
	private _machineNetworkID = _userInfo select 1;
	if (_loggedIn or _votedIn) then
	{
		[] remoteExec ["macp_core_fnc_showAdminMenu", _machineNetworkID];
	} else {
		[] remoteExec ["macp_core_fnc_hideAdminMenu", _machineNetworkID];
	};
}];

