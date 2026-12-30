class_name MissiveLog
extends RefCounted
## How the king's letters are filed, kept and found again (PostData). Each column keeps
## missive_keep_per_column letters; the oldest leaves when one more arrives.

const COLUMNS := ["truth", "credible", "consult", "rumour"]
## The marshal's letters: capped apart (missive_keep_supply), so a campaign's
## daily dispatches never push a spy's report or a receipt off a column.
const SUPPLY_KINDS := ["supply", "supply_month"]
## The battle reports, several a battle
## (BattleLetters): capped apart too (missive_keep_battle).
const BATTLE_KINDS := ["battle"]
## A decree's letters (its sending and its reach): capped apart
## too (missive_keep_law), so a decree to every camp never pushes a spy's
## report or a receipt off a column.
const LAW_KINDS := ["law"]
## The couriers' receipts (the crown's own orders are ground
## truth): capped apart too (missive_keep_receipt), so a campaign's orders
## never push the steward's monthly report off the truth column.
const RECEIPT_KINDS := ["receipt"]
## The scouts' and contact letters: capped apart too (missive_keep_scout), so a march across the
## border never pushes a spy's report or a receipt off a column.
const SCOUT_KINDS := ["scout", "contact"]
## The page of the king's bond (Bond): one, and no other letter pushes it off (missive_keep_bond).
const BOND_KINDS := ["bond"]
## The answer to an inquiry of the king's (Inquiries).
const INQUIRY := "inquiry"
## The word that a wave of the enemy is in the realm (BorderWatch): one a wave, and no other letter
## pushes it off (missive_keep_border), since it is also how the watch knows whom it has told of.
const BORDER := "border_crossed"
const BORDER_KINDS := [BORDER]
## A choice of what the realm learns stands open, and a thing is mastered (Learnings): their button opens the
## page LEARNING.
const LEARNING_OPEN := "learning_open"
const LEARNED := "learned"
const LEARNING_KINDS := [LEARNING_OPEN, LEARNED]
## The letters of the first month (FirstMonthLetters).
const FIRST_WORKS := "first_works"
const FIRST_ACCOUNT := "first_account"
const HORSE_FAIR := "horse_fair"
## Told on the news bar too, by their titles, the day they come.
const NEWS_KINDS := [BORDER, LEARNING_OPEN, LEARNED, FIRST_WORKS, FIRST_ACCOUNT, HORSE_FAIR]


## Which cap a kind of letter counts against: "supply", "battle", "law",
## "receipt", "scout", "bond", "border", or "" for the rest (missive_keep_per_column).
static func _keep_group(kind: String) -> String:
	if kind in SCOUT_KINDS:
		return "scout"
	if kind in BOND_KINDS:
		return "bond"
	if kind in BORDER_KINDS:
		return "border"
	if kind in RECEIPT_KINDS:
		return "receipt"
	if kind in SUPPLY_KINDS:
		return "supply"
	if kind in BATTLE_KINDS:
		return "battle"
	if kind in LAW_KINDS:
		return "law"
	return ""


static func __keep_key(group: String) -> String:
	match group:
		"supply":
			return "missive_keep_supply"
		"battle":
			return "missive_keep_battle"
		"law":
			return "missive_keep_law"
		"receipt":
			return "missive_keep_receipt"
		"scout":
			return "missive_keep_scout"
		"bond":
			return "missive_keep_bond"
		"border":
			return "missive_keep_border"
	return "missive_keep_per_column"


## File a new letter: a fresh id, then the column's cap. Returns the id.
static func add(repo: DataRepository, state: GameState, m: Missive) -> int:
	var id := state.post.file(m)
	# The cap counts the new letter's own sort (keep_group), each against its
	# own balance row (_keep_key).
	var group := _keep_group(m.kind)
	var keep := maxi(1, int(repo.bal(__keep_key(group))))
	var mine := column(state, m.column).filter(func(one: Missive) -> bool: return _keep_group(one.kind) == group)
	for i in range(keep, mine.size()):
		state.post.drop_letter(mine[i])
	return id


## The letters the crown has received, the newest last: a list of its own, the records to be read.
static func letters(state: GameState) -> Array[Missive]:
	return state.post.missives.duplicate()


## The number the newest letter got.
static func last_id(state: GameState) -> int:
	return state.post.next_missive_id


## The letter numbered `id`, to be written; null for none.
static func to_write(state: GameState, id: int) -> Missive:
	return state.post.letter_to_write(id)


## A column's letters, newest first.
static func column(state: GameState, col: String) -> Array[Missive]:
	return newest_first(state, func(m: Missive) -> bool: return m.column == col)


## The letters of which `wanted` (a letter -> bool) holds, newest (highest id) first.
static func newest_first(state: GameState, wanted: Callable) -> Array[Missive]:
	var out := state.post.missives.filter(wanted)
	out.sort_custom(func(a: Missive, b: Missive) -> bool: return a.id > b.id)
	return out


## The letter `id`, or null.
static func find(state: GameState, id: int) -> Missive:
	for m in state.post.missives:
		if m.id == id:
			return m
	return null


## The newest letter with a line `key` that `answers` (a letter, a fact -> bool), and that line; null for none.
static func newest_with(state: GameState, key: String, answers := Callable()) -> Missive.Found:
	var best: Missive.Found = null
	for m in state.post.missives:
		if best != null and m.id < best.letter.id:
			continue
		var fact := m.fact(key)
		if fact != null and (answers.is_null() or answers.call(m, fact)):
			best = Missive.Found.new()
			best.letter = m
			best.fact = fact
	return best


static func _unread(state: GameState) -> int:
	return state.post.missives.filter(func(m: Missive) -> bool: return not m.opened).size()


## The letter the desk opens on: the newest that the king has not opened, a receipt of his own orders only
## when nothing else is unopened; null when he has opened them all.
static func first_unread(state: GameState) -> Missive:
	var best: Missive = null
	for m in state.post.missives:
		if m.opened:
			continue
		var tells_news := not m.kind in RECEIPT_KINDS
		if best == null or tells_news and best.kind in RECEIPT_KINDS \
				or tells_news == not best.kind in RECEIPT_KINDS and m.id > best.id:
			best = m
	return best


## The letters the player has not yet SEEN: ids above
## PostData.missives_seen_id not marked `seen` one by one. The MISSIVE
## tab's count; `opened` is the note's own seal, apart.
static func unseen(state: GameState) -> int:
	return state.post.missives.filter(func(m: Missive) -> bool:
		return m.id > state.post.missives_seen_id and not m.seen).size()


## Mark letters seen: every letter so far (id < 0: the board was shown), or
## one letter (a spy's report opened in its dialog). Returns whether the count
## of unseen letters can have changed.
static func mark_seen(state: GameState, id := -1) -> bool:
	if id < 0:
		if state.post.missives_seen_id >= state.post.next_missive_id:
			return false
		state.post.see_all()
		return true
	var m := find(state, id)
	if m == null or id <= state.post.missives_seen_id or m.seen:
		return false
	state.post.letter_to_write(id).seen = true
	return true


## The player has opened the letter numbered `id`.
static func mark_read(state: GameState, id: int) -> void:
	var m := find(state, id)
	if m != null and not m.opened:
		state.post.letter_to_write(id).opened = true


## The key of a line of siege news (MissiveWriter): its kind, the town and the day.
const SIEGE_LINE := "%s@%s.%d"


## A letter's words, `letter.battle.<key>` with `vars`, worded by the screen (Words binds the realm
## slots, invariant 5): the battle, siege, raid, defeat, scouting and host-news letters' own.
static func letter_words(key: String, vars: Dictionary) -> Dictionary:
	return Msg.make("letter.battle." + key, vars)
