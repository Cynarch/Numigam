class_name ModeloHeroi
extends Node3D
## Base que anima os heróis por código: passos, mira e brilho da ultimate.
## Peças com nome começando em "Cor" recebem a cor do jogador; em "Luz", brilham.

@onready var tronco: Node3D = $Tronco
@onready var cabeca: Node3D = $Tronco/CabecaVisual
@onready var bracos: Node3D = $Tronco/Bracos
## Cor dos raios da ultimate.
@export var cor_raios := Color("a8ecff")

@onready var ponta: Marker3D = get_node_or_null("Tronco/Bracos/Arma/PontaDoCano")
@onready var perna_e: Node3D = $PernaE
@onready var perna_d: Node3D = $PernaD

var _luz: StandardMaterial3D
var _raios: MeshInstance3D
var _malha_raios := ImmediateMesh.new()
var _altura_tronco := 0.0
var _passo := 0.0
var _forca := 0.0
var _tempo := 0.0
var _troca_raio := 0.0
var _soco := 0.0
var _duracao_golpe := 0.36
var _golpe_atual := ""
var _mat_estado: StandardMaterial3D
var _estado := 0
var _inimigo := false

## Uma só camada vermelha para todos os inimigos.
static var economizar_passes := false
static var _mat_inimigo: ShaderMaterial


func _ready() -> void:
	add_to_group("modelos_ativos")
	_altura_tronco = tronco.position.y
	for peca: MeshInstance3D in find_children("Luz*", "MeshInstance3D"):
		if _luz == null:
			_luz = peca.mesh.surface_get_material(0).duplicate()
		peca.material_override = _luz
	_raios = MeshInstance3D.new()
	_raios.mesh = _malha_raios
	_raios.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor_raios
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_raios.material_override = m
	add_child(_raios)


func pintar(cor: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.45
	for peca: MeshInstance3D in find_children("Cor*", "MeshInstance3D"):
		peca.material_override = m


## `velocidade` é local ao personagem: -Z para a frente, X para o lado.
func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	_tempo += delta
	var plano := Vector2(velocidade.x, velocidade.z).length()
	_forca = lerpf(_forca, clampf(plano / 6.5, 0.0, 1.3) if no_chao else 0.0, 1.0 - exp(-12.0 * delta))
	var sentido := 1.0 if velocidade.z <= 0.5 else -1.0
	_passo += plano * delta * 1.7 * sentido

	_mover_perna(perna_e, sin(_passo), cos(_passo), no_chao, delta)
	_mover_perna(perna_d, -sin(_passo), -cos(_passo), no_chao, delta)

	var respiro := sin(_tempo * 2.2) * 0.008
	tronco.position.y = _altura_tronco + respiro - absf(sin(_passo)) * 0.05 * _forca
	tronco.rotation.x = clampf(velocidade.z * 0.018, -0.3, 0.2)
	# Soco: o tronco gira e leva o braço esquerdo para a frente.
	_soco = maxf(_soco - delta / _duracao_golpe, 0.0)
	tronco.rotation.y = _giro_do_golpe()
	tronco.rotation.z = clampf(-velocidade.x * 0.012, -0.2, 0.2)
	bracos.rotation.x = mira - tronco.rotation.x
	cabeca.rotation.x = mira * 0.7 - tronco.rotation.x
	cabeca.rotation.z = 0.0

	_brilhar(em_ultimate, delta)


## Luzes fortes e raios em volta do corpo durante a ultimate.
func _brilhar(em_ultimate: bool, delta: float) -> void:
	if _luz:
		_luz.emission_energy_multiplier = 2.6 + sin(_tempo * 30.0) if em_ultimate else 1.0
	_raios.visible = em_ultimate
	if em_ultimate:
		_troca_raio -= delta
		if _troca_raio <= 0.0:
			_troca_raio = 0.05
			_desenhar_raios()


func golpear(tipo: String, duracao: float) -> void:
	_soco = 1.0
	_golpe_atual = tipo
	_duracao_golpe = maxf(duracao, 0.1)


func _giro_do_golpe() -> float:
	return -1.0 * sin(_soco * PI)


## Balança o corpo com os braços para cima. Chamada depois de animar().
func dancar() -> void:
	var t := _tempo * 8.0
	tronco.rotation.y = sin(t) * 0.7
	tronco.rotation.z = sin(t) * 0.25
	tronco.position.y = _altura_tronco - absf(sin(t)) * 0.12
	bracos.rotation.x = 2.3 + sin(t * 2.0) * 0.4
	cabeca.rotation.z = sin(t * 2.0) * 0.3
	perna_e.rotation.x = maxf(sin(t), 0.0) * 0.9
	perna_d.rotation.x = maxf(-sin(t), 0.0) * 0.9


## Casca dourada com escudo, azulada quando está lento, branca quando invisível (só os aliados veem).
func mostrar_estado(com_escudo: bool, lento: bool, oculto := false, amaldicoado := false) -> void:
	var novo := 3 if oculto else (4 if amaldicoado else 2 if com_escudo else (1 if lento else 0))
	if novo == _estado:
		return
	_estado = novo
	if _mat_estado == null:
		_mat_estado = StandardMaterial3D.new()
		_mat_estado.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_estado.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_estado.albedo_color = Color(1.0, 0.8, 0.25, 0.35) if com_escudo else Color(0.35, 0.7, 1.0, 0.35)
	if amaldicoado:
		_mat_estado.albedo_color = Color(0.5, 0.15, 0.95, 0.45)
	if oculto:
		_mat_estado.albedo_color = Color(1, 1, 1, 0.75)
	_vestir()


## Deixa o corpo levemente avermelhado. Só na tela de quem é adversário dele.
func marcar_inimigo(valor: bool) -> void:
	if valor == _inimigo:
		return
	_inimigo = valor
	if _mat_inimigo == null:
		_mat_inimigo = ShaderMaterial.new()
		_mat_inimigo.shader = load("res://materiais/inimigo.gdshader")
	_vestir()


## O estado (escudo, lentidão...) e o tom de inimigo podem aparecer juntos.
func _vestir() -> void:
	var camada: Material = _mat_inimigo if _inimigo and not economizar_passes else null
	if _estado > 0:
		_mat_estado.next_pass = camada
		camada = _mat_estado
	for peca: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if peca != _raios:
			peca.material_overlay = camada


func _mover_perna(perna: Node3D, balanco: float, subida: float, no_chao: bool, delta: float) -> void:
	var joelho: Node3D = perna.get_node("Joelho")
	var alvo_quadril := balanco * 0.75 * _forca
	var alvo_joelho := -maxf(subida, 0.0) * 1.1 * _forca
	if not no_chao:
		alvo_quadril = 0.55 if perna == perna_e else 0.1
		alvo_joelho = -0.95
	var peso := 1.0 - exp(-25.0 * delta)
	perna.rotation.x = lerpf(perna.rotation.x, alvo_quadril, peso)
	joelho.rotation.x = lerpf(joelho.rotation.x, alvo_joelho, peso)


## Pequenos raios em volta do corpo durante a Sobrecarga.
func _desenhar_raios() -> void:
	_malha_raios.clear_surfaces()
	_malha_raios.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var ang := randf() * TAU
		var y := randf_range(0.2, 1.7)
		var p := Vector3(cos(ang) * 0.42, y, sin(ang) * 0.42)
		for s in 4:
			ang += randf_range(-0.5, 0.5)
			y += randf_range(-0.16, 0.16)
			var r := randf_range(0.36, 0.55)
			var q := Vector3(cos(ang) * r, y, sin(ang) * r)
			var l := Vector3(0, 0.014, 0)
			for v: Vector3 in [p - l, p + l, q + l, p - l, q + l, q - l]:
				_malha_raios.surface_add_vertex(v)
			p = q
	_malha_raios.surface_end()
