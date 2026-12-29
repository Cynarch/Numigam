class_name MiniLazaro
extends CharacterBody3D
## Um mini-Lázaro: corre até o adversário mais próximo e bate nele com as baquetas.
## Existe em todos os PCs, mas só o host decide aonde ele vai e em quem bate (ver scripts/bando.gd).

const altura_critico := 99.0  # sem ponto fraco
const TAMANHO := 0.38
const ALTURA := 0.68
const CAMADA := 2             # não esbarra em jogadores nem atrapalha a mira deles
const VELOCIDADE := 7.2
const GRAVIDADE := 17.0

var dono := 0
var time := 0
var vida := 35
var restante := 12.0          # segundos até ir embora
var dano := 7
var ritmo := 0.9
var cura := 2
var animado := 0.0            # segundos batendo mais rápido por causa do tambor
var lugar := 0                # posição dele na turma, para não andarem um dentro do outro

# Recebidos do host.
var rede_posicao := Vector3.ZERO
var rede_giro := 0.0

# Usados só no host.
var alvo: Node3D
var espera := 0.5
var caminho := PackedVector3Array()
var pensar_em := 0.0

var _modelo: ModeloLazaro
var _antes := Vector3.ZERO
var _inimigo := false


static func criar(dados: Dictionary) -> MiniLazaro:
	var m := MiniLazaro.new()
	m.name = dados.nome
	for campo: String in ["dono", "time", "vida", "dano", "ritmo", "cura", "lugar"]:
		m.set(campo, dados[campo])
	m.restante = dados.tempo
	m.position = dados.pos
	m.rotation.y = dados.giro
	m.rede_posicao = dados.pos
	m.rede_giro = dados.giro
	return m


func _ready() -> void:
	add_to_group("minis")
	collision_layer = CAMADA
	collision_mask = 1
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.17
	capsula.height = ALTURA
	var colisao := CollisionShape3D.new()
	colisao.shape = capsula
	colisao.position.y = ALTURA / 2.0
	add_child(colisao)
	_modelo = (load("res://cenas/herois/lazaro.tscn") as PackedScene).instantiate()
	_modelo.scale = Vector3.ONE * TAMANHO
	add_child(_modelo)
	_antes = position
	# Sai do chão crescendo.
	_modelo.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_modelo, "scale", Vector3.ONE * TAMANHO, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		if position.distance_to(rede_posicao) > 4.0:
			position = rede_posicao
		var peso := 1.0 - exp(-18.0 * delta)
		position = position.lerp(rede_posicao, peso)
		rotation.y = lerp_angle(rotation.y, rede_giro, peso)
	var v := (position - _antes) / delta
	_antes = position
	# As pernas são curtas: dá mais passos para a mesma distância.
	var plano := Vector3(v.x, 0, v.z).limit_length(VELOCIDADE * 1.3)
	_modelo.animar(global_basis.inverse() * plano * 1.5, absf(v.y) < 3.0, 0.0, false, delta)


## É de `quem` ou do time dele?
func do_lado_de(quem: Jogador) -> bool:
	return quem.id() == dono or time != 0 and time == quem.time


## Executada só no host.
func receber_dano(quanto: int) -> int:
	if foi_derrotado():
		return 0
	vida = maxi(vida - quanto, 0)
	return quanto


func foi_derrotado() -> bool:
	return vida <= 0


func bater(duracao: float) -> void:
	_modelo.golpear("basico", duracao)


## Fica avermelhado para os adversários do dono, como os heróis.
func mostrar_lado(eu: Jogador) -> void:
	var inimigo := eu != null and not do_lado_de(eu)
	if inimigo != _inimigo:
		_inimigo = inimigo
		_modelo.marcar_inimigo(inimigo)
