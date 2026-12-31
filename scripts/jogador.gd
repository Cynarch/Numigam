class_name Jogador
extends CharacterBody3D
## Movimento em primeira pessoa, arma e golpe. Cada PC controla só o próprio
## jogador (e o host controla os bots). Já a vida, as mortes e o placar são decididos pelo host.

# --- Ajuste à vontade ---
const VELOCIDADE := 7.8
const SOBRA_DA_ARRANCADA := 9.5  # velocidade que continua depois de uma arrancada
const ACELERACAO_CHAO := 60.0
const ACELERACAO_AR := 18.0
const PULO := 6.5
const GRAVIDADE := 17.0
const EMPURRA_ALIADO := 6.0      # metros por segundo, quando dois aliados estão no mesmo lugar

const DANO := 12
const ALCANCE := 120.0
const INTERVALO_TIRO := 0.1   # segundos entre tiros
const PENTE := 30
const TEMPO_RECARGA := 1.4
const DISPERSAO := 0.6        # graus

const TEMPO_PARA_RENASCER := 4.0
const PROTECAO_AO_NASCER := 1.5   # segundos sem levar dano
const REGENERACAO := 25.0         # vida por segundo

const SENSIBILIDADE_BASE := 0.0022

@export var altura_critico := 1.45  # acima disso conta como cabeça

@onready var cabeca: Node3D = $Cabeca
@onready var camera: Camera3D = $Cabeca/Camera
@onready var arma: Node3D = $Cabeca/Camera/ArmaPrimeiraPessoa
@onready var modelo: Node3D = $Modelo
@onready var corpo: ModeloHeroi = $Modelo.get_child(0)
@onready var heroi: Heroi = $Heroi
@onready var mao_e: Node3D = arma.get_node_or_null("MaoE")  # só heróis corpo a corpo
@onready var mao_d: Node3D = arma.get_node_or_null("MaoD")

# Enviados pela rede pelo nó Sincronizador.
var rede_posicao := Vector3.ZERO
var rede_giro := 0.0
var rede_mira := 0.0
var rede_ultimate := false
var rede_carregada := false   # ultimate cheia; só o Lázaro usa, porque a dele age sozinha

# Enviados pelo host pelo nó SincronizadorHost.
var vida := 200:
	set(valor):
		var perdeu := vida - valor
		vida = valor
		if is_node_ready():
			_mostrar_vida(perdeu > 0 and not _pagando_vida)
			if perdeu > 0 and not _pagando_vida and is_multiplayer_authority():
				heroi.ao_sofrer_dano(perdeu)
var morto := false:
	set(valor):
		if morto == valor:
			return
		morto = valor
		if is_node_ready():
			_ao_mudar_morto()
var escudo := 0:           # vida extra temporária, gasta antes da vida
	set(valor):
		var perdeu := escudo - valor
		escudo = valor
		if is_node_ready():
			_mostrar_vida(false)
			if perdeu > 0 and valor > 0 and is_multiplayer_authority():
				heroi.ao_sofrer_dano(perdeu)
var lentidao := 0.0        # 0 = normal, 0.4 = 40% mais lento
var oculto := false:       # invisível para os adversários
	set(valor):
		oculto = valor
		if is_node_ready():
			_atualizar_visibilidade()
var forma := 0:            # 0 = normal; 1 = segunda forma (o gnomo, depois que o golem cai)
	set(valor):
		if forma == valor:
			return
		forma = valor
		if is_node_ready():
			_ao_mudar_forma()
var embalo := 1.0          # multiplica a velocidade (música do Jekel Fusion)
var furia := 1.0           # multiplica o dano causado
var gravidade := 1.0       # menor que 1 = leve; negativa = preso flutuando
var amaldicoado := false   # quem fere este jogador recupera vida
var dancando := false:     # não controla o próprio corpo
	set(valor):
		if valor and not dancando and is_node_ready() and is_multiplayer_authority():
			_golpe = 0.0
			_golpe_enviado = true
			parar_arrancada()
		dancando = valor
var tipo := ""             # chave em Sessao.HEROIS
var time := 0              # 0 = sem time: todos são adversários
var ritmo := false         # usa os números de scripts/ritmo.gd (tudo, menos o modo PVE)
var chefe := false         # o Lázaro gigante do modo PVE
var abates := 0
var mortes := 0

# Usados só no host.
var tempo_sem_dano := 0.0
var tempo_morto := 0.0
var protecao := 0.0
var escudo_restante := 0.0
var lentidao_restante := 0.0
var oculto_restante := 0.0
var _cura := 0.0
var _estados := {}      # estado -> {restante, normal}, ver dar_estado()

var cmd := Comandos.new()
var bot: Bot            # preenchido só nos personagens controlados pela IA

var municao := PENTE
var recarregando := 0.0

var _nome := ""
var _cor := Color.WHITE
var _nascimento := Vector3.ZERO
var _giro_inicial := 0.0
var _espera_tiro := 0.0
var _recuo := 0.0
var _arma_repouso := Vector3.ZERO
var _giro_repouso := Vector3.ZERO
var _tempo_passos := 0.0
var _ritmo := 0.0
var _queda := 0.0
var _impacto_chao := 0.0
var _inclinacao_maos := 0.0
var _pagando_vida := false
var cadeia: Alwin
var _jogo: Jogo
var _mira_granada: MiraGranada
var _granada_mao: Node3D
var _arremesso := 0.0
var _tremor := 0.0
var _arrancada := 0.0
var _arrastado := false
var _velocidade_arrancada := Vector3.ZERO
var _posicao_anterior := Vector3.ZERO
var _andado := 0.0          # metros desde o último som de passo
var _chao_antes := true
var _tempo_no_ar := 0.0
var _ultimate_ouvida := false
var _no_ar := 0.0
var _golpe := 0.0
var _golpe_tipo := ""
var _golpe_duracao := 0.36
var _lado_golpe := 1.0
var _empurrado := 0.0
var _altura_olhos := 1.6
var _golpe_enviado := true
var _golpe_momento := 0.33
var _golpe_direcao := Vector3.ZERO
var _repouso_e := Transform3D.IDENTITY
var _repouso_d := Transform3D.IDENTITY
var _atravessando: Array[Jogador] = []
var _salto := 0.0       # tempo restante do salto; ao tocar o chão, avisa o herói
var _salto_plano := Vector3.ZERO
var _limite_saida := SOBRA_DA_ARRANCADA  # velocidade que sobra depois da arrancada
var _altura_flutua := INF
var _batida := 0.0      # tempo em que bater na parede ainda machuca


@onready var marca_vida: Marker3D = $BarraVida
@onready var marca_nome: Marker3D = $Nome
var placa_livre := false
var rever_placa := 0


func preparar(nome: String, pos: Vector3, giro: float, cor: Color) -> void:
	if ritmo:
		($Heroi as Heroi).aplicar_ritmo()
	_nome = nome
	vida = ($Heroi as Heroi).vida_maxima
	protecao = PROTECAO_AO_NASCER
	_nascimento = pos
	_giro_inicial = giro
	_cor = cor
	position = pos
	rotation.y = giro
	rede_posicao = pos
	rede_giro = giro


## Chamada em todos os PCs antes de entrar na partida: maior, com mais vida e a barra no alto da tela.
func virar_chefe() -> void:
	chefe = true
	var h := $Heroi as Lazaro
	h.virar_chefe()
	var t := h.chefe_tamanho
	$Modelo.scale = Vector3.ONE * t
	$Cabeca.position.y *= t
	$Nome.position.y = 1.8 * t + 0.45
	$BarraVida.position.y = 1.8 * t + 0.2
	altura_critico *= t
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.4 * t
	capsula.height = 1.75 * t
	$Colisao.shape = capsula
	$Colisao.position.y = capsula.height / 2.0


func _ready() -> void:
	_jogo = get_tree().current_scene as Jogo
	if _jogo == null:
		_jogo = get_node("/root/Jogo")
	# Sem isto, encostar em alguém que foi levado de volta à base arremessa o jogador para fora do mapa.
	platform_floor_layers = 0
	platform_wall_layers = 0
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING
	_arma_repouso = arma.position
	_giro_repouso = arma.rotation
	_altura_olhos = cabeca.position.y
	corpo.pintar(_cor)
	_posicao_anterior = position
	var meu := local()
	camera.current = meu
	modelo.visible = not meu
	if mao_e:
		_repouso_e = mao_e.transform
		_repouso_d = mao_d.transform
	if heroi is Alwin and not meu:
		heroi.montar_bracos(arma, corpo)
	if forma != 0:
		heroi.mudar_forma(forma)
	_mostrar_vida(false)
	if morto:
		_ao_mudar_morto()
	_atualizar_visibilidade()
	if meu:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_jogo.hud.configurar_heroi(heroi)
		_jogo.hud.definir_municao(municao, PENTE)
		_mira_granada = MiraGranada.new()
		add_child(_mira_granada)
		_granada_mao = (load(Jogo.CENA_GRANADA) as PackedScene).instantiate()
		_granada_mao.process_mode = Node.PROCESS_MODE_DISABLED  # só enfeite
		_granada_mao.visible = false
		_granada_mao.scale = Vector3.ONE * 0.45
		camera.add_child(_granada_mao)


func _unhandled_input(evento: InputEvent) -> void:
	if not local() or _jogo.hud.pausado or morto:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := SENSIBILIDADE_BASE * Sessao.sensibilidade
		rotate_y(-evento.screen_relative.x * s)
		cabeca.rotation.x = clampf(cabeca.rotation.x - evento.screen_relative.y * s, -1.5, 1.5)


func _physics_process(delta: float) -> void:
	_atualizar_colisao()
	if not is_multiplayer_authority():
		_seguir_rede(delta)
		return
	if bot:
		bot.pensar(delta)
	elif _livre():
		cmd.ler_teclado(heroi)
	else:
		cmd.limpar()
	if dancando:
		cmd.limpar()
		cmd.mover = Vector2(signf(sin(_jogo.agora() * 0.007)), 0.0)
	heroi.atualizar(delta, _livre() and not dancando, cmd)
	_mover(delta)
	_usar_arma(delta)
	_animar_golpe(delta)
	if bot:
		_animar_corpo(delta, velocity, is_on_floor())
	else:
		_tocar_passos(delta, velocity, is_on_floor())
		_animar_primeira_pessoa(delta)
		_jogo.hud.atualizar_heroi(heroi)
	rede_posicao = position
	rede_giro = rotation.y
	rede_mira = cabeca.rotation.x


## Este é o jogador deste PC? (Os bots são do host, mas não são "locais".)
func local() -> bool:
	return is_multiplayer_authority() and bot == null


func id() -> int:
	return str(name).to_int()


func _livre() -> bool:
	# No modo contra o bot, a pausa para o jogo inteiro.
	return not morto and (bot != null or not _jogo.hud.pausado)


func nome_exibido() -> String:
	return _nome


## Suaviza a posição recebida dos outros jogadores.
func _seguir_rede(delta: float) -> void:
	if position.distance_to(rede_posicao) > 5.0:
		position = rede_posicao
	var peso := 1.0 - exp(-20.0 * delta)
	position = position.lerp(rede_posicao, peso)
	rotation.y = lerp_angle(rotation.y, rede_giro, peso)
	cabeca.rotation.x = lerp_angle(cabeca.rotation.x, rede_mira, peso)
	# Velocidade estimada pelo deslocamento, usada só na animação.
	var v := (position - _posicao_anterior) / delta
	_posicao_anterior = position
	_no_ar = _no_ar + delta if absf(v.y) > 1.5 and Vector2(v.x, v.z).length() * 0.7 < absf(v.y) else 0.0
	_animar_corpo(delta, v, _no_ar < 0.05)


var _tempo_visual := 0.0


func _animar_corpo(delta: float, v: Vector3, no_chao: bool) -> void:
	_tocar_passos(delta, v, no_chao)
	_tempo_visual += delta
	# O som e a simulação continuam na frequência de física.
	var observador := get_viewport().get_camera_3d()
	if observador and not morto:
		var longe := observador.global_position.distance_squared_to(global_position) > 324.0
		var atras := observador.is_position_behind(global_position + Vector3.UP)
		if _tempo_visual < (0.1 if atras else 0.032 if longe else 0.0):
			return
	delta = _tempo_visual
	_tempo_visual = 0.0
	corpo.animar(global_basis.inverse() * (Vector3.ZERO if morto else v), no_chao or morto, cabeca.rotation.x, rede_ultimate, delta)
	if heroi is Alwin and not morto:
		arma.get_parent_node_3d().rotation.x = clampf(cabeca.rotation.x, -0.8, 0.8)
		_animar_maos(delta)
	if dancando and not morto:
		corpo.dancar()
	corpo.mostrar_estado(escudo > 0, lentidao > 0.0, oculto, amaldicoado)
	modelo.rotation.x = lerp_angle(modelo.rotation.x, PI / 2.0 if morto else 0.0, 1.0 - exp(-9.0 * delta))
	modelo.position.y = lerpf(modelo.position.y, 0.2 if morto else 0.0, 1.0 - exp(-20.0 * delta))


## Passos, pulo, queda e o aviso de ultimate. Quem está invisível só é ouvido pelo próprio time.
func _tocar_passos(delta: float, v: Vector3, no_chao: bool) -> void:
	if rede_ultimate and not _ultimate_ouvida and not morto:
		Sons.no_mapa(_jogo, "ultimate", global_position + Vector3.UP, 3.0)
	_ultimate_ouvida = rede_ultimate
	var chao := no_chao or morto
	var silencio := morto or (oculto or heroi.passos_leves) and not local() and not _jogo.aliado_meu(self)
	if chao != _chao_antes and not silencio:
		if chao and _tempo_no_ar > 0.25:
			Sons.no_mapa(_jogo, "pouso", global_position, -4.0)
		elif not chao and v.y > 2.0:
			Sons.no_mapa(_jogo, "pulo", global_position, -6.0)
	_tempo_no_ar = 0.0 if chao else _tempo_no_ar + delta
	_chao_antes = chao
	if chao and not silencio and _arrancada <= 0.0:
		_andado += Vector2(v.x, v.z).length() * delta
	if _andado > 2.3:
		_andado = 0.0
		# Heróis grandes pisam mais grave e mais forte.
		var peso := clampf(heroi.vida_maxima / 450.0, 0.45, 1.0)
		Sons.no_mapa(_jogo, "passo%d" % randi_range(1, 3), global_position, lerpf(-9.0, 0.0, peso), lerpf(1.35, 0.8, peso))


func _mover(delta: float) -> void:
	if _intangivel():
		velocity = Vector3.ZERO
		return
	if heroi is Alwin and heroi.sol > 0.0:
		var voo := camera.global_basis * Vector3(cmd.mover.x, 0, cmd.mover.y)
		voo.y += float(cmd.subir) - float(cmd.descer)
		velocity = voo.limit_length() * VELOCIDADE if _livre() else Vector3.ZERO
		if position.y >= heroi.teto_voo:
			velocity.y = minf(velocity.y, 0.0)
		move_and_slide()
		if position.y < -15.0:
			position = _nascimento
		return
	if gravidade < 0.0 and not morto:
		_flutuar(delta)
		return
	if _altura_flutua != INF:
		_altura_flutua = INF
		velocity.y = -14.0  # a gravidade volta de uma vez
	var entrada := cmd.mover if _livre() else Vector2.ZERO
	var fator := heroi.fator_velocidade(rede_ultimate) * (1.0 - lentidao) * embalo
	var direcao := (transform.basis * Vector3(entrada.x, 0, entrada.y)).limit_length(1.0)
	var alvo := direcao * VELOCIDADE * fator * (Ritmo.VELOCIDADE if ritmo else 1.0)
	var acel := (Ritmo.ACELERACAO_CHAO if ritmo else ACELERACAO_CHAO) if is_on_floor() else ACELERACAO_AR
	if _empurrado > 0.0:
		_empurrado -= delta
		acel = 14.0
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(alvo, acel * delta)
	velocity.x = plano.x
	velocity.z = plano.z
	if _arrancada > 0.0:
		_arrancada -= delta
		velocity = _velocidade_arrancada
		if _arrancada <= 0.0:
			parar_arrancada()
	elif _salto > 0.0:
		_salto -= delta
		velocity = Vector3(_salto_plano.x, velocity.y - GRAVIDADE * delta, _salto_plano.z)
	elif not is_on_floor():
		velocity.y = maxf(velocity.y - GRAVIDADE * gravidade * delta, -heroi.queda_maxima)
	elif _livre() and cmd.pular and lentidao < 1.0:
		velocity.y = PULO * (1.35 if gravidade < 1.0 else 1.0)
	var rapidez := Vector2(velocity.x, velocity.z).length()
	_abrir_espaco(delta)
	move_and_slide()
	if _salto > 0.0 and velocity.y <= 0.0 and is_on_floor():
		_salto = 0.0
		velocity = Vector3.ZERO
		if _livre():
			heroi.ao_pousar()
	if _batida > 0.0:
		_batida -= delta
		if rapidez > 7.0 and is_on_wall() and Vector2(velocity.x, velocity.z).length() < rapidez * 0.6:
			_batida = 0.0
			tremer(1.0)
			_jogo.solicitar_batida(self)
	_parar_de_atravessar()

	if position.y < -15.0:
		position = _nascimento
		rotation.y = _giro_inicial
		velocity = Vector3.ZERO

	# Ao morrer, a visão cai de lado.
	cabeca.position.y = lerpf(cabeca.position.y, 0.35 if morto else _altura_olhos, 1.0 - exp(-7.0 * delta))


## Aliados podem passar uns pelos outros, mas não ficam no mesmo lugar: um empurra o outro de leve.
## Ninguém fica parado em cima da cabeça de outra pessoa.
func _abrir_espaco(delta: float) -> void:
	if morto or _arrancada > 0.0 or _salto > 0.0:
		return
	var soma := Vector3.ZERO
	for j: Jogador in _jogo.jogadores.get_children():
		if j == self or j.morto or j._intangivel():
			continue
		var d := global_position - j.global_position
		var altura := d.y
		d.y = 0.0
		var em_cima := altura > 1.0 and altura < 3.2 and is_on_floor()
		if absf(altura) > 1.0 and not em_cima or not em_cima and not _jogo.aliados(j, self):
			continue
		var falta := 1.0 - d.length() / (raio_corpo() + j.raio_corpo() + 0.2)
		if falta > 0.0:
			# No mesmo ponto exato, cada um sai para um lado.
			soma += (d.normalized() if d.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, id() * 2.4)) * falta
	if soma != Vector3.ZERO:
		move_and_collide(soma.limit_length(1.0) * EMPURRA_ALIADO * delta)


func raio_corpo() -> float:
	var forma_do_corpo := ($Colisao as CollisionShape3D).shape as CapsuleShape3D
	return forma_do_corpo.radius if forma_do_corpo else 0.4


## Preso no ar: sobe até a altura e balança, sem poder andar.
func _flutuar(delta: float) -> void:
	if _altura_flutua == INF:
		_altura_flutua = position.y + 2.2
		_arrancada = 0.0
		_salto = 0.0
	var alvo := _altura_flutua + sin(_jogo.agora() * 0.004) * 0.15
	velocity = Vector3(0, clampf((alvo - position.y) * 5.0, -4.0, 7.0), 0)
	move_and_slide()
	_parar_de_atravessar()
	cabeca.position.y = lerpf(cabeca.position.y, _altura_olhos, 1.0 - exp(-7.0 * delta))


## Balanço, recuo, recarga e golpe da arma na tela, mais efeitos da câmera.
func _animar_primeira_pessoa(delta: float) -> void:
	var rapidez := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		_tempo_passos += rapidez * delta
		_impacto_chao = maxf(_impacto_chao, _queda)
		_queda = 0.0
	else:
		_queda = clampf(-velocity.y * 0.004, 0.0, 0.045)
	_impacto_chao *= exp(-12.0 * delta)
	var mistura := 1.0 - exp(-10.0 * delta)
	_ritmo = lerpf(_ritmo, clampf(rapidez / 7.0, 0.0, 1.1) if is_on_floor() else 0.0, mistura)
	_inclinacao_maos = lerpf(_inclinacao_maos, clampf(-velocity.dot(global_basis.x) * 0.009, -0.09, 0.09), mistura)
	var fase := _tempo_passos * 1.3
	var balanco := Vector3(sin(fase) * 0.014, cos(fase * 2.0) * 0.009, sin(fase * 2.0) * 0.006) * _ritmo
	balanco.y += sin(_jogo.agora() * 0.0022) * 0.003 - _impacto_chao
	if heroi.mirando:
		balanco *= 0.25
	_recuo = move_toward(_recuo, 0.0, delta * 8.0)
	var baixa := sin(clampf(recarregando / TEMPO_RECARGA, 0.0, 1.0) * PI)
	if heroi.mirando:
		baixa = maxf(baixa, 0.45)
	_arremesso = maxf(_arremesso - delta * 5.0, 0.0)
	_granada_mao.visible = heroi.mirando and heroi is Faisca
	_granada_mao.position = Vector3(-0.25, -0.2, -0.5) + balanco
	_tremor = maxf(_tremor - delta * 2.5, 0.0)
	camera.h_offset = randf_range(-1, 1) * 0.06 * _tremor
	camera.v_offset = randf_range(-1, 1) * 0.06 * _tremor
	arma.position = _arma_repouso + balanco + Vector3(0, -0.14 * baixa, 0.05 * _recuo)
	arma.rotation = _giro_repouso + Vector3(0.03 * _recuo - 0.7 * baixa, 0, 0.35 * sin(_arremesso * PI) + _inclinacao_maos * (0.2 if heroi.mirando else 1.0))
	_animar_maos(delta)
	camera.rotation.z = lerpf(camera.rotation.z, 0.9 if morto else (sin(_jogo.agora() * 0.007) * 0.35 if dancando else 0.0), 1.0 - exp(-7.0 * delta))
	var fov_alvo := 80.0
	if _arrancada > 0.0:
		fov_alvo = 98.0
	camera.fov = lerpf(camera.fov, fov_alvo, 1.0 - exp(-10.0 * delta))


func _animar_maos(delta: float) -> void:
	if mao_e:
		var pose: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		if heroi.carregando:
			pose = heroi.pose_das_maos("carregar", minf(heroi.forca, 1.0), 1.0)
		elif _golpe > 0.0:
			pose = heroi.pose_das_maos(_golpe_tipo, 1.0 - _golpe, _lado_golpe)
		if heroi is Alwin and heroi.canal > 0 and (_golpe <= 0 or _golpe_tipo == "basico"):
			pose[2] = Vector3(-0.055, 0.103, -0.058) * smoothstep(0.0, 1.0, heroi.canal)
			pose[3] = Vector3(0.06, -0.12, 0.0) * smoothstep(0.0, 1.0, heroi.canal)
		mao_e.position = _repouso_e.origin + pose[0]
		mao_e.basis = _repouso_e.basis * Basis.from_euler(pose[1])
		mao_d.position = _repouso_d.origin + pose[2]
		mao_d.basis = _repouso_d.basis * Basis.from_euler(pose[3])
		if heroi is Alwin:
			heroi.animar_maos(delta, mao_e, mao_d, _golpe_tipo, _golpe)
		elif heroi.has_method("alinhar_mangas"):
			heroi.alinhar_mangas()


func _usar_arma(delta: float) -> void:
	if not heroi.usa_arma:
		heroi.atacar_sem_arma(delta, _livre() and cmd.atirar)
		return
	_espera_tiro = maxf(_espera_tiro - delta, -delta)
	if recarregando > 0.0:
		recarregando -= delta
		if recarregando <= 0.0:
			encher_pente()
		return
	if not _livre() or _golpe > 0.0:
		return
	if municao == 0 or (cmd.recarregar and municao < PENTE):
		recarregando = TEMPO_RECARGA
		if local():
			_jogo.hud.mostrar_recarga()
		return
	if cmd.atirar and not heroi.mirando and _espera_tiro <= 0.0:
		_atirar()


func _atirar() -> void:
	_espera_tiro += heroi.intervalo_tiro(rede_ultimate)
	if heroi.gasta_municao(rede_ultimate):
		municao -= 1
	_recuo = 1.0
	if local():
		_jogo.hud.definir_municao(municao, PENTE)

	var origem := camera.global_position
	var abertura := deg_to_rad(DISPERSAO) * sqrt(randf())
	var giro := randf() * TAU
	var b := camera.global_basis
	var direcao := (-b.z + (b.x * cos(giro) + b.y * sin(giro)) * tan(abertura)).normalized()
	var fim := origem + direcao * ALCANCE
	var consulta := PhysicsRayQueryParameters3D.create(origem, fim)
	consulta.exclude = [get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(consulta)
	var acertou := not r.is_empty()
	if acertou:
		fim = r.position
		if r.collider.has_method("receber_dano"):
			_jogo.solicitar_dano(self, _jogo.get_path_to(r.collider), r.position)
	var saida: Vector3 = corpo.ponta.global_position if bot else (arma.get_node("PontaDoCano") as Node3D).global_position
	Efeitos.tiro(_jogo, saida, fim, acertou, rede_ultimate)
	_mostrar_tiro.rpc(fim, acertou)


## Mostra nos outros PCs o tiro deste jogador.
@rpc("authority", "unreliable")
func _mostrar_tiro(fim: Vector3, acertou: bool) -> void:
	Efeitos.tiro(_jogo, corpo.ponta.global_position, fim, acertou, rede_ultimate)


# ---------------------------------------------------------- habilidades

func encher_pente() -> void:
	municao = PENTE
	recarregando = 0.0
	if local():
		_jogo.hud.definir_municao(municao, PENTE)


## `atravessa` = passa por dentro dos adversários em vez de bater neles.
## `sobra` = velocidade máxima que continua depois da arrancada.
func arrancar(velocidade: Vector3, duracao: float, atravessa := false, sobra := SOBRA_DA_ARRANCADA) -> void:
	_limite_saida = sobra
	_velocidade_arrancada = velocidade
	_arrancada = duracao
	_arrastado = false
	if atravessa:
		for j: Jogador in _jogo.jogadores.get_children():
			if j != self and not _atravessando.has(j) and not _jogo.aliados(j, self):
				_atravessando.append(j)
				add_collision_exception_with(j)
	_mostrar_arrancada.rpc(duracao)
	if bot:
		_mostrar_arrancada(duracao)


## Só volta a esbarrar em quem atravessou depois de sair de dentro dele.
func _parar_de_atravessar() -> void:
	if _arrancada > 0.0:
		return
	for j: Variant in _atravessando.duplicate():
		if not is_instance_valid(j):
			_atravessando.erase(j)
		elif global_position.distance_to(j.global_position) > 1.15:
			_atravessando.erase(j)
			remove_collision_exception_with(j)


func parar_arrancada() -> void:
	_arrancada = 0.0
	velocity = velocity.limit_length(1.0 if _arrastado else _limite_saida)
	_limite_saida = SOBRA_DA_ARRANCADA
	_arrastado = false


## Quantas marcas elétricas deste jogador estão no alvo (usado pelos bots, no host).
func marcas_em(alvo: Node3D) -> int:
	return _jogo.marcas_de(self, alvo)


## Puxado até um ponto (golpe com `puxa`).
func arrastar(destino: Vector3) -> void:
	const TEMPO := 0.32
	_velocidade_arrancada = (destino - global_position) / TEMPO
	_arrancada = TEMPO
	_arrastado = true


## Recebe um empurrão de um golpe.
func empurrar(impulso: Vector3, pode_bater := false) -> void:
	heroi.carregando = false
	_batida = 0.7 if pode_bater else 0.0
	_salto = 0.0
	parar_arrancada()
	velocity += impulso * (1.0 - heroi.firmeza)
	_empurrado = 0.45


## Salta em arco até um ponto.
func saltar_para(destino: Vector3) -> void:
	var d := destino - global_position
	var plano := Vector3(d.x, 0, d.z)
	var tempo := clampf(plano.length() / 17.0, 0.45, 1.1)
	_arrancada = 0.0
	_salto = tempo + 0.8
	_salto_plano = plano / tempo
	velocity = _salto_plano + Vector3.UP * (d.y / tempo + GRAVIDADE * tempo / 2.0)


## Ponto do chão para onde a mira aponta, até `alcance` metros.
func ponto_no_chao(alcance: float) -> Vector3:
	var olho := camera.global_position
	var frente := -camera.global_basis.z
	var p := olho + frente * alcance
	var r := _jogo.primeiro_bloco(olho, p)
	if not r.is_empty():
		if r.normal.y > 0.6:
			return r.position
		p = r.position + r.normal * 0.8  # bateu na parede: recua um pouco
	r = _jogo.primeiro_bloco(p, p + Vector3.DOWN * 12.0)
	return r.position if not r.is_empty() else Vector3(p.x, global_position.y, p.z)


func pedir_muro(pos: Vector3, giro: float) -> void:
	_jogo.solicitar_muro(self, pos, giro)


## Aliado mais perto do centro da mira, sem parede no caminho.
func aliado_na_mira(alcance: float) -> Jogador:
	return _na_mira(alcance, true)


func inimigo_na_mira(alcance: float) -> Jogador:
	return _na_mira(alcance, false)


func _na_mira(alcance: float, aliado: bool) -> Jogador:
	var melhor: Jogador = null
	var menor := 0.22  # radianos
	var olho := camera.global_position
	for j: Jogador in _jogo.jogadores.get_children():
		if j == self or j.morto or _jogo.aliados(j, self) != aliado or j.global_position.distance_to(global_position) > alcance:
			continue
		if j.oculto and not aliado:
			continue
		# Vale a altura do corpo por onde a mira passa; de perto isso faz diferença.
		var pe := j.global_position
		var altura := olho.y - camera.global_basis.z.y * Vector2(pe.x - olho.x, pe.z - olho.z).length()
		var ate := Vector3(pe.x, clampf(altura, pe.y + 0.2, pe.y + 1.8), pe.z) - olho
		var ang := (-camera.global_basis.z).angle_to(ate)
		if ang < menor and _jogo.linha_livre(olho, olho + ate):
			menor = ang
			melhor = j
	return melhor


## Aliado à vista com menos vida, abaixo de `fracao` do total. Usado no host.
func aliado_ferido(alcance: float, fracao := 0.95) -> Jogador:
	var melhor: Jogador = null
	for j: Jogador in _jogo.jogadores.get_children():
		if j == self or j.morto or not _jogo.aliados(j, self) or j.global_position.distance_to(global_position) > alcance:
			continue
		var quanto := float(j.vida) / j.heroi.vida_maxima
		if quanto < fracao and _jogo.linha_livre(camera.global_position, j.global_position + Vector3.UP):
			fracao = quanto
			melhor = j
	return melhor


## Aliado apanhando e com menos vida (usado pelos bots, no host).
func aliado_em_perigo(alcance: float) -> Jogador:
	var melhor: Jogador = null
	var menor := 0.7
	for j: Jogador in _jogo.jogadores.get_children():
		if j == self or j.morto or not _jogo.aliados(j, self) or j.tempo_sem_dano > 1.0 or j.escudo > 0:
			continue
		var fracao := float(j.vida) / j.heroi.vida_maxima
		if fracao < menor and j.global_position.distance_to(global_position) < alcance \
				and _jogo.linha_livre(camera.global_position, j.global_position + Vector3.UP):
			menor = fracao
			melhor = j
	return melhor


@rpc("authority", "reliable")
func _mostrar_arrancada(duracao: float) -> void:
	for i in maxi(6, roundi(duracao / 0.04)):
		Efeitos.faisca(_jogo, global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 1.7), randf_range(-0.4, 0.4)))
		await get_tree().create_timer(0.035).timeout
		if not is_inside_tree():
			return


## Ponto de saída (mão esquerda) e direção, um pouco acima da mira.
func _saida_granada() -> Array[Vector3]:
	var b := camera.global_basis
	var origem := camera.global_position
	var mao := origem - b.z * 0.5 - b.x * 0.22 - b.y * 0.1
	var consulta := PhysicsRayQueryParameters3D.create(origem, mao)
	consulta.exclude = _jogo.corpos_do_time(self)
	consulta.collision_mask = ~MiniLazaro.CAMADA
	if not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty():
		mao = origem  # colado na parede: sai do centro para não atravessar
	var foco := origem - b.z * 15.0 + b.y * 1.4
	return [mao, (foco - mao).normalized()]


func mirar_granada(ativo: bool) -> void:
	if bot:
		return
	if not ativo:
		_mira_granada.visible = false
		return
	var s := _saida_granada()
	_mira_granada.mostrar(s[0], s[1] * Granada.VELOCIDADE, _jogo.corpos_do_time(self))


func lancar_granada() -> void:
	var s := _saida_granada()
	_arremesso = 1.0
	_jogo.solicitar_granada(self, s[0], s[1])


func minha_bomba() -> Granada:
	return _jogo.granada_de(id())


func detonar_bomba() -> void:
	_jogo.solicitar_detonar(self)


## Primeira parede na direção da mira ({} = nenhuma ao alcance).
func parede_na_mira(alcance: float) -> Dictionary:
	var olho := camera.global_position
	return _jogo.primeiro_bloco(olho, olho - camera.global_basis.z * alcance)


func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


# -------------------------------------------------------- corpo a corpo

## Só a animação, sem golpe: aparece nos outros PCs.
func gesticular(tipo: String, duracao: float) -> void:
	_golpe = 1.0
	_golpe_tipo = tipo
	_golpe_duracao = duracao
	_lado_golpe = -_lado_golpe
	_golpe_enviado = true
	mostrar_pose(tipo, duracao)


func mostrar_pose(tipo: String, duracao: float) -> void:
	_mostrar_golpe.rpc(tipo, duracao)
	if bot:
		corpo.golpear(tipo, duracao)


func inimigo_a_frente(alcance: float) -> bool:
	return _jogo.tem_alvo_a_frente(self, alcance)


func inimigo_em_volta(alcance: float) -> bool:
	var golpe := {"forma": "area", "alcance": alcance}
	return _jogo.alvos_do_golpe(self, global_position + Vector3.UP * 1.4, Vector3.FORWARD, golpe).any(
		func(a: Dictionary) -> bool: return not Jogo.montado(a.alvo))


## Quantos aliados por perto perderam vida (usado pelos bots, no host).
func aliados_feridos(alcance: float) -> int:
	return _jogo.jogadores.get_children().filter(func(j: Jogador) -> bool:
		return j != self and not j.morto and _jogo.aliados(j, self) and j.escudo == 0 and j.vida < j.heroi.vida_maxima * 0.8 \
			and j.global_position.distance_to(global_position) < alcance).size()


## Cores do nome e da barra: verde para aliado, vermelho para adversário, que também
## fica com o corpo levemente avermelhado.
## Aliados aparecem através das paredes e não esbarram uns nos outros.
func mostrar_lado(meu_time: int) -> void:
	var aliado := time != 0 and time == meu_time
	var inimigo := not aliado and not local()
	for m: Node in $Modelo.get_children():
		if m is ModeloHeroi:
			m.marcar_inimigo(inimigo)
	for j: Jogador in _jogo.jogadores.get_children():
		if j != self and _jogo.aliados(j, self):
			add_collision_exception_with(j)


## Sem `direcao`, o golpe vai para onde a câmera olha.
func golpear(tipo: String, direcao := Vector3.ZERO) -> void:
	var dados := heroi.dados_golpe(tipo, rede_ultimate)
	_golpe = 1.0
	_golpe_tipo = tipo
	_golpe_duracao = dados.duracao
	_golpe_momento = dados.get("momento", 0.33)
	_golpe_direcao = direcao
	_lado_golpe = -_lado_golpe
	_golpe_enviado = false
	_mostrar_golpe.rpc(tipo, _golpe_duracao)
	if bot:
		corpo.golpear(tipo, _golpe_duracao)


func golpeando() -> bool:
	return _golpe > 0.0


func fazendo(tipo: String) -> bool:
	return _golpe > 0.0 and _golpe_tipo == tipo


## Há uma habilidade já paga que ainda não acertou? (O ataque básico não conta.)
func preparando_habilidade() -> bool:
	return _golpe > 0.0 and not _golpe_enviado and _golpe_tipo.get_slice(":", 0) != "basico"


## O dano é pedido no meio do movimento.
func _animar_golpe(delta: float) -> void:
	if _golpe <= 0.0:
		return
	_golpe = maxf(_golpe - delta / _golpe_duracao, 0.0)
	var t := 1.0 - _golpe
	if t >= _golpe_momento and not _golpe_enviado:
		_golpe_enviado = true
		_jogo.solicitar_golpe(self, camera.global_position,
			-camera.global_basis.z if _golpe_direcao.is_zero_approx() else _golpe_direcao, _golpe_tipo)


@rpc("authority", "reliable")
func _mostrar_golpe(tipo: String, duracao: float) -> void:
	corpo.golpear(tipo, duracao)


# ------------------------------------------------------- vida e placar

## Drenar sangue não reproduz a reação de um golpe recebido.
func doar_vida(custo: int) -> void:
	if morto or vida < 2:
		return
	_pagando_vida = true
	vida = maxi(1, vida - custo)
	_pagando_vida = false
	tempo_sem_dano = 0
	_cura = 0


## Executada só no host. Devolve o dano realmente sofrido (0 = nenhum).
func receber_dano(dano: int) -> int:
	if heroi is Alwin and heroi.sol > 0.0:
		return 0
	if morto or protecao > 0.0:
		return 0
	tempo_sem_dano = 0.0
	_cura = 0.0
	var absorvido := mini(escudo, dano)
	if absorvido > 0:
		escudo -= absorvido
	if dano > absorvido:
		vida = maxi(vida - (dano - absorvido), mini(vida, 1) if _jogo.poderes.no_ritual(self) else 0)
	if vida == 0 and not heroi.sobreviver():
		tempo_morto = 0.0
		escudo = 0
		lentidao = 0.0
		limpar_estados()
		morto = true
	return dano


## Executada só no host.
func curar(quanto: int) -> void:
	if not morto:
		if ritmo and quanto > 0:
			quanto = maxi(roundi(quanto * Ritmo.CURA), 1)
		vida = mini(vida + quanto, heroi.vida_maxima)


## Executada só no host. Escudos não somam: vale o maior.
func dar_escudo(quanto: int, duracao: float) -> void:
	if not morto and quanto >= escudo:
		escudo = quanto
		escudo_restante = duracao


## Executada só no host.
func deixar_lento(quanto: float, duracao: float) -> void:
	if not morto:
		duracao *= heroi.resistencia
		lentidao = maxf(lentidao, quanto)
		lentidao_restante = maxf(lentidao_restante, duracao)


## Executada só no host: muda uma propriedade por um tempo. Se já houver uma mais forte, ela fica.
func dar_estado(qual: StringName, valor: Variant, duracao: float) -> void:
	if morto:
		return
	if qual in [&"dancando", &"gravidade"]:
		duracao *= heroi.resistencia
	if not _estados.has(qual):
		_estados[qual] = {"normal": get(qual), "restante": duracao}
	elif valor is float:
		var normal: float = _estados[qual].normal
		var atual: float = get(qual)
		if absf(atual - normal) > absf(valor - normal) + 0.001:
			return
	_estados[qual].restante = maxf(_estados[qual].restante, duracao)
	set(qual, valor)


func limpar_estados() -> void:
	for qual: StringName in _estados:
		set(qual, _estados[qual].normal)
	_estados.clear()


## Executada só no host: tira só o que atrapalha, e mantém os reforços do time.
func limpar_prisoes() -> void:
	for qual: StringName in [&"dancando", &"amaldicoado", &"gravidade"]:
		if _estados.has(qual) and (qual != &"gravidade" or gravidade < 0.0):
			set(qual, _estados[qual].normal)
			_estados.erase(qual)


## Executada só no host. Atacar encerra a invisibilidade.
func ocultar(duracao: float) -> void:
	oculto = duracao > 0.0 and not morto
	oculto_restante = duracao


## Milissegundos de partida.
func relogio() -> int:
	return _jogo.agora()


## Executada só no host, no meio de um dano: a explosão espera o dano terminar.
func ressuscitar(dados: Dictionary) -> void:
	_jogo.poderes.ressuscitar.call_deferred(self, dados)


func foi_derrotado() -> bool:
	return morto


## Executada só no host, a cada quadro: cura fora de combate e renascimento.
func atualizar_no_host(delta: float) -> void:
	protecao = maxf(protecao - delta, 0.0)
	escudo_restante -= delta
	if escudo > 0 and escudo_restante <= 0.0:
		escudo = 0
	oculto_restante -= delta
	if oculto and (morto or oculto_restante <= 0.0):
		oculto = false
	lentidao_restante -= delta
	if lentidao > 0.0 and lentidao_restante <= 0.0:
		lentidao = 0.0
	for qual: StringName in _estados.keys():
		_estados[qual].restante -= delta
		if _estados[qual].restante <= 0.0:
			set(qual, _estados[qual].normal)
			_estados.erase(qual)
	if morto:
		tempo_morto += delta
		if tempo_morto >= _jogo.tempo_para_renascer():
			_jogo.renascer(self)
		return
	tempo_sem_dano += delta
	if tempo_sem_dano >= heroi.espera_regenerar and vida < heroi.vida_maxima:
		_cura += REGENERACAO * (Ritmo.REGENERACAO if ritmo else 1.0) * delta
		if _cura >= 5.0:
			_cura -= 5.0
			vida = mini(vida + 5, heroi.vida_maxima)


## Chamada pelo host no PC de quem vai renascer.
func voltar_ao_mapa(pos: Vector3, giro: float) -> void:
	position = pos
	rotation.y = giro
	cabeca.rotation.x = 0.0
	velocity = Vector3.ZERO
	_arrancada = 0.0
	_salto = 0.0
	rede_posicao = pos
	rede_giro = giro


func _mostrar_vida(perdeu: bool) -> void:
	if local():
		_jogo.hud.definir_vida(vida, heroi.vida_maxima, escudo, perdeu)
		if perdeu:
			tremer(0.35)
			Sons.na_tela(_jogo, "ferido", -5.0)


## Parado no ar e sem esbarrar em ninguém, como no circuito do Mergold.
func _intangivel() -> bool:
	return rede_ultimate and not morto and heroi.intangivel_na_ultimate()


func _atualizar_colisao() -> void:
	# Quem está caído continua apoiado no chão, mas não pode ser atingido.
	var camada := 0 if morto or _intangivel() else 1
	if collision_layer != camada:
		collision_layer = camada


func _ao_mudar_morto() -> void:
	_atualizar_colisao()
	_atualizar_visibilidade()
	if morto:
		Sons.no_mapa(_jogo, "morte", global_position + Vector3.UP)
		for i in 14:
			Efeitos.faisca(_jogo, global_position + Vector3(randf_range(-0.5, 0.5), randf_range(0.1, 1.8), randf_range(-0.5, 0.5)))
	if is_multiplayer_authority():
		_golpe = 0.0
		heroi.reiniciar()
		_salto = 0.0
		parar_arrancada()
		if not morto:
			encher_pente()
			if local():
				_jogo.hud.esconder_morte()
				Sons.na_tela(_jogo, "renascer", -6.0)


func _ao_mudar_forma() -> void:
	_golpe = 0.0
	_golpe_enviado = true
	_salto = 0.0
	parar_arrancada()
	heroi.mudar_forma(forma)
	if not morto:
		heroi.mostrar_efeito(_jogo, "forma", global_position, 0.0)
	_mostrar_vida(false)
	if local():
		_jogo.hud.configurar_heroi(heroi)


## Troca o corpo, as mãos na tela e o tamanho do personagem.
func vestir(novo: ModeloHeroi, nova_mao_e: Node3D, nova_mao_d: Node3D, olhos: float, altura: float, raio: float) -> void:
	corpo.visible = false
	novo.visible = true
	corpo = novo
	corpo.pintar(_cor)
	mao_e.transform = _repouso_e
	mao_d.transform = _repouso_d
	mao_e.visible = false
	mao_d.visible = false
	mao_e = nova_mao_e
	mao_d = nova_mao_d
	_repouso_e = mao_e.transform
	_repouso_d = mao_d.transform
	mao_e.visible = true
	mao_d.visible = true
	_altura_olhos = olhos
	altura_critico = olhos - 0.17
	var capsula := CapsuleShape3D.new()
	capsula.radius = raio
	capsula.height = altura
	$Colisao.shape = capsula
	$Colisao.position.y = altura / 2.0


func _atualizar_visibilidade() -> void:
	var meu := local()
	var some := oculto and not meu and (time == 0 or _jogo.meu_time() != time)
	arma.visible = (meu and not morto) or (heroi is Alwin and not meu and not some)
	modelo.visible = not meu and not some
	$Nome.visible = not meu and not morto and not some
	$BarraVida.visible = not meu and not morto and not some
