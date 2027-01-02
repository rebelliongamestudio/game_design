class_name LedgerAnswers
extends KernelAnswers
## What the kernel answers about the LEDGER (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.ledger`. A
## view asks by a node's id ("province:<code>", "type:<id>") and hands in neither the tables nor the state.
## What a figure of a foreign realm or of a house says, and how old it is, is the ledger's own rule (Ledger,
## LedgerCards, by Intel). Worked out when asked: the picture is asked for once a change, and kept by the screen.


## The whole realm as one picture, the provinces `opened` (a set of codes) unfolded.
func galaxy(opened: Dictionary) -> LedgerPicture:
	return Ledger._galaxy(_repo, _state(), opened)


## A node's name, a message or a label; "" when what it names is there no more.
func label_of(node: String) -> Variant:
	return LedgerResolvers._label_of(_repo, _state(), node)


## The thing whose own card the map has; null for a node with none, whose card is `entry`.
func carded(node: String) -> MapTarget:
	return LedgerCards._carded(_repo, _state(), node)


## The card of a node's threads in `picture`.
func entry(node: String, picture: LedgerPicture) -> LineCard:
	return LedgerCards._entry(_repo, _state(), node, picture)


## The card of a thread: its accounts, each with its source and its age.
func thread(link: LedgerLink) -> LineCard:
	return LedgerCards._thread_entry(_repo, _state(), link)


## The thing a node stands for where the map has it; null for one that has no place there.
func place_of(node: String) -> MapTarget:
	return LedgerCards._place_of(_repo, _state(), node)


# --- Orders on a node -----------------------------------------------------------------

## The orders a node or a thread offers, a councillor's own among them as the council sits now.
func orders_on(node: String) -> Array[LedgerOrder]:
	return Ledger._actions_for(_repo, node, _state())


## An order's line in the menu, a message.
func line_of(order: LedgerOrder, node: String) -> Variant:
	return Ledger._line_of(_repo, _state(), order, node)


## What explains the line, a message; "" for nothing.
func hint_of(order: LedgerOrder, node: String) -> Variant:
	return Ledger._hint_of(_repo, _state(), order, node)
