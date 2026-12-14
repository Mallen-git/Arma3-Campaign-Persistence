/*
	Author: Mallen

	Description:
		Creates shared vault inventory for future use by player if required

	Parameter(s):
		None

	Returns:
		None

	Examples:
		[] call macp_core_fnc_initSharedVault;
*/
//always on server
if (not isServer) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_initSharedVault ran on client, not server")};

//check if vault has already been created, if yes then exit
private _vault = missionNamespace getVariable ["macp_sharedVaultInventory", objNull];
if (not (isNull _vault)) exitWith {diag_log (text "MACP - ERROR: Requested shared vault init but vault is already created")};


//get vaults contents
private _sharedVault = macp_currentCampaignDataServer getOrDefault ["sharedVault", [[],[],[],[]]];

//get item types in the vault
_sharedVault params ["_containers", "_weapons", "_mags", "_items"];

//create the actual vault, hide it, and put it in storage
_vault = createVehicle ["macp_largeInventoryObject", [10,0,0], [], 0, "CAN_COLLIDE"];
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
missionNamespace setVariable ["macp_sharedVaultInventory", _vault, true];
