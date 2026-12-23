/*
	Author: Mallen

	Description:
		Handles shared garage access locations

	Parameter(s):
		0: MODULE - The module logic

	Returns:
		None

	Examples:
		[_logic] call macp_core_fnc_restrictSharedGarageModule;
*/
params ["_logic"];

//add the module to the list of areas the player can access the shared garage, if no list exists create one
if (isNil "macp_restrictSharedGarageAreas") then
{
	macp_restrictSharedGarageAreas = [];
};

macp_restrictSharedGarageAreas pushBack _logic;
