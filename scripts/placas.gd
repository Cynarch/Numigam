extends Node2D
## A camada 2D mantém as letras nítidas mesmo com resolução 3D reduzida.
const FONTE := preload("res://fontes/BarlowCondensed-BlackItalic.ttf")
const FUNDO := Color("060e20")
# Base, início e fim da sequência, reflexo e nome.
const GELO := {
	"base": Color("09293f"), "inicio": Color("2998bf"), "fim": Color("94ecff"),
	"luz": Color("dafaff"), "nome": Color("afeaff")
}
const BRASA := {
	"base": Color("3c132c"), "inicio": Color("cc4365"), "fim": Color("ffa066"),
	"luz": Color("ffe1ac"), "nome": Color("ffbc99")
}

# Um atlas compartilhado pelos dez segmentos de cada equipe.
# A textura permanece fixa no bloco, inclusive quando a vida diminui.
var _textura: ImageTexture
var aliado_mirado: Jogador
@onready var jogo := get_parent().get_parent() as Jogo


func _ready() -> void:
	var atlas := Image.create(60, 12, false, Image.FORMAT_RGBA8)
	for i in range(10):
		var gelo: Color = GELO.inicio.lerp(GELO.fim, i / 9.0)
		var brasa: Color = BRASA.inicio.lerp(BRASA.fim, i / 9.0)
		for y in range(6):
			for x in range(6):
				# Facetas triangulares alternam a direção da luz.
				var u := x if i % 2 == 0 else 5 - x
				var face := gelo.lightened(0.35) if u + y < 5 else gelo.darkened(0.16)
				if u == y:
					face = GELO.luz
				elif u < y:
					face = face.lerp(gelo, 0.65)
				atlas.set_pixel(6 * i + x, y, face)
				# Veios quentes com pequenas bifurcações sobre o fundo vinho.
				var veio := (i * 3 + y + (1 if y == 3 else 0)) % 6
				var quente := brasa.darkened(0.16) if x < veio else brasa
				if x == veio or (y == 2 and x == veio + 1):
					quente = brasa.lerp(BRASA.luz, 0.78)
				atlas.set_pixel(6 * i + x, y + 6, quente)
	_textura = ImageTexture.create_from_image(atlas)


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
		var passo := 8 if j == foco else (6 if longe else 7)
		var largura := passo * 10 - 2
		var altura := 5 if longe and j != foco else 6
		var barra := Rect2(ponto.x - largura * 0.5, ponto.y - altura - 20, largura, altura)
		if barra.grow(2).intersects(ocupadas[0]):
			barra.position.y = centro.y - 36 - altura
		if _sobrepoe(barra.grow(2), ocupadas):
			continue
		ocupadas.append(barra.grow(2))
		var paleta := GELO if amigo else BRASA
		var total := float(maxi(j.heroi.vida_maxima, j.vida + j.escudo))
		var vida := 10.0 * maxi(0, j.vida) / total
		var protegido := vida + 10.0 * j.escudo / total
		var escudo := Color("c5baff") if amigo else Color("ffe571")
		# Cada bloco tem fundo próprio, com dois pixels livres até o próximo.
		var bloco := passo - 2
		# Inclinações opostas distinguem as equipes mesmo sem a cor.
		var lado := 1.0 if amigo else -1.0
		var eixo := Vector2(-2.0 * lado / (altura + 2), 1)
		draw_set_transform_matrix(Transform2D(Vector2.RIGHT, eixo, barra.position + Vector2(lado, 0)))
		for i in range(10):
			var p := Vector2(i * passo, 0)
			var hp := roundf(bloco * clampf(vida - i, 0.0, 1.0))
			var fim := roundf(bloco * clampf(protegido - i, 0.0, 1.0))
			draw_rect(Rect2(p - Vector2.DOWN, Vector2(bloco, altura + 2)), paleta.base)
			if hp > 0:
				var recorte := Rect2(i * 6, 0 if amigo else 6, hp, altura)
				draw_texture_rect_region(_textura, Rect2(p, recorte.size), recorte)
			if fim > hp:
				draw_rect(Rect2(p + Vector2(hp, 0), Vector2(fim - hp, altura)), escudo)

			if fim > 0:
				draw_rect(Rect2(p, Vector2(fim, 1)), paleta.luz)
				draw_rect(Rect2(p + Vector2(0, altura - 1), Vector2(fim, 1)), Color(paleta.base, 0.42))
		draw_set_transform_matrix(Transform2D.IDENTITY)

		var tamanho := 14 if j == foco else 13
		var nome := j.nome_exibido().trim_prefix("Bot ").to_upper()
		if nome.length() > 14:
			nome = nome.left(13) + "…"
		var texto := ceilf(FONTE.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x)
		var origem := Vector2(ponto.x - roundf(texto * 0.5), barra.end.y + tamanho + 1)
		var area := Rect2(origem.x - 2, barra.end.y + 2, texto + 4, tamanho + 2)
		if not _sobrepoe(area, ocupadas):
			ocupadas.append(area)
			draw_string_outline(FONTE, origem, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 4, FUNDO)
			draw_string(FONTE, origem, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, paleta.nome)


func _sobrepoe(area: Rect2, ocupadas: Array[Rect2]) -> bool:
	for outra in ocupadas:
		if area.intersects(outra):
			return true
	return false
