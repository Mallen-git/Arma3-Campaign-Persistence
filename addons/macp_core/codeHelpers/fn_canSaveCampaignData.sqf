/*
	Author: Mallen

	Description:
		Checks whether player is allowed to save campaign data to profileNameSpace

	Parameter(s):
		0: STRING - (Optional, default none) UID of player requesting

	Returns:
		Boolean

	Examples:
		[_UID] call macp_core_fnc_canSaveCampaignData;
*/
params [["_uidToCheck", "NONEFOUND", [""]]];
private _saveValue = false;

//depending on CBA settings choice either save or dont save
if (isServer) then
{
	//no UID? can't save to that mate
	if (_uidToCheck isEqualTo "NONEFOUND") exitWith { _saveValue = hasInterface; };

	private _requestedUIDUnit = _uidToCheck call BIS_fnc_getUnitByUID;

	if (isNull _requestedUIDUnit) exitWith {};

	if (hasInterface and (_requestedUIDUnit isEqualTo player)) exitWith { _saveValue = true; };

	switch (macp_saveChoice) do
	{
		//only admin
		case 1: {_saveValue = ((admin (owner _requestedUIDUnit)) > 0);};

		//admin and UIDs
		case 2: {
			_saveValue = ((admin (owner _requestedUIDUnit)) > 0);
			if ([macp_saveUIDs] call macp_core_fnc_validUIDArray) then
			{
				private _array = parseSimpleArray macp_saveUIDs;
				if ((_uidToCheck) in _array) then
				{
					_saveValue = true;
				};
			};
		};

		//Everyone
		case 3: {_saveValue = true;};

		//also only admin
		default {_saveValue = ((admin (owner _requestedUIDUnit)) > 0);};
	};
} else {
	switch (macp_saveChoice) do
	{
		//only admin
		case 1: {_saveValue = ((call BIS_fnc_admin) > 0);};

		//admin and UIDs
		case 2: {
			_saveValue = ((call BIS_fnc_admin) > 0);
			if ([macp_saveUIDs] call macp_core_fnc_validUIDArray) then
			{
				private _array = parseSimpleArray macp_saveUIDs;
				if ((getPlayerUID player) in _array) then
				{
					_saveValue = true;
				};
			};
		};

		//Everyone
		case 3: {_saveValue = true;};

		//also only admin
		default {_saveValue = ((call BIS_fnc_admin) > 0);};
	};
};

_saveValue;
