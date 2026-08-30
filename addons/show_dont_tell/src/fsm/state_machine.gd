@icon("uid://deryyg2hbmaaw")
class_name StateMachine
extends Node
## Implementation of a FiniteStateMachine.

## Emits after [signal state_end] when the previous state
## is finished.
signal state_start(started_state: FiniteState)
## Emits before [signal state_start] when the previous state
## is finished.
signal state_end(end_state: FiniteState)

## Current [FiniteState] the parent node is in.
var state: FiniteState:
	set = set_state
## The previous [Command] that was called through [method handle_command].
var current_action: Command


func find_state_of_type(state_type: GDScript) -> FiniteState:
	for node: Node in get_children(false):
		if is_instance_of(node, state_type):
			return node as FiniteState
	return null


func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	_connect_child_state_signals()

	var first_state := _find_first_finite_state()
	if first_state:
		change_state_node(first_state)

	if Engine.is_editor_hint():
		set_process(false)
		set_physics_process(false)


func _on_child_entered_tree(child: Node) -> void:
	var child_state := child as FiniteState
	if child_state:
		_connect_child_state_signals()


## Connects every direct [FiniteState] child's
## [signal requested_state_change] so the machine can act on requests.
func _connect_child_state_signals() -> void:
	for child: Node in get_children():
		var child_state := child as FiniteState
		if (
			child_state
			and not child_state.requested_state_change.is_connected(
				change_state_node
			)
		):
			child_state.requested_state_change.connect(change_state_node)


func _process(delta: float) -> void:
	if state:
		state.process_tick(delta)


func _physics_process(delta: float) -> void:
	if state:
		state.physics_tick(delta)


## Passes the [Command] to the current [FiniteState], as well as sets
## [member current_action] to the submitted command.
func _action_process(command: Command) -> void:
	current_action = command
	if is_instance_valid(state):
		state._handle_command(command)


func _find_first_finite_state() -> FiniteState:
	for node: Node in get_children(false):
		if node is FiniteState:
			return node
	return null


func set_state(new_state: FiniteState) -> void:
	if state and not Engine.is_editor_hint():
		state._on_state_end()
		state_end.emit(state)
	state = new_state
	if state and not Engine.is_editor_hint():
		state._on_state_start()
		state_start.emit(state)


func handle_command(command: Command) -> void:
	_action_process(command)


func change_state_node(state_node: FiniteState) -> void:
	state = state_node
