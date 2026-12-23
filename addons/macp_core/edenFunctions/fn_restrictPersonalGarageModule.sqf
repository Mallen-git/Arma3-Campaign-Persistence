/*
	Author: Mallen

	Description:
		Handles personal garage access locations

	Parameter(s):
		0: MODULE - The module logic

	Returns:
		None

	Examples:
		[_logic] call macp_core_fnc_restrictPersonalGarageModule;
*/
params ["_logic"];

//add the module to the list of areas the player can access their personal garage, if no list exists create one
if (isNil "macp_restrictPersonalGarageAreas") then
{
	macp_restrictPersonalGarageAreas = [];
};

macp_restrictPersonalGarageAreas pushBack _logic;
