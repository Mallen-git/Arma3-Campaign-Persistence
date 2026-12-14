/*
	Author: Mallen

	Description:
		Provides the unit requested the default loadout based on the servers knowledge

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultLoadout;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultLoadout ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default loadout with no supplied UID")};

//get default kit
private _defaultKit = macp_currentCampaignDataServer get "defaultKit";

//get players profile
private _playerProfile = macp_currentCampaignDataServer get "players" get _requestedUID;
_playerProfile set ["currentInventory", _defaultKit];

saveProfileNamespace;
