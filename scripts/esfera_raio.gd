class_name EsferaRaio
extends Node3D
## Esfera de tempestade de Arc Predonius. É só o visual: quem dá o dano é o host, em Poderes.

var de := Vector3.ZERO
var para := Vector3.ZERO
var velocidade := 5.0
var tempo := 4.0
var cor := Color.WHITE
var _idade := 0.0
var _faisca := 0.0
var _miolo: MeshInstance3D


## Onde a esfera está depois de `idade` segundos. O host usa a mesma conta.
static func lugar(de_onde: Vector3, ate: Vector3, rapidez: float, idade: float) -> Vector3:
	return de_onde.move_toward(ate, rapidez * idade)


func _ready() -> void:
	position = de
	_miolo = _bola(0.32, Color(cor.lightened(0.5), 1.0))
	_bola(0.55, Color(cor, 0.3))
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 2.5
	luz.omni_range = 6.0
	add_child(luz)


func _bola(raio: float, tinta: Color) -> MeshInstance3D:
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = 20
	malha.rings = 10
	malha.material = Efeitos.brilho(tinta)
	var b := MeshInstance3D.new()
	b.mesh = malha
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b


func _physics_process(delta: float) -> void:
	_idade += delta
	if _idade > tempo:
		Efeitos.clarao(get_parent(), global_position, 1.6, cor)
		queue_free()
		return
	position = lugar(de, para, velocidade, _idade)
	_miolo.scale = Vector3.ONE * (1.0 + 0.15 * sin(_idade * 25.0))
	_faisca -= delta
	if _faisca <= 0.0:
		_faisca = 0.07
		var ponta := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.8, 1.4)
		Efeitos.raio(get_parent(), global_position, global_position + ponta, cor.lightened(0.3))
