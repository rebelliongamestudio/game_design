class_name KernelEvent
extends RefCounted
## What has happened in the reign, as the kernel tells it on its outbound queue
## (docs/architecture/KERNEL_INTERFACE.md §2.4): a class for each kind of thing. One holds codes, ids and
## messages, never a record of the state: what more the listener wants he asks of the kernel's answers.


## A letter has come: `letter_came`.
class LetterCame:
	extends KernelEvent
	var id := 0  ## kernel.letters.letter; gone where newer letters have pushed it out since

	func _init(p_id: int) -> void:
		id = p_id
