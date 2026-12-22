/*
	Author: Mallen

	Description:
		Handles what happens when the Save & Sync button is pressed

	Parameter(s):
		None

	Returns:
		None

	Examples:
		call macp_core_fnc_buttonSaveAndSyncPressed;
*/

//if not on the server run on the server
if (not isServer) exitWith {[] remoteExec ["macp_core_fnc_buttonSaveAndSyncPressed", 2];};

call macp_core_fnc_saveAllKits;
{
	if ([getPlayerUID _x] call macp_core_fnc_canSaveCampaignData) then
	{
		[{
			params ["_player"];
			[getPlayerUID _player, "SAVER", true] call macp_core_fnc_sendUpdatedData;
		}, [_x], _forEachIndex * 0.1] call CBA_fnc_waitAndExecute;
	};
} forEach allPlayers;
