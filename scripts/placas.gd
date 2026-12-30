extends Node2D
## A camada 2D mantém as letras nítidas mesmo com resolução 3D reduzida.
const FONTE := preload("res://fontes/BarlowCondensed-BlackItalic.ttf")
const FUNDO := Color("071429ee")
const VERDE := Color("40ffb5")
const CORAL := Color("ff5364")

@onready var jogo := get_parent().get_parent() as Jogo


func _process(_delta: float) -> void:
	queue_redraw()


func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not jogo:
		return
	var agora := Time.get_ticks_msec()
	var time := jogo.meu_time()
	for j: Jogador in jogo.jogadores.get_children():
		if not j.marca_vida.visible or (time != 0 and j.time == time):
			continue
		if agora >= j.rever_placa and camera.is_position_in_frustum(j.marca_vida.global_position):
			j.placa_livre = jogo.linha_livre(camera.global_position, j.marca_nome.global_position)
			j.rever_placa = agora + 85


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not jogo:
		return
	var time := jogo.meu_time()
	var ocupadas: Array[Rect2] = []
	for j: Jogador in jogo.jogadores.get_children():
		var amigo := time != 0 and j.time == time
		if not j.marca_vida.visible or (not amigo and not j.placa_livre):
			continue
		var mundo := j.marca_vida.global_position
		if not camera.is_position_in_frustum(mundo):
			continue
		var ponto := camera.unproject_position(mundo).round()
		var longe := camera.global_position.distance_squared_to(mundo) > 225.0
		var largura := 88 if longe else 106
		var caixa := Rect2(ponto.x - largura / 2.0, ponto.y - 32, largura, 29)
		# Tenta primeiro o lugar mais próximo da cabeça, sem cobrir outro nome.
		var livre := false
		for nivel in range(3):
			caixa.position.y = ponto.y - 32 - nivel * 31
			livre = true
			for outra in ocupadas:
				if caixa.intersects(outra):
					livre = false
					break
			if livre:
				break
		if not livre:
			continue
		ocupadas.append(caixa)
		var cor := VERDE if amigo else CORAL
		var p := caixa.position
		var nome := j.nome_exibido().to_upper()
		var fonte := 15 if longe else 17
		if FONTE.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x > largura - 10:
			nome = nome.trim_prefix("BOT ")
			fonte = 13
			if FONTE.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x > largura - 10:
				nome = nome.left(12)
				while FONTE.get_string_size(nome + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x > largura - 10:
					nome = nome.left(-1)
				nome += "…"
		draw_rect(caixa, FUNDO)
		draw_rect(Rect2(p, Vector2(3, 19)), cor)
		draw_string(FONTE, p + Vector2(5, 16), nome, HORIZONTAL_ALIGNMENT_CENTER, largura - 10, fonte, Color.WHITE)
		var barra := Rect2(p + Vector2(2, 20), Vector2(largura - 4, 7))
		draw_rect(barra, Color("414b62"))
		var total := float(maxi(j.heroi.vida_maxima, j.vida + j.escudo))
		var vida := roundf(barra.size.x * maxi(0, j.vida) / total)
		draw_rect(Rect2(barra.position, Vector2(vida, 7)), cor)
		if j.escudo > 0:
			draw_rect(Rect2(barra.position + Vector2(vida, 0), Vector2(roundf(barra.size.x * j.escudo / total), 7)), Color("61caff") if amigo else Color("ffd259"))
		for i in range(1, 4):
			draw_rect(Rect2(barra.position + Vector2(roundf(barra.size.x * i / 4), 0), Vector2(1, 7)), Color("06142799"))
