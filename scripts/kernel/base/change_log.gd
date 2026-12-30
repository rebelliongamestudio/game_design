class_name ChangeLog
extends RefCounted
## A log says what changed, when and why, oldest first. Every log is an Array[Change.Entry], in the
## state, on a person or in a record: StateRecord copies, saves and hashes it like any list of
## records, and an entry is never written again. This is what the logs share.

## What a line of `CountryData.manor_log` says happened to a manor. `from` and `to` are its holders, its
## provinces, or the building or focus it got (`to`); its `delta` the days a work takes or was cut
## by, and the gold a building pulled down gave back.
const OWNER := "owner"
const ANNEXED := "annexed"
const FOCUS := "focus"
const BUILT := "built"
const BEGUN := "begun"
const RUSHED := "rushed"
const DELAYED := "delayed"
const DEMOLISHED := "demolished"

## Writes `entry` at the end; the newest `keep` lines stay, every one for 0.
static func add(log: Array[Change.Entry], entry: Change.Entry, keep := 0) -> void:
	log.append(entry)
	if keep > 0 and log.size() > keep:
		log.assign(log.slice(log.size() - keep))


## The newest line about `about`, of `kind` where one is named; null for none.
static func last(log: Array[Change.Entry], about: String, kind := "") -> Change.Entry:
	for i in range(log.size() - 1, -1, -1):
		if log[i].about == about and (kind == "" or log[i].kind == kind):
			return log[i]
	return null
