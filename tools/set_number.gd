extends RefCounted
## One number of a balance.csv set for a tool's run (`--bal key=value`), wherever it stands: the rules' in the
## repository, the screens' in LookTables. The screens' are read first, for that reading replaces them all.


## False, with an error, for a key that no balance.csv has.
static func to(repo: DataRepository, key: String, value: float) -> bool:
	LookTables.all()
	if LookTables.numbers.has(key):
		LookTables.numbers[key] = value
	elif repo.balance.has(key):
		repo.balance[key] = value
	else:
		push_error("--bal: no balance.csv has the key " + key)
		return false
	return true
