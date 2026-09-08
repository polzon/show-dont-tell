extends GdUnitTestSuite
## Test the FiniteState class.

const DELTA := 0.016

var _state_machine: StateMachine

var _state_a: FiniteState
var _state_b: FiniteState

var _state_with_tick: TestStateWithTick
var _state_with_physics: TestStateWithPhysicsTick
var _state_with_action: TestStateWithHandleCommand


func before_test() -> void:
	_state_machine = auto_free(StateMachine.new())
	add_child(_state_machine)

	_state_a = _create_state(TestStateA, &"StateA")
	_state_b = _create_state(TestStateB, &"StateB")
	_state_with_tick = _create_state(TestStateWithTick, &"StateWithTick")
	_state_with_physics = _create_state(
		TestStateWithPhysicsTick, &"StateWithPhysicsTick"
	)
	_state_with_action = _create_state(
		TestStateWithHandleCommand, &"StateWithHandleCommand"
	)


## A state's change request bubbles up to its parent state.
func test_child_request_forwards_to_parent() -> void:
	var parent := _create_state(TestStateA, &"Parent")
	var child := _create_state(TestStateB, &"Child")
	child.reparent(parent)
	var received: Array[FiniteState] = []
	parent.requested_state_change.connect(
		func(new_state: FiniteState) -> void: received.append(new_state)
	)

	child.change_state_node(_state_a)

	assert_array(received).contains_exactly([_state_a])


func test_tick_called_when_current() -> void:
	_state_machine.state = _state_with_tick

	_state_with_tick.process_tick(DELTA)

	assert_bool(_state_with_tick.tick_called).is_true()


func test_physics_tick_called_when_current() -> void:
	_state_machine.state = _state_with_physics

	_state_with_physics.physics_tick(DELTA)

	assert_bool(_state_with_physics.physics_tick_called).is_true()


func test_handle_command_called() -> void:
	_state_machine.state = _state_with_action

	_state_with_action._handle_command(TestCommand.new())

	assert_bool(_state_with_action.handle_command_called).is_true()


func test_transition_calls_after_transition() -> void:
	var transition: TransitionCondition = mock(TransitionCondition)
	var stub: TransitionCondition = do_return(true).on(transition)
	stub.can_transition()
	var exit_stub: TransitionCondition = do_return(_state_b).on(transition)
	exit_stub.get_exit_node()
	_state_machine.state = _state_a

	_state_a._tick_transition_condition(transition)

	var verified: TransitionCondition = verify(transition, 1)
	verified.before_transition()
	var verified_after: TransitionCondition = verify(transition, 1)
	verified_after.after_transition()


func test_tick_calls_transition_process_hook() -> void:
	var transition := TransitionCondition.new()
	var condition := TestTickCondition.new()
	transition.condition = condition
	_state_a.add_child(transition)

	_state_a.process_tick(DELTA)

	assert_bool(condition.process_tick_called).is_true()


func test_physics_tick_calls_transition_physics_hook() -> void:
	var transition := TransitionCondition.new()
	var condition := TestTickCondition.new()
	transition.condition = condition
	_state_a.add_child(transition)

	_state_a.physics_tick(DELTA)

	assert_bool(condition.physics_tick_called).is_true()


func _create_state(state_type: GDScript, state_name: StringName) -> FiniteState:
	var new_state: FiniteState = state_type.new()
	var state: FiniteState = auto_free(new_state)
	state.name = state_name
	_state_machine.add_child(state)
	return state


class TestStateA:
	extends FiniteState


class TestStateB:
	extends FiniteState


class TestStateWithTick:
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


class TestCommand:
	extends Command


class TestTickCondition:
	extends TransitionOnCondition

	var process_tick_called: bool = false
	var physics_tick_called: bool = false

	func _process_tick(_delta: float) -> void:
		process_tick_called = true

	func physics_tick(_delta: float) -> void:
		physics_tick_called = true

	func _can_transition() -> bool:
		return false
