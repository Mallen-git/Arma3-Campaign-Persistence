/*
	Author: Mallen

	Description:
		Sends the requesting remotexec the latest campaign data

	Parameter(s):
		None

	Returns:
		None

	Examples:
		[] call macp_core_fnc_askForUpdatedData;
*/

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_askForUpdatedData ran on client, not server")};

if (not isRemoteExecuted) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_askForUpdatedData was not remote executed, what is the point?")};

[[macp_currentCampaignDataServer], macp_core_fnc_recieveUpdatedData] remoteExec ["call", remoteExecutedOwner];
