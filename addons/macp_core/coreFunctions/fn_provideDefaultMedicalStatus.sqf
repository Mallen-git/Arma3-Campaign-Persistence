/*
	Author: Mallen

	Description:
		Resets the player's saved medical status to healthy defaults on the server

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_provideDefaultMedicalStatus;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_provideDefaultMedicalStatus ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested default medical status with no supplied UID")};

private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested default medical status for UID with no player profile")};

//reset medical status to healthy default in data
private _defaultMedicalStatus = "{""ace_medical_openwounds"": {}, ""ace_medical_bloodpressure"": [80, 120], ""ace_medical_ivbags"": null, ""ace_medical_inpain"": false, ""ace_medical_medications"": [], ""ace_medical_tourniquets"": [0, 0, 0, 0, 0, 0], ""ace_medical_heartrate"": 80, ""ace_medical_pain"": 0, ""ace_medical_bloodvolume"": 6, ""ace_medical_stitchedwounds"": {}, ""ace_medical_fractures"": [0, 0, 0, 0, 0, 0], ""ace_medical_triagelevel"": 0, ""ace_medical_bodypartdamage"": [0, 0, 0, 0, 0, 0], ""ace_medical_hemorrhage"": 0, ""ace_medical_occludedmedications"": null, ""ace_medical_triagecard"": [], ""ace_medical_bandagedwounds"": {}, ""ace_medical_peripheralresistance"": 100, ""ace_medical_painsuppress"": 0, ""ace_medical_statemachinestate"": ""Default""}";
[["players", _requestedUID, "medicalStatus"], _defaultMedicalStatus] call macp_core_fnc_recordDataChange;

