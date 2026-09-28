## Wizualny placeholder pojedynczego podmiotu.
##
## Czysta prezentacja: rysuje kółko i znacznik kierunku na podstawie logicznej
## pozycji Vector2i odczytanej ze snapshotu rdzenia. Transformacja tego node'a
## jest wynikiem prezentacji — nie wraca do rdzenia, nie wpływa na FOV, ruch,
## event log ani wynik incydentu i nie jest częścią stanu domenowego.
##
## Brak Area2D, CollisionShape2D, RayCast2D i jakiejkolwiek fizyki.
class_name ActorView
extends Node2D

@export var body_color: Color = Color.WHITE
@export var show_facing: bool = true

## Ciemny pierścień pod podmiotem. Bez niego strażnik w stanie ALARM znikał
## we własnym czerwonym stożku, bo kolor ciała i kolor stożka są tym samym
## sygnałem. Pierścień odcina podmiot od dowolnego tła.
const COLOR_OUTLINE := Color(0.05, 0.06, 0.08, 0.95)
const OUTLINE_WIDTH := 2.0
const LABEL_FONT_SIZE := 11

var _cell_size: int = 28
var _facing: Vector2i = Vector2i.RIGHT
## Numer podmiotu rysowany na ciele. Pusty przy jednym podmiocie danego typu,
## żeby poziom 1+1 wyglądał jak dawniej.
var _label := ""


## Przelicza logiczną komórkę na pozycję w pikselach.
## Kierunek jest rysowany, ale nigdy nie jest odczytywany przez rdzeń.
func apply_state(cell: Vector2i, facing: Vector2i, cell_size: int) -> void:
	_cell_size = cell_size
	_facing = facing
	position = Vector2(cell * cell_size) + Vector2.ONE * (float(cell_size) * 0.5)
	queue_redraw()


func set_body_color(color: Color) -> void:
	if body_color != color:
		body_color = color
		queue_redraw()


func set_label(text: String) -> void:
	if _label != text:
		_label = text
		queue_redraw()


func label() -> String:
	return _label


func _draw() -> void:
	var radius := float(_cell_size) * 0.34

	if show_facing and _facing != Vector2i.ZERO:
		var direction := Vector2(_facing)
		var tip := direction * (radius + float(_cell_size) * 0.42)
		draw_line(direction * radius, tip, COLOR_OUTLINE, 2.0 + OUTLINE_WIDTH * 2.0)
		draw_line(direction * radius, tip, body_color, 2.0)

	draw_circle(Vector2.ZERO, radius + OUTLINE_WIDTH, COLOR_OUTLINE)
	draw_circle(Vector2.ZERO, radius, body_color)

	if not _label.is_empty():
		var font := Hud.MONOSPACE_FONT
		var size := font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE)
		var baseline := Vector2(-size.x * 0.5, font.get_ascent(LABEL_FONT_SIZE) * 0.5 - 1.0)
		draw_string(font, baseline, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_FONT_SIZE, COLOR_OUTLINE)
