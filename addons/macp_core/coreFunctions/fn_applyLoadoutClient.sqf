/*
	Author: Mallen

	Description:
		Applies a loadout locally to a unit and marks it as initialized so server autosaves can safely save it

	Parameter(s):
		0: OBJECT - Unit to apply the loadout to
		1: ARRAY - Loadout array to apply

	Returns:
		None

	Examples:
		[player, _loadout] call macp_core_fnc_applyLoadoutClient;
*/
params [["_unit", objNull, [objNull]], ["_loadout", [], [[]]]];

if (isNull _unit) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_applyLoadoutClient called with null unit")};

if (_loadout isNotEqualTo []) then {_unit setUnitLoadout _loadout;};

_unit setVariable ["macp_initialized", true, true];
