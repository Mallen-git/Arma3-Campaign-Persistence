/*
	Author: Mallen

	Description:
		client tries to access the shared vault, if it can't it will ask the server to give it the vault

	Parameter(s):
		0: OBJECT - Container the player has asked to access from

	Returns:
		None

	Examples:
		[_vault] call macp_core_fnc_clientWantsSharedVault;
*/
params [["_requestingVault", objNull, [objNull]]];

//always on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_clientWantsSharedVault ran on server, not client")};

//need requesting vault to tie inventory to
if (isNull _requestingVault) exitWith {diag_log (text "MACP - ERROR: Requested access to shared vault but was called from no object")};

//get the vault inventory
private _vaultInventory = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];
if (isNull _vaultInventory) exitWith {diag_log (text "MACP - ERROR: Requested access to shared vault but the vault inventory doesn't exist")};

private _currentlyLoanedTo = _vaultInventory getVariable ["macp_currentlyLoanedTo", objNull];

private _openVault = {
	[
		{
			!isNull findDisplay 602;
		},
		{
			(findDisplay 602) closeDisplay 2;
			private _vaultInventory = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];

			if (isNull _vaultInventory) exitWith {};
			if ((player distance _vaultInventory) > 20) exitWith {};

			player action ["Gear", _vaultInventory];

			private _playerList = _vaultInventory getVariable ["macp_requestingPlayers", []];
			_playerList pushBack (getPlayerUID player);
			_vaultInventory setVariable ["macp_requestingPlayers", _playerList, true];
			[{
				[{
					!isNull findDisplay 602;
				}, {
					player addEventHandler ["InventoryClosed", {
						private _vaultInventory = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];

						if (isNull _vaultInventory) exitWith {};

						private _playerList = _vaultInventory getVariable ["macp_requestingPlayers", []];
						_playerList = _playerList - [(getPlayerUID player)];
						_vaultInventory setVariable ["macp_requestingPlayers", _playerList, true];
						player removeEventHandler [_thisEvent, _thisEventHandler];
					}];
				}, [], 5, {
					private _vaultInventory = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];

					if (isNull _vaultInventory) exitWith {};

					private _playerList = _vaultInventory getVariable ["macp_requestingPlayers", []];
					_playerList = _playerList - [(getPlayerUID player)];
					_vaultInventory setVariable ["macp_requestingPlayers", _playerList, true];
				}] call CBA_fnc_waitUntilAndExecute;
			}, [], 0.01] call CBA_fnc_waitAndExecute;

		},
		[],
		5
	] call CBA_fnc_waitUntilAndExecute;
};

if (_currentlyLoanedTo isEqualTo _requestingVault) exitWith
{
	[] call _openVault;
};

private _playerList = _vaultInventory getVariable ["macp_requestingPlayers", []];


//check if vault is already being requested by other players
if (count _playerList isNotEqualTo 0) exitWith
{
	hint "The shared vault is already open at another location, please wait until everyone at that location has closed the vault to access it";
	[{
		!isNull findDisplay 602;
	}, {
		(findDisplay 602) closeDisplay 2;
	}, [], 5] call CBA_fnc_waitUntilAndExecute;
};

//in theory can request vault, lets ask server to please send it over as we wait for it to open
[_requestingVault] remoteExec ["macp_core_fnc_serverBeenAskedForSharedVault", 2];
[] call _openVault;
