extends GdUnitTestSuite
## Test the StateMachine class.

const _DELTA := 0.016

var _sm: StateMachine


func before_test() -> void:
	_sm = auto_free(StateMachine.new())

	var state_a := TestStateA.new()
	state_a.name = "StateA"
	_sm.add_child(state_a)

	var state_b := TestStateB.new()
	state_b.name = "StateB"
	_sm.add_child(state_b)

	var state_with_tick := TestStateWithProcessTick.new()
	state_with_tick.name = "StateWithTick"
	_sm.add_child(state_with_tick)

	var state_with_physics := TestStateWithPhysicsTick.new()
	state_with_physics.name = "StateWithPhysicsTick"
	_sm.add_child(state_with_physics)

	var state_with_action := TestStateWithHandleCommand.new()
	state_with_action.name = "StateWithHandleCommand"
	_sm.add_child(state_with_action)

	add_child(_sm)


func test_state_getter_by_script() -> void:
	var state: TestStateA = _sm.find_state_of_type(TestStateA)

	assert_object(state).is_not_null()


func test_state_setter() -> void:
	var state: TestStateA = _sm.find_state_of_type(TestStateA)

	_sm.state = state

	assert_object(_sm.state).is_equal(state)


func test_state_change_emits_signals() -> void:
	var state_a: TestStateA = _sm.find_state_of_type(TestStateA)
	var state_b: TestStateB = _sm.find_state_of_type(TestStateB)

	var started: Array[FiniteState] = []
	var ended: Array[FiniteState] = []
	_sm.state_start.connect(started.append)
	_sm.state_end.connect(ended.append)

	# Ensure test setup baseline.
	assert_bool(state_a.is_node_ready()).is_true()
	assert_bool(state_b.is_node_ready()).is_true()
	assert_bool(_sm.is_node_ready()).is_true()

	# The StateMachine has already been readied, and if no state is defined
	# then it will assign the first child FiniteState.
	assert_object(_sm.state).is_equal(state_a)

	# Should be empty because state_a was ready before this test started.
	assert_array(started).is_empty()
	assert_array(ended).is_empty()

	_sm.state = state_b

	assert_array(started).is_equal([state_b])
	assert_array(ended).is_equal([state_a])


func test_ready_with_no_state() -> void:
	var bare_sm: StateMachine = auto_free(StateMachine.new())
	add_child(bare_sm)

	await await_idle_frame()
	assert_bool(bare_sm.is_node_ready()).is_true()

	assert_object(bare_sm.state).is_null()


func test_process_ticks_state(
	fuzzer_delta := Fuzzers.rangef(0.01, 1.0),
	_fuzzer_iterations := 5,
) -> void:
	var state: TestStateWithProcessTick = _sm.find_state_of_type(
		TestStateWithProcessTick
	)
	_sm.state = state

	assert_bool(state.tick_called).is_false()
	_sm._process(fuzzer_delta.next_value())
	assert_bool(state.tick_called).is_true()


func test_physics_process_ticks_state() -> void:
	var state: TestStateWithPhysicsTick = _sm.find_state_of_type(
		TestStateWithPhysicsTick
	)
	_sm.state = state

	assert_bool(state.physics_tick_called).is_false()
	_sm._physics_process(_DELTA)
	assert_bool(state.physics_tick_called).is_true()


class TestStateA:
	extends FiniteState


class TestStateB:
	extends FiniteState


class TestStateWithProcessTick:
	extends FiniteState

	var tick_called: bool = false

	func process_tick(_delta: float) -> void:
		tick_called = true


class TestStateWithPhysicsTick:
	extends FiniteState

	var physics_tick_called: bool = false

	func physics_tick(_delta: float) -> void:
		physics_tick_called = true


class TestStateWithHandleCommand:
	extends FiniteState

	var handle_command_called: bool = false

	func _handle_command(_command: Command) -> void:
		handle_command_called = true
