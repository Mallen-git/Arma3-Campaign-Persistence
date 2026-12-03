/*
	Author: Mallen

	Description:
		Upgrades campaign data of version 1.3.0 to 1.4.0

	Parameter(s):
		0: HASHMAP - Hashmap of campaign data

	Returns:
		None

	Examples:
		[_hashmap] call macp_core_fnc_upgrade130To140;
*/
params[["_saveFile", createHashMap, [createHashMap]]];

//set new version and the following for root items
_saveFile set ["ver", [1,4,0]];
_saveFile set ["sharedVault", [[],[],[],[]]];
