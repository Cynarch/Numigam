extends Node2D
## A camada 2D mantém as letras nítidas mesmo com resolução 3D reduzida.
const FONTE := preload("res://fontes/BarlowCondensed-BlackItalic.ttf")
const FUNDO := Color("071429ee")
const VERDE := Color("40ffb5")
const CORAL := Color("ff5364")

var aliado_mirado: Jogador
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
	var centro := get_viewport_rect().get_center()
	var ocupadas: Array[Rect2] = [Rect2(centro - Vector2(17, 17), Vector2(34, 34))]
	var foco: Jogador
	var origem := Vector2.ZERO
	var menor := 105.0 * 105.0
	var visiveis: Array[Jogador] = []
	for j: Jogador in jogo.jogadores.get_children():
		var amigo := time != 0 and j.time == time
		if not j.marca_vida.visible or (not amigo and not j.placa_livre):
			continue
		var mundo := j.marca_vida.global_position
		if not camera.is_position_in_frustum(mundo):
			continue
		visiveis.append(j)
		var peito := mundo.lerp(j.global_position, 0.45)
		var distancia := camera.unproject_position(peito).distance_squared_to(centro)
		if distancia < menor:
			menor = distancia
			foco = j

	# O alvo tem prioridade quando dois personagens se cruzam.
	if is_instance_valid(aliado_mirado) and visiveis.has(aliado_mirado):
		foco = aliado_mirado
	if foco:
		visiveis.erase(foco)
		visiveis.push_front(foco)
	for j in visiveis:
		var mundo := j.marca_vida.global_position
		var ponto := camera.unproject_position(mundo).round()
		var amigo := time != 0 and j.time == time
		var longe := camera.global_position.distance_squared_to(mundo) > 225.0
		var largura := 72 if j == foco else (44 if longe else 58)
		var altura := 5 if j == foco else 3
		var barra := Rect2(ponto.x - largura * 0.5, ponto.y - altura - 4, largura, altura)
		if barra.grow(2).intersects(ocupadas[0]):
			barra.position.y = centro.y - 21 - altura
		if _sobrepoe(barra.grow(2), ocupadas):
			continue
		ocupadas.append(barra.grow(2))
		if j == foco:
			origem = Vector2(ponto.x, barra.position.y - 5)
		var total := float(maxi(j.heroi.vida_maxima, j.vida + j.escudo))
		var vida := roundf(largura * maxi(0, j.vida) / total)
		draw_rect(barra.grow(1), FUNDO)
		draw_rect(Rect2(barra.position, Vector2(vida, altura)), VERDE if amigo else CORAL)
		if j.escudo > 0:
			var extra := roundf(largura * j.escudo / total)
			draw_rect(Rect2(barra.position + Vector2(vida, 0), Vector2(extra, altura)), Color("61caff") if amigo else Color("ffd259"))

	if origem != Vector2.ZERO:
		var nome := foco.nome_exibido().trim_prefix("Bot ").to_upper()
		if nome.length() > 15:
			nome = nome.left(14) + "…"
		var largura := ceilf(FONTE.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
		origem.x -= roundf(largura * 0.5)
		if not _sobrepoe(Rect2(origem - Vector2(2, 15), Vector2(largura + 4, 17)), ocupadas):
			draw_string_outline(FONTE, origem, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, FUNDO)
			draw_string(FONTE, origem, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, VERDE if foco == aliado_mirado else Color.WHITE)


func _sobrepoe(area: Rect2, ocupadas: Array[Rect2]) -> bool:
	for outra in ocupadas:
		if area.intersects(outra):
			return true
	return false
