class_name DevAnswers
extends KernelAnswers
## The numbers DEV MODE's panel shows and may set (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.dev`. It
## tells the truth of every realm and unit, so it answers with nothing while DEV MODE is off, as DevTruth does.


## The codes of everything of one kind (DevNumbers.KINDS) that has numbers.
func subjects(kind: String) -> Array[String]:
	return DevNumbers.subjects(_repo, _state(), kind) if __may() else ([] as Array[String])


## The numbers of one of them as they stand.
func figures(kind: String, code: String) -> Array[DevNumbers.Figure]:
	return DevNumbers.figures(_repo, _state(), kind, code) if __may() else ([] as Array[DevNumbers.Figure])


func __may() -> bool:
	return Msg.is_ok(DevOrders.refusal(_state()))
