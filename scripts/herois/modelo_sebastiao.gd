class_name ModeloSebastiao
extends ModeloHeroi
## Sebastião, o ogro de pijama (modelos/sebastiao.glb), com o esqueleto e as animações do próprio arquivo:
## "parado", "andar" e "socao" (clique e soco-foguete). O que o arquivo não tem é feito por código nos
## mesmos ossos: pulo, pisão, vapor, caldeira, dança e olhar para cima e para baixo.
## Se um .glb novo trouxer mais animações, ligue-as em _golpe_no_corpo().

@export var metros_por_ciclo := 3.2   # distância de uma volta da animação "andar"
@export var passada := 1.5            # 1.5 = pernas abrem 50% mais do que na animação
## Momentos da animação "socao", em segundos.
@export var soco_inicio := 0.3
@export var soco_armado := 0.58
@export var soco_impacto := 0.8
@export var soco_fim := 1.6

const PERNAS: Array[StringName] = [&"quadril", &"coxa_L", &"canela_L", &"tornozelo_L", &"coxa_R", &"canela_R", &"tornozelo_R"]

@onready var _esqueleto: Skeleton3D = $Corpo.find_child("Skeleton3D")
@onready var _animador: AnimationPlayer = $Corpo.find_child("AnimationPlayer")

var _trilhas := {}                    # animação -> {osso: trilha de giro}
var _ossos := {}                      # nome -> número
var _altura_quadril := {}             # animação -> trilha de posição do quadril
var _tornozelo := 0.12
var _tempo_soco := 0.0
var _peso_soco := 0.0
var _ar := 0.0
var _chao := 0.0


func _ready() -> void:
	super()
	_animador.stop()
	_raios.scale = Vector3(1.4, 1.25, 1.4)
	for i in _esqueleto.get_bone_count():
		_ossos[StringName(_esqueleto.get_bone_name(i))] = i
	_tornozelo = _esqueleto.get_bone_global_rest(_ossos[&"tornozelo_L"]).origin.y
	for nome in _animador.get_animation_list():
		var a := _animador.get_animation(nome)
		_trilhas[nome] = {}
		for t in a.get_track_count():
			var osso := a.track_get_path(t).get_concatenated_subnames()
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				_trilhas[nome][osso] = t
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and osso == &"quadril":
				_altura_quadril[nome] = t


## `velocidade` é local ao personagem: -Z para a frente, X para o lado.
func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	_tempo += delta
	var plano := Vector2(velocidade.x, velocidade.z).length()
	_forca = lerpf(_forca, clampf(plano / 5.0, 0.0, 1.0) if no_chao else 0.0, 1.0 - exp(-12.0 * delta))
	_ar = lerpf(_ar, 0.0 if no_chao else 1.0, 1.0 - exp(-14.0 * delta))
	_passo += plano * delta / metros_por_ciclo * (1.0 if velocidade.z <= 0.5 else -1.0)
	_soco = maxf(_soco - delta / _duracao_golpe, 0.0)
	_marcar_tempo_do_soco(delta)

	_posar()
	_girar(&"coluna", Vector3(-mira * 0.25 + clampf(-velocidade.z * 0.02, -0.12, 0.2) * _forca, 0, 0))
	_girar(&"peito", Vector3(-mira * 0.25, 0, 0))
	_girar(&"pescoco", Vector3(-mira * 0.35, 0, 0))
	if _ar > 0.01:
		_girar(&"coxa_L", Vector3(-0.75, 0, 0) * _ar)
		_girar(&"canela_L", Vector3(1.0, 0, 0) * _ar)
		_girar(&"coxa_R", Vector3(-0.15, 0, 0) * _ar)
		_girar(&"canela_R", Vector3(0.7, 0, 0) * _ar)
	if _soco > 0.0:
		_golpe_no_corpo(1.0 - _soco)
	_por_no_chao()
	_brilhar(em_ultimate, delta)


func golpear(tipo: String, duracao: float) -> void:
	super(tipo.get_slice(":", 0), duracao)


func _marcar_tempo_do_soco(delta: float) -> void:
	var t := 1.0 - _soco
	var usa := _soco > 0.0
	match _golpe_atual:
		"basico":
			_tempo_soco = lerpf(soco_inicio, soco_impacto, t / 0.33) if t < 0.33 else lerpf(soco_impacto, soco_fim, (t - 0.33) / 0.67)
		"carregar":  # arma o soco e segura
			_tempo_soco = lerpf(soco_inicio, soco_armado, smoothstep(0.0, 0.35, t))
		"disparo":   # voa com o punho esticado
			_tempo_soco = lerpf(soco_armado, soco_impacto + 0.1, smoothstep(0.0, 0.25, t))
		"soco":
			_tempo_soco = lerpf(soco_impacto, soco_fim, t)
		_:
			usa = false
	_peso_soco = move_toward(_peso_soco, 1.0 if usa else 0.0, delta * (16.0 if usa else 7.0))


## Mistura "parado", "andar" e "socao". Andando, o soco só mexe da cintura para cima.
func _posar() -> void:
	var t_parado := fmod(_tempo, _animador.get_animation(&"parado").length)
	var t_andar := fposmod(_passo, 1.0) * _animador.get_animation(&"andar").length
	for osso: StringName in _ossos:
		var q := _giro(&"parado", osso, t_parado)
		if _forca > 0.01:
			var a := _giro(&"andar", osso, t_andar)
			if osso in PERNAS and osso != &"quadril":
				a = Quaternion.IDENTITY.slerpni(a, passada)
			q = q.slerp(a, _forca)
		if _peso_soco > 0.0:
			q = q.slerp(_giro(&"socao", osso, _tempo_soco), _peso_soco * (1.0 - _forca if osso in PERNAS else 1.0))
		_esqueleto.set_bone_pose_rotation(_ossos[osso], q)
	var alto := _posicao(&"parado", t_parado).lerp(_posicao(&"andar", t_andar), _forca)
	alto = alto.lerp(_posicao(&"socao", _tempo_soco), _peso_soco * (1.0 - _forca))
	_esqueleto.set_bone_pose_position(_ossos[&"quadril"], alto)


func _giro(animacao: StringName, osso: StringName, t: float) -> Quaternion:
	var trilha: int = _trilhas[animacao].get(osso, -1)
	if trilha < 0:
		return _esqueleto.get_bone_rest(_ossos[osso]).basis.get_rotation_quaternion()
	return _animador.get_animation(animacao).rotation_track_interpolate(trilha, t)


func _posicao(animacao: StringName, t: float) -> Vector3:
	if not _altura_quadril.has(animacao):
		return _esqueleto.get_bone_rest(_ossos[&"quadril"]).origin
	return _animador.get_animation(animacao).position_track_interpolate(_altura_quadril[animacao], t)


## Soma um giro ao osso. X negativo leva para a frente; Z positivo abre o braço esquerdo.
func _girar(osso: StringName, giro: Vector3) -> void:
	var i: int = _ossos[osso]
	_esqueleto.set_bone_pose_rotation(i, Quaternion.from_euler(giro) * _esqueleto.get_bone_pose_rotation(i))


func _bracos(para_frente: float, para_fora: float, cotovelo: float) -> void:
	_girar(&"braco_L", Vector3(-para_frente, 0, para_fora))
	_girar(&"braco_R", Vector3(-para_frente, 0, -para_fora))
	_girar(&"antebraco_L", Vector3(-cotovelo, 0, 0))
	_girar(&"antebraco_R", Vector3(-cotovelo, 0, 0))


func _agachar(quanto: float) -> void:
	for lado: String in ["L", "R"]:
		_girar(StringName("coxa_" + lado), Vector3(-0.8 * quanto, 0, 0))
		_girar(StringName("canela_" + lado), Vector3(1.4 * quanto, 0, 0))
		_girar(StringName("tornozelo_" + lado), Vector3(-0.6 * quanto, 0, 0))


## Golpes que não vêm no arquivo do modelo.
func _golpe_no_corpo(t: float) -> void:
	match _golpe_atual:
		"f":
			# Ergue os dois braços e soca o chão, agachando.
			var sobe := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.3, 0.45, t))
			var baixo := smoothstep(0.35, 0.45, t) * (1.0 - smoothstep(0.7, 1.0, t))
			_bracos(2.6 * sobe + 0.9 * baixo, 0.15 * sobe, 0.3 * sobe)
			_girar(&"coluna", Vector3(-0.2 * sobe + 0.5 * baixo, 0, 0))
			_girar(&"peito", Vector3(0.4 * baixo, 0, 0))
			_agachar(baixo)
		"vapor":
			var abre := sin(t * PI)
			_bracos(0.2 * abre, 1.0 * abre, 0.5 * abre)
			_girar(&"peito", Vector3(-0.25 * abre, 0, 0))
			_girar(&"pescoco", Vector3(-0.25 * abre, 0, 0))
		"caldeira":
			# Encolhe tremendo e depois abre os braços na explosão.
			var encolhe := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.65, 0.78, t))
			var abre := smoothstep(0.7, 0.8, t) * (1.0 - smoothstep(0.85, 1.0, t))
			var treme := sin(_tempo * 70.0) * 0.04 * encolhe
			_bracos(0.7 * encolhe, 1.4 * abre, 1.5 * encolhe)
			_girar(&"coluna", Vector3(0.4 * encolhe - 0.2 * abre, 0, treme))
			_girar(&"peito", Vector3(0.3 * encolhe - 0.3 * abre, 0, treme))
			_agachar(0.7 * encolhe)


## Mantém o pé mais baixo na altura do chão, mesmo agachado.
func _por_no_chao() -> void:
	var menor := INF
	for lado: StringName in [&"tornozelo_L", &"tornozelo_R"]:
		menor = minf(menor, _esqueleto.get_bone_global_pose(_ossos[lado]).origin.y)
	_chao = lerpf(_tornozelo - menor, 0.0, _ar)
	_esqueleto.position.y = _chao


## Balança o corpo com os braços para cima. Chamada depois de animar().
func dancar() -> void:
	var t := _tempo * 8.0
	_girar(&"quadril", Vector3(0, sin(t) * 0.4, sin(t) * 0.12))
	_girar(&"peito", Vector3(0, sin(t) * 0.3, -sin(t) * 0.25))
	_girar(&"pescoco", Vector3(0, 0, sin(t * 2.0) * 0.25))
	_bracos(2.3 + sin(t * 2.0) * 0.4, 0.3, 0.5)
	_girar(&"coxa_L", Vector3(-maxf(sin(t), 0.0) * 0.9, 0, 0))
	_girar(&"canela_L", Vector3(maxf(sin(t), 0.0) * 1.2, 0, 0))
	_girar(&"coxa_R", Vector3(-maxf(-sin(t), 0.0) * 0.9, 0, 0))
	_girar(&"canela_R", Vector3(maxf(-sin(t), 0.0) * 1.2, 0, 0))
	_por_no_chao()
