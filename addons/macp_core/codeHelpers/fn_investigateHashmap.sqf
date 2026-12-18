/*
	Author: Mallen

	Description:
		looks at a hashmap, checks if any of its keys are supposed to be hashmaps, creates the hashmap of that key if its a valid format, checks the created hashmap

	Parameter(s):
		0: HASHMAP - Hashmap of all keys that would constitute a hashmap and whether that hashmaps children are also all hashmaps
		1: HASHMAP - The hashmap to investigate
		2: BOOL - (Optional, default false) Whether all of the items in the hashmap are themselves hashmaps

	Returns:
		None

	Examples:
		[_hashmapIdentifiers, _newHashmap, _childrenHashmaps] call macp_core_fnc_investigateHashmap;
*/
params[["_hashmapIdentifiers", createHashMap, [createHashMap]], ["_workingHashMap", createHashMap, [createHashMap]], ["_allHashmaps", false, [false]]];

{
	private _key = _x;
	private _value = _y;

	//if key is identified as a hashmap or we know all keys are hashmap
	if (_key in _hashmapIdentifiers or _allHashmaps) then
	{
		//check hashmap is valid
		if ([_value] call macp_core_fnc_validateHashmap) then
		{
			private _newHashmap = createHashMapFromArray _value;

			//value of hashmap identifiers determines whether all children are also hashmaps
			private _childrenHashmaps = _hashmapIdentifiers getOrDefault [_key, false];

			//save work of hashmap created
			_workingHashMap set [_key, _newHashmap];
			[_hashmapIdentifiers, _newHashmap, _childrenHashmaps] call macp_core_fnc_investigateHashmap;
		};
	};
} forEach _workingHashMap;
