class_name Alvo
extends AnimatableBody3D
## Alvo de treino. Cai ao perder toda a vida e levanta sozinho.

const altura_critico := 1.45

@export var vida_maxima := 100
@export var tempo_para_levantar := 2.5
## Distância que o alvo percorre de um lado para o outro (0 = parado).
@export var deslocamento := Vector3.ZERO
@export var velocidade := 1.0

@onready var visual: Node3D = $Visual

# Enviados pela rede pelo nó Sincronizador.
var rede_posicao := Vector3.ZERO
var derrubado := false

var _vida := 0
var _origem := Vector3.ZERO
var _tempo := 0.0
var _recuo := Vector3.ZERO


func _ready() -> void:
	add_to_group("alvos")
	_vida = vida_maxima
	_origem = position
	rede_posicao = position


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		if not derrubado:
			_tempo += delta
		_recuo = _recuo.lerp(Vector3.ZERO, 1.0 - exp(-2.5 * delta))
		rede_posicao = _origem + deslocamento * sin(_tempo * velocidade) + _recuo
		position = rede_posicao
	else:
		position = position.lerp(rede_posicao, 1.0 - exp(-20.0 * delta))
	var inclinacao := -PI / 2.0 if derrubado else 0.0
	visual.rotation.x = lerp_angle(visual.rotation.x, inclinacao, 1.0 - exp(-14.0 * delta))
	$Colisao.disabled = derrubado


## Executada só no host. Devolve o dano sofrido (0 = nenhum).
func receber_dano(dano: int) -> int:
	if derrubado:
		return 0
	_vida -= dano
	if _vida <= 0:
		derrubado = true
		get_tree().create_timer(tempo_para_levantar).timeout.connect(_levantar)
	return dano


## Executada só no host: escorrega para trás e volta.
func recuar(impulso: Vector3) -> void:
	_recuo = Vector3(impulso.x, 0, impulso.z) * 0.12


func foi_derrotado() -> bool:
	return derrubado


func _levantar() -> void:
	_vida = vida_maxima
	derrubado = false
