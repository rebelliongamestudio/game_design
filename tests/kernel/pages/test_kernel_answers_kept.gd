extends GutTest
## KernelAnswers, the base of `kernel.units` and the others: when what was laid out is made anew
## (docs/architecture/KERNEL_INTERFACE.md §6.1).


class Counted extends KernelAnswers:
	var made := 0

	func ask() -> Array[int]:
		return _once(&"ask", func() -> Array[int]:
			made += 1
			return [made] as Array[int])


var state := GameState.new()
var revision := 1


func after_each() -> void:
	DevMode.on = false


func test_an_answer_is_kept_until_something_it_rests_on_moves() -> void:
	var of := Counted.new(null, func() -> GameState: return state, func() -> int: return revision)
	of.ask()
	of.ask()
	assert_eq(of.made, 1, "the same step, the same answer")
	assert_true(of.ask().is_read_only(), "which nobody who asks can change")
	revision += 1
	of.ask()
	assert_eq(of.made, 2, "the kernel stepped")
	state = GameState.new()
	of.ask()
	assert_eq(of.made, 3, "another state")
	DevMode.on = true
	of.ask()
	of.ask()
	assert_eq(of.made, 4, "DEV MODE was switched while the clock stood")


func test_nothing_is_kept_for_a_state_no_kernel_steps() -> void:
	var of := Counted.new(null, func() -> GameState: return state)
	of.ask()
	of.ask()
	assert_eq(of.made, 2)
