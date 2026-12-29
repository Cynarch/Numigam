class_name ModeloEsqueleto
extends ModeloHeroi
## Base dos heróis cujo .glb tem esqueleto, mas não tem animações: anda, respira, mira e dança por código,
## girando os ossos. Cada herói estende este script e faz os próprios golpes em _golpe_no_corpo().
## Os ossos precisam ter os nomes do modelo do Lázaro (hips, spine, chest, upper_arm_L...).

@export var metros_por_ciclo := 2.6   # distância de dois passos
@export var balanco_perna := 0.72
@export var balanco_braco := 0.75
@export var dobra_da_perna := 1.0     # menor para quem usa saia longa: o joelho não atravessa o pano

const DEDOS: Array[String] = ["index", "middle", "ring", "pinky"]

@onready var _esqueleto: Skeleton3D = $Corpo.find_child("Skeleton3D")

var _ossos := {}                      # nome -> número
var _base := {}                       # número -> giro de descanso, com braços baixos e mãos na pose do herói
var _lado := 1.0
var _ar := 0.0
var _tornozelo := 0.1


func _ready() -> void:
	super()
	for i in _esqueleto.get_bone_count():
		_ossos[_esqueleto.get_bone_name(i)] = i
		_base[i] = Quaternion.IDENTITY
	_tornozelo = _esqueleto.get_bone_global_rest(_ossos["foot_L"]).origin.y
	_posar_maos()
	for lado: String in ["L", "R"]:
		for dedo in DEDOS + ["thumb"] as Array[String]:
			for parte in [1, 2]:
				var i: int = _ossos["%s_%d_%s" % [dedo, parte, lado]]
				_base[i] = _esqueleto.get_bone_pose_rotation(i)
		_base[_ossos["upper_arm_" + lado]] = Quaternion.from_euler(Vector3(0, 0, -0.5 if lado == "L" else 0.5))


## Cada herói põe aqui os dedos na pose de descanso.
func _posar_maos() -> void:
	pass


## Cada herói faz aqui os seus golpes. `t` vai de 0 a 1.
func _golpe_no_corpo(_t: float) -> void:
	pass


func golpear(tipo: String, duracao: float) -> void:
	super(tipo.get_slice(":", 0), duracao)
	_lado = -_lado


## `velocidade` é local ao personagem: -Z para a frente, X para o lado.
func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	_tempo += delta
	var plano := Vector2(velocidade.x, velocidade.z).length()
	_forca = lerpf(_forca, clampf(plano / 6.0, 0.0, 1.1) if no_chao else 0.0, 1.0 - exp(-12.0 * delta))
	_ar = lerpf(_ar, 0.0 if no_chao else 1.0, 1.0 - exp(-14.0 * delta))
	_passo += plano * delta / metros_por_ciclo * TAU * (1.0 if velocidade.z <= 0.5 else -1.0)
	_soco = maxf(_soco - delta / _duracao_golpe, 0.0)
	for i: int in _base:
		_esqueleto.set_bone_pose_rotation(i, _base[i])

	# Respira parado e balança andando.
	var respiro := sin(_tempo * 2.0) * 0.02
	_girar("spine", Vector3(0.12 * _forca - mira * 0.2 + respiro, sin(_passo) * 0.12 * _forca, 0))
	_girar("chest", Vector3(-mira * 0.25 - respiro, sin(_passo) * 0.12 * _forca, 0))
	_girar("neck", Vector3(-mira * 0.2 - 0.06 * _forca, -sin(_passo) * 0.12 * _forca, 0))
	_girar("head", Vector3(-mira * 0.2 - 0.06 * _forca, -sin(_passo) * 0.12 * _forca, 0))
	_perna("L", sin(_passo), cos(_passo))
	_perna("R", -sin(_passo), -cos(_passo))
	_braco("L", -sin(_passo) * balanco_braco * _forca + 0.08, 0.05 + 0.25 * _ar, 0.25 + 0.95 * _forca)
	_braco("R", sin(_passo) * balanco_braco * _forca + 0.08, 0.05 + 0.25 * _ar, 0.25 + 0.95 * _forca)
	if _soco > 0.0:
		_golpe_no_corpo(1.0 - _soco)
	_por_no_chao()
	_brilhar(em_ultimate, delta)


## Soma um giro ao osso. X negativo leva para a frente.
func _girar(osso: String, giro: Vector3) -> void:
	var i: int = _ossos[osso]
	_esqueleto.set_bone_pose_rotation(i, Quaternion.from_euler(giro) * _esqueleto.get_bone_pose_rotation(i))


## Ombro para a frente e para fora, e cotovelo dobrado, em radianos.
func _braco(lado: String, para_frente: float, para_fora: float, cotovelo: float) -> void:
	var s := 1.0 if lado == "L" else -1.0
	_girar("upper_arm_" + lado, Vector3(-para_frente, 0, para_fora * s))
	_dobrar("lower_arm_" + lado, cotovelo)


## Dobra o cotovelo ou o punho no eixo certo: o modelo foi feito com os braços abertos.
func _dobrar(osso: String, angulo: float) -> void:
	var i: int = _ossos[osso]
	var s := 1.0 if osso.ends_with("L") else -1.0
	_esqueleto.set_bone_pose_rotation(i,
		Quaternion(Vector3(-0.788, -0.616 * s, 0).normalized(), angulo) * _esqueleto.get_bone_pose_rotation(i))


func _perna(lado: String, balanco: float, subida: float) -> void:
	var coxa := lerpf(-balanco * balanco_perna * _forca - 0.12 * _forca, (-0.7 if lado == "L" else -0.1) * dobra_da_perna, _ar)
	var canela := lerpf((0.15 + maxf(subida, 0.0) * 1.25) * _forca * dobra_da_perna, (1.0 if lado == "L" else 0.6) * dobra_da_perna, _ar)
	_girar("thigh_" + lado, Vector3(coxa, 0, 0))
	_girar("shin_" + lado, Vector3(canela, 0, 0))
	_girar("foot_" + lado, Vector3(-(coxa + canela) * 0.6, 0, 0))


func _agachar(quanto: float) -> void:
	for lado: String in ["L", "R"]:
		_girar("thigh_" + lado, Vector3(-0.8 * quanto, 0, 0))
		_girar("shin_" + lado, Vector3(1.4 * quanto, 0, 0))
		_girar("foot_" + lado, Vector3(-0.6 * quanto, 0, 0))


func _soltar_braco(lado: String, quanto: float) -> void:
	for osso: String in ["upper_arm_", "lower_arm_"]:
		var i: int = _ossos[osso + lado]
		_esqueleto.set_bone_pose_rotation(i, _esqueleto.get_bone_pose_rotation(i).slerp(_base[i], quanto))


## Mantém o pé mais baixo na altura do chão, mesmo agachado.
func _por_no_chao() -> void:
	var menor := INF
	for osso: String in ["foot_L", "foot_R"]:
		menor = minf(menor, _esqueleto.get_bone_global_pose(_ossos[osso]).origin.y)
	_esqueleto.position.y = lerpf(_tornozelo - menor, 0.0, _ar)


## Balança o corpo com os braços para cima. Chamada depois de animar().
func dancar() -> void:
	var t := _tempo * 8.0
	_girar("hips", Vector3(0, sin(t) * 0.4, sin(t) * 0.1))
	_girar("chest", Vector3(0, sin(t) * 0.3, -sin(t) * 0.2))
	_girar("head", Vector3(0, 0, sin(t * 2.0) * 0.25))
	for lado: String in ["L", "R"]:
		_soltar_braco(lado, 1.0)
		_braco(lado, 2.3 + sin(t * 2.0) * 0.4, 0.3, 0.6)
		var sobe := maxf(sin(t) * (1.0 if lado == "L" else -1.0), 0.0)
		_girar("thigh_" + lado, Vector3(-0.9 * sobe * dobra_da_perna, 0, 0))
		_girar("shin_" + lado, Vector3(1.2 * sobe * dobra_da_perna, 0, 0))
	_por_no_chao()
