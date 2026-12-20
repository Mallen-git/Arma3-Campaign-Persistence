/*
	Author: Mallen

	Description:
		Creates personal vault for future use by player if required

	Parameter(s):
		0: STRING - UID of player requesting

	Returns:
		None

	Examples:
		["123456789"] call macp_core_fnc_initPersonalVault;
*/
params [["_requestedUID", "NOTSUPPLIED", [""]]];

//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_initPersonalVault ran on client, not server")};

//need a UID to work with
if (_requestedUID isEqualTo "NOTSUPPLIED") exitWith {diag_log (text "MACP - ERROR: Requested personal vault init with no supplied UID")};

//check if vault has already been created, if yes then exit
private _existingVault = macp_personalVaultLists getOrDefault [_requestedUID, objNull];
if (not isNull _existingVault) exitWith {};

//if player has no profile leave
private _allPlayerProfiles = macp_currentCampaignDataServer get "players";
if (not (_requestedUID in _allPlayerProfiles)) exitWith {diag_log (text "MACP - ERROR: Requested personal vault init for player without a profile")};

//get players profile
private _personalVault = _allPlayerProfiles get _requestedUID get "personalVault";

//get item types in the vault
_personalVault params ["_containers", "_weapons", "_mags", "_items"];

//create the actual vault, hide it, and put it in storage
private _vault = createVehicle ["macp_largeInventoryObject", [10,0,0], [], 0, "CAN_COLLIDE"];
_vault hideObjectGlobal true;
_vault allowDamage false;

//fill vault with containers
{
	private _container = _x select 0;
	//adds backpack if backpack (CfgVehicles), otherwise adds as item (CfgWeapons)
	if (isClass (configFile >> "CfgVehicles" >> _container)) then
	{
		_vault addBackpackCargoGlobal [_container, 1];
	} else {
		_vault addItemCargoGlobal [_container, 1];
	};
} forEach _containers;

//get every container just added to vault
private _containerObjects = everyContainer _vault;
private _remainingContainers = +_containers;

{
	private _classname = _x select 0;
	private _containerObject = _x select 1;

	//clear the container
	clearItemCargoGlobal _containerObject;
	clearMagazineCargoGlobal _containerObject;
	clearWeaponCargoGlobal _containerObject;

	//match the container object to its saved inventory by classname
	private _matchIndex = _remainingContainers findIf { (_x select 0) == _classname };
	if (_matchIndex isEqualTo -1) then {continue;};

	private _containerInventory = _remainingContainers select _matchIndex select 1;

	_containerInventory params ["_containerWeapons", "_containerMags", "_containerItems"];

	_remainingContainers deleteAt _matchIndex;

	//add weapons
	{
		_containerObject addWeaponWithAttachmentsCargoGlobal [_x, 1];
	} forEach _containerWeapons;

	//add mags
	{
		_containerObject addMagazineAmmoCargo [_x select 0, 1, _x select 1];
	} forEach _containerMags;

	//add general items or more backpacks (recursion limited to one just like inventorys)
	{
		if (isClass (configFile >> "CfgVehicles" >> _x)) then
		{
			_containerObject addBackpackCargoGlobal [_x, 1];
		} else {
			_containerObject addItemCargoGlobal [_x, 1];
		};
	} forEach _containerItems;

} forEach _containerObjects;

//add weapons
{
	_vault addWeaponWithAttachmentsCargoGlobal [_x, 1];
} forEach _weapons;

//add mags
{
	_vault addMagazineAmmoCargo [_x select 0, 1, _x select 1]
} forEach _mags;

//add other items
{
	_vault addItemCargoGlobal [_x, 1];
} forEach _items;

//disable its simulation to keep performance high
_vault enableSimulationGlobal false;

//vault is full, set for later
macp_personalVaultLists set [_requestedUID, _vault];
