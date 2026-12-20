/*
	Author: Mallen

	Description:
		Server has been asked for the shared vault, if its available give it to them

	Parameter(s):
		0: OBJECT - Container the player has asked to access from

	Returns:
		None

	Examples:
		[_vault] call macp_core_fnc_serverBeenAskedForSharedVault;
*/
params [["_requestingVault", objNull, [objNull]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_serverBeenAskedForSharedVault ran on client, not server")};

//need a vault to work with
if (isNull _requestingVault) exitWith {diag_log (text "MACP - ERROR: Requested shared vault access with no supplied vault to loan to")};

//get vault to move, if none found just exit
private _vault = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];
if (isNull _vault) exitWith {};

private _currentlyLoanedTo = _vault getVariable ["macp_currentlyLoanedTo", objNull];
if (!isNull _currentlyLoanedTo) exitWith {};

private _playerList = _vault getVariable ["macp_requestingPlayers", []];
if (_playerList isNotEqualTo []) exitWith {};

//grab the vault from storage and attach it to player
_vault enableSimulationGlobal true;
_vault setVehiclePosition [getPos _requestingVault, [], 0, "CAN_COLLIDE"];
_vault attachTo [_requestingVault];

_vault setVariable ["macp_currentlyLoanedTo", _requestingVault, true];

//setup player watching to make sure that vault is returned when no-one wants it anymore
[{
	[{
		private _handle = _this select 1;

		private _vault = missionNamespace getVariable "macp_sharedVaultInventory";

		//get the players requesting the vault and sanity check none of them are invalid
		private _playerList = _vault getVariable ["macp_requestingPlayers", []];
		private _itemsToRemove = [];
		{
			private _unit = _x call BIS_fnc_getUnitByUID;
			if (isNull _unit) then
			{
				_itemsToRemove pushBack _x;
				continue;
			};

			//if more than 30m away they cannot have the vault still open
			if ((_unit distance _vault) > 30) then
			{
				_itemsToRemove pushBack _x;
				continue;
			};

			if (not (alive _unit)) then
			{
				_itemsToRemove pushBack _x;
				continue;
			};
		} forEach _playerList;

		//clean up player list
		_playerList = _playerList - _itemsToRemove;
		_vault setVariable ["macp_requestingPlayers", _playerList, true];

		//if the list is empty we can put the vault back into storage
		if (_playerList isEqualTo []) then
		{
			[] call macp_core_fnc_saveSharedVault;
			detach _vault;
			_vault enableSimulationGlobal false;
			_vault setVehiclePosition [[10,0,0], [], 0, "CAN_COLLIDE"];
			_vault setVariable ["macp_currentlyLoanedTo", objNull, true];
			[_handle] call CBA_fnc_removePerFrameHandler;
		};
	}, 1] call CBA_fnc_addPerFrameHandler;
}, [], 5] call CBA_fnc_waitAndExecute;
