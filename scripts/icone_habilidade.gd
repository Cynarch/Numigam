@tool
class_name IconeHabilidade
extends Control
## Ícone de habilidade desenhado por código, com recarga.

enum Simbolo { ARRANCADA, GRANADA, RAIO, SOCO, CHUTE, INVESTIDA, ESCUDO, FURIA, GANCHO, VAPOR, PISAO, GARRA, CHAVE, GERADOR, REBITES, SALTO, CUPULA, CASCA, RACHADURA, MURO, MONTANHA, METEORO, GOLEM, PEDRADA, ESPADA, ESFERA, TEMPESTADE, RUGIDO, CONTRAGOLPE, CIRCUITO, ADAGA, INVISIVEL, CLARAO, SOMBRA, CABO, CURA, MALDICAO, PASSO, PRISMA, NOTA, PALCO, ATRACAO, LEVITAR, CAMPO, GRAVIDADE, TAMBOR, BANDO, RENASCER }

const TIPO := preload("res://fontes/BarlowCondensed-BlackItalic.ttf")
const FUNDO := Color("091328e8")

@export var suprema := false
@export var simbolo := Simbolo.ARRANCADA
@export var tecla := "E"
@export var cor := Color("4cc3ff")

var progresso := 1.0   # 0 = acabou de usar, 1 = pronta
var texto := ""        # número mostrado no centro
var ativa := false


func atualizar(novo_progresso: float, novo_texto: String, nova_ativa := false) -> void:
	if is_equal_approx(progresso, novo_progresso) and texto == novo_texto and ativa == nova_ativa:
		return
	progresso = novo_progresso
	texto = novo_texto
	ativa = nova_ativa
	queue_redraw()


## Apagado quando falta recurso (por exemplo, pressão) para usar.
func bloquear(valor: bool) -> void:
	modulate.a = 0.4 if valor else 1.0


func _draw() -> void:
	var lado := minf(size.x, size.y - 24.0)
	var c := Vector2(size.x * 0.5, lado * 0.5)
	var pronta := progresso >= 1.0 or ativa
	var carga := clampf(progresso, 0.0, 1.0)
	var borda := cor if pronta else Color("a5b6cf")
	if suprema:
		var raio := lado * 0.43
		draw_circle(c, raio + 6, FUNDO, true, -1, true)
		draw_arc(c, raio, 0, TAU, 64, Color("344056"), 6, true)
		draw_arc(c, raio, -PI/2, -PI/2 + TAU * carga, 64, cor, 6, true)
		for i in 10:
			var d := Vector2.UP.rotated(TAU * i / 10)
			draw_line(c + d * (raio - 4), c + d * (raio + 4), FUNDO, 2, true)
		if pronta:
			draw_circle(c, raio - 7, Color(cor, 0.28), true, -1, true)
			draw_arc(c, raio + 6, 0, TAU, 64, Color.WHITE, 1.5, true)
	else:
		var pontos := PackedVector2Array([
			c + Vector2(-24, -30), c + Vector2(31, -30), c + Vector2(31, 20),
			c + Vector2(21, 30), c + Vector2(-31, 30), c + Vector2(-31, -23)])
		draw_colored_polygon(pontos, FUNDO)
		pontos.append(pontos[0])
		draw_polyline(pontos, borda, 1.5, true)
		draw_line(c + Vector2(-29, 28), c + Vector2(-29 + 49 * carga, 28), cor, 4.0)
	_desenhar_simbolo(c, lado / 64.0, Color(1, 1, 1, 1.0 if texto == "" else 0.18))
	if texto != "":
		var t := 28 if suprema else 25
		var base := c.y + (TIPO.get_ascent(t) - TIPO.get_descent(t)) / 2.0
		draw_string(TIPO, Vector2(0, base), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, t)
	# Tecla separada do símbolo para continuar legível com a habilidade bloqueada.
	var largura := maxf(32.0, TIPO.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16)
	var pos := Vector2(c.x, size.y - 11)
	var h := largura * 0.5
	_poligono(pos, 1, [Vector2(-h + 4, -10), Vector2(h, -10), Vector2(h - 4, 10), Vector2(-h, 10)], cor if suprema else Color.WHITE)
	draw_string(TIPO, Vector2(0, pos.y + 6), tecla, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("0c1e32"))


func _desenhar_simbolo(c: Vector2, e: float, tinta: Color) -> void:
	match simbolo:
		Simbolo.ARRANCADA:
			for i in 3:
				var x := (i - 1) * 12.0 - 4.0
				draw_polyline(PackedVector2Array([c + Vector2(x, -12) * e, c + Vector2(x + 10, 0) * e, c + Vector2(x, 12) * e]), tinta, 4.0 * e, true)
		Simbolo.GRANADA:
			draw_arc(c + Vector2(0, 3) * e, 14.0 * e, 0, TAU, 32, tinta, 3.5 * e, true)
			draw_rect(Rect2(c + Vector2(-5, -18) * e, Vector2(10, 6) * e), tinta)
			_raio(c + Vector2(0, 3) * e, e * 0.5, tinta)
		Simbolo.RAIO:
			_raio(c, e, tinta)
		Simbolo.SOCO:
			for i in 4:
				draw_rect(Rect2(c + Vector2(-15 + i * 7.5, -13) * e, Vector2(6, 13) * e), tinta)
			draw_rect(Rect2(c + Vector2(-15, 2) * e, Vector2(28.5, 12) * e), tinta)
			draw_rect(Rect2(c + Vector2(15, -4) * e, Vector2(5, 13) * e), tinta)
		Simbolo.CHUTE:
			_poligono(c, e, [Vector2(-13, -18), Vector2(0, -18), Vector2(1, 3), Vector2(18, 8), Vector2(18, 16), Vector2(-13, 16)], tinta)
		Simbolo.INVESTIDA:
			_poligono(c, e, [Vector2(20, 0), Vector2(4, -16), Vector2(4, -7), Vector2(-8, -7), Vector2(-8, 7), Vector2(4, 7), Vector2(4, 16)], tinta)
			for i in 2:
				draw_rect(Rect2(c + Vector2(-14 - i * 6, -7) * e, Vector2(3, 14) * e), tinta)
		Simbolo.ESCUDO:
			_poligono(c, e, [Vector2(0, -20), Vector2(16, -14), Vector2(14, 5), Vector2(0, 20), Vector2(-14, 5), Vector2(-16, -14)], tinta)
		Simbolo.FURIA:
			_poligono(c, e, [Vector2(0, -22), Vector2(9, -8), Vector2(15, 4), Vector2(10, 16), Vector2(0, 20), Vector2(-10, 16), Vector2(-15, 4), Vector2(-6, -4)], tinta)

		Simbolo.GANCHO:
			draw_line(c + Vector2(-16, -16) * e, c + Vector2(2, 0) * e, tinta, 5.0 * e, true)
			draw_arc(c + Vector2(5, 7) * e, 11.0 * e, -PI * 0.6, PI * 0.85, 24, tinta, 5.0 * e, true)
		Simbolo.VAPOR:
			for i in 3:
				var onda := PackedVector2Array()
				for k in 13:
					onda.append(c + Vector2((i - 1) * 12.0 + sin(k * 0.8) * 4.0, 18.0 - k * 3.0) * e)
				draw_polyline(onda, tinta, 4.5 * e, true)
		Simbolo.PISAO:
			_poligono(c, e, [Vector2(-7, -20), Vector2(7, -20), Vector2(7, -4), Vector2(15, -4), Vector2(0, 10), Vector2(-15, -4), Vector2(-7, -4)], tinta)
			draw_line(c + Vector2(-20, 16) * e, c + Vector2(20, 16) * e, tinta, 5.0 * e, true)
		Simbolo.GARRA:
			for i in 3:
				var x := (i - 1) * 11.0
				_poligono(c, e, [Vector2(x + 7, -19), Vector2(x + 3, 2), Vector2(x - 8, 19), Vector2(x - 3, 0)], tinta)


		Simbolo.CHAVE:
			draw_line(c + Vector2(-13, 15) * e, c + Vector2(5, -4) * e, tinta, 7.0 * e, true)
			draw_arc(c + Vector2(10, -10) * e, 9.0 * e, -PI * 0.05, PI * 1.55, 24, tinta, 6.0 * e, true)
		Simbolo.GERADOR:
			draw_arc(c + Vector2(0, 12) * e, 20.0 * e, PI, TAU, 32, tinta, 3.5 * e, true)
			_poligono(c, e, [Vector2(-6, 14), Vector2(-3, 1), Vector2(3, 1), Vector2(6, 14)], tinta)
			draw_circle(c + Vector2(0, -3) * e, 4.0 * e, tinta)
		Simbolo.REBITES:
			for i in 3:
				var p := c + Vector2(-14 + i * 14, 6 - (i % 2) * 14) * e
				draw_circle(p, 6.0 * e, tinta)
				draw_line(p, p + Vector2(0, 14) * e, tinta, 4.0 * e, true)
		Simbolo.SALTO:
			draw_arc(c + Vector2(0, 12) * e, 17.0 * e, PI, TAU * 0.94, 24, tinta, 4.5 * e, true)
			_poligono(c, e, [Vector2(9, 5), Vector2(24, 5), Vector2(16, 18)], tinta)
		Simbolo.CUPULA:
			draw_arc(c + Vector2(0, 10) * e, 21.0 * e, PI, TAU, 32, tinta, 4.0 * e, true)
			draw_line(c + Vector2(-23, 12) * e, c + Vector2(23, 12) * e, tinta, 4.0 * e, true)
			_raio(c + Vector2(0, 2) * e, e * 0.5, tinta)
		Simbolo.CASCA:
			for i in 6:
				var ang := i * TAU / 6.0
				draw_set_transform(c + Vector2(cos(ang), sin(ang)) * 16.0 * e, ang)
				draw_rect(Rect2(Vector2(-3, -6) * e, Vector2(6, 12) * e), tinta)
			draw_set_transform(Vector2.ZERO)
			draw_circle(c, 6.0 * e, tinta)
		Simbolo.RACHADURA:
			for i in 3:
				var x := -14.0 + i * 13.0
				_poligono(c, e, [Vector2(x - 6, 16), Vector2(x + 2, -4 - i * 7), Vector2(x + 7, 16)], tinta)
		Simbolo.MURO:
			for l in 3:
				for k in 2:
					draw_rect(Rect2(c + Vector2(-19 + k * 20, -16 + l * 11) * e, Vector2(17 if (l + k) % 2 else 18, 9) * e), tinta)
		Simbolo.MONTANHA:
			_poligono(c, e, [Vector2(-22, 16), Vector2(-7, -16), Vector2(2, 2), Vector2(9, -7), Vector2(22, 16)], tinta)
		Simbolo.METEORO:
			draw_circle(c + Vector2(-6, 8) * e, 10.0 * e, tinta)
			for i in 3:
				draw_line(c + Vector2(-1 + i * 4, -6 + i * 6) * e, c + Vector2(9 + i * 5, -20 + i * 8) * e, tinta, 3.5 * e, true)
		Simbolo.GOLEM:
			draw_rect(Rect2(c + Vector2(-5, -20) * e, Vector2(10, 9) * e), tinta)
			draw_rect(Rect2(c + Vector2(-11, -9) * e, Vector2(22, 15) * e), tinta)
			for s in [-1, 1]:
				draw_rect(Rect2(c + Vector2(-4 + 17 * s, -9) * e, Vector2(8, 20) * e), tinta)
				draw_rect(Rect2(c + Vector2(-4 + 6 * s, 8) * e, Vector2(8, 11) * e), tinta)
		Simbolo.ADAGA:
			_poligono(c, e, [Vector2(17, -17), Vector2(9, 1), Vector2(-1, 9), Vector2(-9, 1), Vector2(-1, -9)], tinta)
			draw_line(c + Vector2(-6, 6) * e, c + Vector2(-16, 16) * e, tinta, 5.0 * e, true)
		Simbolo.INVISIVEL:
			for i in 8:
				draw_arc(c, 17.0 * e, i * TAU / 8.0, i * TAU / 8.0 + 0.45, 6, tinta, 3.5 * e, true)
			draw_circle(c + Vector2(0, -6) * e, 5.0 * e, tinta)
			_poligono(c, e, [Vector2(-8, 11), Vector2(-5, 1), Vector2(5, 1), Vector2(8, 11)], tinta)
		Simbolo.CLARAO:
			draw_circle(c, 8.0 * e, tinta)
			for i in 8:
				var para := Vector2.from_angle(i * TAU / 8.0)
				draw_line(c + para * 12.0 * e, c + para * 20.0 * e, tinta, 3.5 * e, true)
		Simbolo.SOMBRA:
			for i in 2:
				var x := -7.0 + i * 14.0
				var tom := Color(tinta, tinta.a * (0.45 if i == 0 else 1.0))
				draw_circle(c + Vector2(x, -10) * e, 7.0 * e, tom)
				_poligono(c, e, [Vector2(x - 10, 18), Vector2(x - 7, 0), Vector2(x + 7, 0), Vector2(x + 10, 18)], tom)
		Simbolo.ESPADA:
			_poligono(c, e, [Vector2(19, -20), Vector2(17, -11), Vector2(-5, 11), Vector2(-10, 6), Vector2(11, -16)], tinta)
			draw_line(c + Vector2(-14, 1) * e, c + Vector2(-1, 14) * e, tinta, 4.5 * e, true)
			draw_line(c + Vector2(-9, 9) * e, c + Vector2(-17, 17) * e, tinta, 5.0 * e, true)
		Simbolo.ESFERA:
			draw_circle(c, 9.0 * e, tinta)
			for i in 3:
				draw_arc(c, 17.0 * e, i * TAU / 3.0, i * TAU / 3.0 + 1.3, 12, tinta, 3.5 * e, true)
		Simbolo.TEMPESTADE:
			_raio(c + Vector2(0, -4) * e, e * 0.85, tinta)
			draw_arc(c + Vector2(0, 14) * e, 16.0 * e, 0.25, PI - 0.25, 20, tinta, 3.0 * e, true)
		Simbolo.RUGIDO:
			for i in 3:
				draw_arc(c + Vector2(-16, 0) * e, (10.0 + i * 11.0) * e, -0.75, 0.75, 16, tinta, 4.5 * e, true)
		Simbolo.CONTRAGOLPE:
			for s in [-1, 1]:
				draw_line(c + Vector2(-15 * s, 15) * e, c + Vector2(15 * s, -17) * e, tinta, 4.5 * e, true)
				draw_line(c + Vector2(-15 * s, 5) * e, c + Vector2(-6 * s, 14) * e, tinta, 3.5 * e, true)
		Simbolo.CIRCUITO:
			var pontos := PackedVector2Array()
			for v: Vector2 in [Vector2(-17, 14), Vector2(-9, -15), Vector2(3, 9), Vector2(10, -12), Vector2(18, 12), Vector2(-17, 14)]:
				pontos.append(c + v * e)
			draw_polyline(pontos, tinta, 3.5 * e, true)
			for v: Vector2 in [Vector2(-9, -15), Vector2(10, -12), Vector2(3, 9)]:
				draw_circle(c + v * e, 4.0 * e, tinta)
		Simbolo.CABO:
			draw_circle(c + Vector2(-14, 13) * e, 5.0 * e, tinta)
			draw_polyline(PackedVector2Array([c + Vector2(-14, 13) * e, c + Vector2(-3, 6) * e, c + Vector2(-4, -2) * e, c + Vector2(8, -8) * e]), tinta, 4.0 * e, true)
			_poligono(c, e, [Vector2(19, -18), Vector2(3, -13), Vector2(14, -3)], tinta)
		Simbolo.CURA:
			draw_rect(Rect2(c + Vector2(-6, -18) * e, Vector2(12, 36) * e), tinta)
			draw_rect(Rect2(c + Vector2(-18, -6) * e, Vector2(36, 12) * e), tinta)
		Simbolo.MALDICAO:
			draw_circle(c + Vector2(0, -4) * e, 14.0 * e, tinta)
			draw_rect(Rect2(c + Vector2(-8, 7) * e, Vector2(16, 11) * e), tinta)
			for s in [-1, 1]:
				draw_circle(c + Vector2(6 * s, -4) * e, 4.0 * e, Color(0.05, 0.08, 0.12, tinta.a))
		Simbolo.PASSO:
			for i in 3:
				draw_circle(c + Vector2(-13 + i * 12, 6 - i * 5) * e, (4.0 + i * 3.0) * e, Color(tinta, tinta.a * (0.35 + 0.3 * i)))
		Simbolo.PRISMA:
			_poligono(c, e, [Vector2(0, -21), Vector2(9, -8), Vector2(9, 8), Vector2(0, 21), Vector2(-9, 8), Vector2(-9, -8)], tinta)
			for s in [-1, 1]:
				draw_line(c + Vector2(15 * s, -10) * e, c + Vector2(15 * s, 10) * e, tinta, 3.5 * e, true)
		Simbolo.NOTA:
			for s in [-1, 1]:
				draw_circle(c + Vector2(-4 + 10 * s, 13) * e, 5.5 * e, tinta)
				draw_line(c + Vector2(10 * s, 13) * e, c + Vector2(10 * s, -14) * e, tinta, 3.5 * e, true)
			draw_line(c + Vector2(-11, -14) * e, c + Vector2(11, -14) * e, tinta, 7.0 * e, true)
		Simbolo.PALCO:
			var estrela := PackedVector2Array()
			for i in 10:
				estrela.append(c + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (20.0 if i % 2 == 0 else 8.5) * e)
			draw_colored_polygon(estrela, tinta)
		Simbolo.ATRACAO:
			draw_circle(c + Vector2(-13, 0) * e, 7.0 * e, tinta)
			for i in 2:
				var x := 2.0 + i * 10.0
				draw_polyline(PackedVector2Array([c + Vector2(x + 7, -10) * e, c + Vector2(x, 0) * e, c + Vector2(x + 7, 10) * e]), tinta, 4.0 * e, true)
		Simbolo.LEVITAR:
			_poligono(c, e, [Vector2(0, -21), Vector2(12, -7), Vector2(4, -7), Vector2(4, 6), Vector2(-4, 6), Vector2(-4, -7), Vector2(-12, -7)], tinta)
			draw_arc(c + Vector2(0, 6) * e, 14.0 * e, 0.3, PI - 0.3, 20, tinta, 3.5 * e, true)
		Simbolo.CAMPO:
			draw_arc(c + Vector2(0, 14) * e, 20.0 * e, PI, TAU, 32, tinta, 3.0 * e, true)
			for i in 3:
				draw_circle(c + Vector2(-9 + i * 9, 6 - (i % 2) * 8) * e, 3.5 * e, tinta)
		Simbolo.GRAVIDADE:
			draw_circle(c, 7.0 * e, tinta)
			for i in 4:
				var para := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
				draw_line(c + para * 11.0 * e, c + para * 21.0 * e, tinta, 4.0 * e, true)
			draw_arc(c, 15.0 * e, 0, TAU, 32, Color(tinta, tinta.a * 0.6), 2.5 * e, true)
		Simbolo.TAMBOR:
			draw_rect(Rect2(c + Vector2(-15, -1) * e, Vector2(30, 19) * e), tinta)
			draw_line(c + Vector2(-17, -3) * e, c + Vector2(17, -3) * e, tinta, 3.0 * e, true)
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(4 * s, -7) * e, c + Vector2(17 * s, -20) * e, tinta, 3.0 * e, true)
				draw_circle(c + Vector2(4 * s, -7) * e, 3.0 * e, tinta)
		Simbolo.BANDO:
			for i in 3:
				var p := c + Vector2(-13 + i * 13, 3 if i == 1 else -3) * e
				draw_circle(p + Vector2(0, -8) * e, 5.0 * e, tinta)
				_poligono(p, e, [Vector2(-5, -1), Vector2(5, -1), Vector2(4, 14), Vector2(-4, 14)], tinta)
		Simbolo.RENASCER:
			draw_arc(c + Vector2(0, 14) * e, 18.0 * e, PI, TAU, 24, tinta, 3.0 * e, true)
			_poligono(c, e, [Vector2(0, -21), Vector2(11, -8), Vector2(4, -8), Vector2(4, 10), Vector2(-4, 10), Vector2(-4, -8), Vector2(-11, -8)], tinta)
		Simbolo.PEDRADA:
			_poligono(c, e, [Vector2(2, -9), Vector2(14, -10), Vector2(20, 1), Vector2(13, 12), Vector2(2, 10), Vector2(-3, 0)], tinta)
			for i in 3:
				draw_line(c + Vector2(-20 + i * 2, -7 + i * 8) * e, c + Vector2(-8, -7 + i * 8) * e, tinta, 3.5 * e, true)


func _poligono(c: Vector2, e: float, pontos: Array, tinta: Color) -> void:
	var p := PackedVector2Array()
	for v: Vector2 in pontos:
		p.append(c + v * e)
	draw_colored_polygon(p, tinta)


func _raio(c: Vector2, e: float, tinta: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(4, -20) * e, c + Vector2(-11, 3) * e, c + Vector2(-1, 3) * e,
		c + Vector2(-4, 20) * e, c + Vector2(11, -4) * e, c + Vector2(1, -4) * e]), tinta)
