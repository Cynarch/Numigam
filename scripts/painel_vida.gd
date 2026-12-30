extends Control
## Identidade e vida do jogador local ou, na forma curta, de um aliado.
## O retrato é carregado na troca de personagem. Redesenho apenas quando os dados mudam.

const TITULO := preload("res://fontes/BarlowCondensed-BlackItalic.ttf")
const TEXTO := preload("res://fontes/BarlowCondensed-SemiBold.ttf")
const FUNDO := Color("071428e6")
const VIDA := Color("50efc9")
const ESCUDO := Color("71bfff")

@export var compacto := false
var _id := ""
var _nome := ""
var _retrato: Texture2D
var _atual := 0
var _maxima := 1
var _escudo := 0


func identificar(id: String, nome: String) -> void:
	if id == _id and nome == _nome:
		return
	_nome = nome
	if id != _id:
		_id = id
		_retrato = load("res://imagens/herois/%s.png" % id)
	queue_redraw()


func atualizar(atual: int, maxima: int, escudo: int) -> void:
	if _atual == atual and _maxima == maxima and _escudo == escudo:
		return
	_atual = atual
	_maxima = maxima
	_escudo = escudo
	queue_redraw()


func _draw() -> void:
	var lado := 36.0 if compacto else 84.0
	var x := lado + (8.0 if compacto else 14.0)
	var fim := size.x - 15.0
	var recuo := 6.0 if compacto else 16.0
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0),
			Vector2(size.x - recuo, lado), Vector2(0, lado)]), FUNDO)
	draw_rect(Rect2(0, 0, lado, lado), Color("223d54"))
	if _retrato:
		draw_texture_rect(_retrato, Rect2(0, 0, lado, lado), false)
	draw_rect(Rect2(0, 0, 3, lado), VIDA)
	var y := 25.0 if compacto else 56.0
	var altura := 5.0 if compacto else 16.0
	var largura := fim - x - (0.0 if compacto else 10.0)
	var total := float(maxi(1, maxi(_maxima, _atual + _escudo)))
	var preenchido := largura * _atual / total
	draw_rect(Rect2(x, y, largura, altura), Color("31405a"))
	draw_rect(Rect2(x, y, preenchido, altura), VIDA)
	if _escudo > 0:
		draw_rect(Rect2(x + preenchido, y, largura * _escudo / total, altura), ESCUDO)
	if compacto:
		draw_string(TEXTO, Vector2(x, 19), _nome, HORIZONTAL_ALIGNMENT_LEFT, largura, 16)
		return
	var divisorias := clampi(ceili(total / 25.0), 1, 20)
	for i in range(1, divisorias):
		var p := x + i * largura / divisorias
		draw_line(Vector2(p + 2, y), Vector2(p - 2, y + altura), FUNDO, 2.0, true)
	draw_string(TITULO, Vector2(x, 21), _nome.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, largura, 18, Color("b5d5eb"))
	var numero := str(_atual)
	draw_string(TITULO, Vector2(x, 51), numero, HORIZONTAL_ALIGNMENT_LEFT, -1, 35)
	x += TITULO.get_string_size(numero, HORIZONTAL_ALIGNMENT_LEFT, -1, 35).x + 7.0
	draw_string(TEXTO, Vector2(x, 49), "/  %d" % _maxima, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("bbccdd"))
	if _escudo > 0:
		draw_string(TITULO, Vector2(fim - 95, 49), "+%d" % _escudo, HORIZONTAL_ALIGNMENT_RIGHT, 85, 23, ESCUDO)
