class_name Game
extends Node

signal piece_moved(from: Vector2i, to: Vector2i, piece: int, is_white: bool)
signal restart_requested

@export var board: Board
@export var turn_indicator: Control
@export var end_screen: Control
@export var gameover_reset: Button

var is_white_turn := true
var selected_piece: Piece
var prev_square: Square
var game_over := false


func _ready() -> void:
	gameover_reset.pressed.connect(_on_reset_pressed)


func on_square_selected(square: Square, piece: Piece) -> void:
	if piece == null and selected_piece == null:
		return

	if selected_piece == null:
		if piece.is_white == is_white_turn:
			_select_piece(square, piece)
		return

	if piece == selected_piece:
		_deselect_piece()
		return

	if piece != null and piece.is_white == is_white_turn:
		_deselect_piece()
		_select_piece(square, piece)
		return

	_move_piece(square)


func on_king_died(is_white: bool) -> void:
	_end_game(not is_white)


func _check_elimination() -> void:
	if board.count_pieces(true) == 0:
		_end_game(false)
	elif board.count_pieces(false) == 0:
		_end_game(true)


func _end_game(winner_is_white: bool) -> void:
	if game_over:
		return
	game_over = true
	var text := "WHITE PIECES WIN" if winner_is_white else "BLACK PIECES WIN"
	var label: Label = end_screen.get_node("Label")
	label.text = text
	end_screen.show()
	var label_pos: float = label.position.x
	var tween := create_tween().set_trans(Tween.TRANS_CIRC).set_parallel()
	tween.tween_property(end_screen, "position:x", 0.0, 0.5).from(-end_screen.size.x)
	tween.tween_property(label, "position:x", label_pos, 0.7).from(-end_screen.size.x)


func reset() -> void:
	game_over = false
	is_white_turn = true
	selected_piece = null
	prev_square = null
	turn_indicator.modulate = Color.WHITE


func hide_end_screen() -> void:
	end_screen.hide()


func _on_reset_pressed() -> void:
	restart_requested.emit()
	var label: Label = end_screen.get_node("Label")
	var label_pos: float = label.position.x
	var tween := create_tween().set_trans(Tween.TRANS_CIRC).set_parallel()
	tween.tween_property(end_screen, "position:x", end_screen.size.x, 0.5)
	tween.tween_property(label, "position:x", label_pos + end_screen.size.x, 0.7)
	await tween.finished
	end_screen.position.x = 0.0
	label.position.x = label_pos
	end_screen.hide()


func _select_piece(square: Square, piece: Piece) -> void:
	prev_square = square
	selected_piece = piece
	_select_animation(piece)


func _deselect_piece() -> void:
	_select_animation(selected_piece, false)
	prev_square = null
	selected_piece = null


func _move_piece(square: Square) -> void:
	if not selected_piece.move(prev_square.coords, square.coords, board.squares):
		_wrong_move_animation()
		return

	if square.piece != null:
		square.piece.die()

	var tween := create_tween().set_trans(Tween.TRANS_CIRC)
	tween.tween_property(selected_piece, "position", square.position, 0.5)

	square.piece = selected_piece
	prev_square.piece = null
	var moved := selected_piece
	selected_piece = null
	_end_turn()
	piece_moved.emit(prev_square.coords, square.coords, moved.class_index, moved.is_white)
	_check_elimination()


func _end_turn() -> void:
	is_white_turn = not is_white_turn
	var color := Color.WHITE if is_white_turn else Color.BLACK
	create_tween().tween_property(turn_indicator, "modulate", color, 0.5)


func _select_animation(piece: Piece, selected: bool = true) -> void:
	create_tween().set_trans(Tween.TRANS_CIRC).tween_property(piece, "position:y", 0.5 if selected else 0.0, 0.2)


func _wrong_move_animation() -> void:
	var magnitude := 0.1
	var tween := create_tween()
	tween.tween_property(selected_piece, "rotation:z", magnitude, 0.1)
	tween.tween_property(selected_piece, "rotation:z", -magnitude, 0.1)
	tween.tween_property(selected_piece, "rotation:z", magnitude * 0.6, 0.1)
	tween.tween_property(selected_piece, "rotation:z", -magnitude * 0.6, 0.1)
	tween.tween_property(selected_piece, "rotation:z", 0.0, 0.1)
