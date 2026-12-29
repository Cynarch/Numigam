class_name ModeloFaisca
extends ModeloHeroi
## Animação de Esfaki Ador: corre curvada, com as garras soltas, e rasga alternando as mãos.

@onready var braco_e: Node3D = $Tronco/Bracos/BracoE
@onready var braco_d: Node3D = $Tronco/Bracos/BracoD

var _lado := 1.0
var _bola: MeshInstance3D


func golpear(tipo: String, duracao: float) -> void:
	super(tipo, duracao)
	_lado = -_lado


## Na ultimate ele corre encolhido dentro de uma bola de raio.
func _virar_raio(ligado: bool) -> void:
	if _bola == null:
		var malha := SphereMesh.new()
		malha.radius = 0.85
		malha.height = 1.7
		malha.material = Efeitos.brilho(Color(0.55, 0.88, 1.0, 0.38))
		_bola = MeshInstance3D.new()
		_bola.mesh = malha
		_bola.position.y = 0.85
		_bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bola)
	_bola.visible = ligado
	if ligado:
		_bola.scale = Vector3.ONE * (1.0 + 0.1 * sin(_tempo * 40.0))
		tronco.rotation.x -= 0.6
		tronco.position.y -= 0.12


func _giro_do_golpe() -> float:
	return 0.8 * sin(_soco * PI) * _lado if _golpe_atual == "basico" else 0.0


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	tronco.rotation.x -= 0.18 + 0.2 * _forca
	cabeca.rotation.x = mira * 0.7 - tronco.rotation.x
	bracos.rotation.x = mira * 0.5 - tronco.rotation.x * 0.6
	# Correndo, os braços vão para trás.
	braco_e.rotation = Vector3(-0.9 * _forca + sin(_passo) * 0.2 * _forca, 0, -0.12)
	braco_d.rotation = Vector3(-0.9 * _forca - sin(_passo) * 0.2 * _forca, 0, 0.12)
	_virar_raio(em_ultimate)
	if _soco <= 0.0:
		return
	var t := 1.0 - _soco
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.7, 1.0, t))
	match _golpe_atual:
		"basico":
			var braco := braco_d if _lado > 0.0 else braco_e
			var corte := smoothstep(0.15, 0.5, t)
			braco.rotation = braco.rotation.lerp(Vector3(lerpf(1.9, 0.5, corte), 0, lerpf(0.5, -0.6, corte) * _lado), ativo)
		"arrancada":
			braco_e.rotation = Vector3(1.3, 0, 0.2) * ativo
			braco_d.rotation = Vector3(1.3, 0, -0.2) * ativo
		"f":
			braco_e.rotation = braco_e.rotation.lerp(Vector3(1.25, 0, 0.3), ativo)
			braco_d.rotation = braco_d.rotation.lerp(Vector3(1.25, 0, -0.3), ativo)
