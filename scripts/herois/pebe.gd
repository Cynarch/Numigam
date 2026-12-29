class_name Pebe
extends Heroi
## Pebe, o golem de pedra: tank lento que muda o mapa. Passiva: Pés de Rocha (`firmeza`: voa menos longe quando é empurrado).
## Leva um gnomo no ombro. Se o golem cai, o gnomo escapa e continua a luta sozinho.
## Clique: punhos (o terceiro é uma marretada) | E: Casca de Pedra (no aliado mirado ou em si)
## F: Rachadura | Shift: Muro (segure para mirar) | Q: Gnomo Maluco (anel de pedra e chuva de meteoros)
## Só o gnomo: clique cajadada | E: cambalhota | F: pedrada | Q: constrói outro golem

@export_group("Punhos (clique)")
@export var punho_dano := 36
@export var punho_alcance := 3.1
@export var punho_intervalo := 0.8
@export var marretada_dano := 52
@export_group("Casca de Pedra (E)")
@export var casca_escudo := 80
@export var casca_tempo := 5.0
@export var casca_alcance := 16.0
@export var estilhaco_dano := 35
@export var estilhaco_raio := 4.0
@export_group("Rachadura (F)")
@export var rachadura_subida := 7.0
@export_group("Muro (Shift)")
@export var muro_vida := 200
@export var muro_tempo := 5.0
@export var muro_alcance := 11.0
@export_group("Gnomo Maluco (Q)")
@export var montanha_dano := 60
@export var montanha_raio := 7.5
@export var montanha_escudo := 100
@export var meteoros := 9          # o último é gigante: dobro do dano e do tamanho
@export var meteoro_dano := 22
@export var meteoro_raio := 2.2
@export_group("Gnomo sozinho")
@export var gnomo_vida := 90
@export var gnomo_velocidade := 1.08
@export var cajado_dano := 14
@export var pedrada_dano := 18
@export var pedrada_recarga := 2.5
@export var cambalhota_recarga := 4.0
@export var gnomo_carga_por_segundo := 10.0  # % da ultimate por segundo
@export var gnomo_dano_para_ultimate := 200.0
@export var tempo_de_construir := 1.6
@export var vida_refeito := 300    # vida do golem reconstruído

const RUNA := Color("5dffb0")
const OMBRO_DO_GNOMO := Vector3(-0.55, 2.3, -0.1)
const SIMBOLOS_DO_GNOMO: Array[IconeHabilidade.Simbolo] = [
	IconeHabilidade.Simbolo.PEDRADA, IconeHabilidade.Simbolo.ARRANCADA,
	IconeHabilidade.Simbolo.MURO, IconeHabilidade.Simbolo.GOLEM]

var _espera_punho := 0.0
var _combo := 0
var _tempo_combo := 0.0
var _previa: MeshInstance3D
var _carga_do_golem := 0.0
var _do_golem := {}  # valores da forma normal, para devolver quando o golem volta

@onready var _corpos: Array[Node] = jogador.get_node("Modelo").get_children()  # golem e gnomo
@onready var _maos: Node3D = jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa")
@onready var _gnomo_na_tela: ModeloGnomo = _maos.get_node("GnomoTela")


func _ready() -> void:
	alcance_aliado = casca_alcance
	for p: String in ["vida_maxima", "velocidade", "firmeza", "recarga_1", "melee_recarga", "carga_por_segundo",
			"dano_para_ultimate", "duracao_ultimate", "simbolos", "alcance_aliado", "altura_corpo"]:
		_do_golem[p] = get(p)


func sozinho() -> bool:
	return jogador.forma == 1


## Só no host: o golem cai, mas o gnomo sai vivo.
func sobreviver() -> bool:
	if sozinho():
		return false
	jogador.forma = 1
	jogador.vida = gnomo_vida
	jogador.escudo = 0
	jogador.lentidao = 0.0
	jogador.protecao = 1.0
	return true


func mudar_forma(forma: int) -> void:
	var gnomo := forma == 1
	if mirando:
		mirando = false
		_mirar_habilidade_2(false)
	aliado_mirado = null
	espera_1 = 0.0
	espera_2 = 0.0
	espera_melee = 0.0
	ultimate_restante = 0.0
	_espera_punho = 0.0
	_combo = 0
	for p: String in _do_golem:
		set(p, _do_golem[p])
	if gnomo:
		_carga_do_golem = carga
		carga = 0.0
		vida_maxima = gnomo_vida
		velocidade = gnomo_velocidade
		firmeza = 0.0
		recarga_1 = cambalhota_recarga
		melee_recarga = pedrada_recarga
		carga_por_segundo = gnomo_carga_por_segundo
		dano_para_ultimate = gnomo_dano_para_ultimate
		duracao_ultimate = tempo_de_construir
		simbolos = SIMBOLOS_DO_GNOMO
		alcance_aliado = 0.0
		altura_corpo = 0.85
		jogador.vestir(_corpos[1], _maos.get_node("GnomoMaoE"), _maos.get_node("GnomoMaoD"), 0.85, 1.05, 0.32)
	else:
		carga = _carga_do_golem
		jogador.vestir(_corpos[0], _maos.get_node("MaoE"), _maos.get_node("MaoD"), 1.75, 2.0, 0.55)
	jogador.get_node("Nome").position.y = 1.72 if gnomo else 3.2
	jogador.get_node("BarraVida").position.y = 1.48 if gnomo else 2.96
	if jogador.is_multiplayer_authority():
		jogador.rede_ultimate = false
		if gnomo:
			jogador.velocity = Vector3.UP * 7.0  # pula para fora


func fator_velocidade(em_ultimate: bool) -> float:
	return 0.15 if sozinho() and em_ultimate else velocidade


## O gnomo não tem a habilidade do Shift.
func tem_recurso(habilidade: int) -> bool:
	return not (sozinho() and habilidade == 2) and super(habilidade)


func _process(delta: float) -> void:
	# Na ultimate, dá para ver o gnomo agitando o cajado ao lado da câmera.
	_gnomo_na_tela.visible = jogador.local() and not sozinho() and jogador.rede_ultimate
	if _gnomo_na_tela.visible:
		_gnomo_na_tela.sentar(true, 0.0, delta)


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_tempo_combo -= delta
	if _tempo_combo <= 0.0:
		_combo = 0
	super(delta, livre, cmd)


func _usar_habilidade_1() -> void:
	if sozinho():
		var m := jogador.cmd.mover if jogador.cmd.mover != Vector2.ZERO else Vector2(0, -1)
		jogador.arrancar((jogador.global_basis * Vector3(m.x, 0, m.y)).normalized() * 17.0, 0.22, true)
		return
	jogador.golpear("casca:%d" % (aliado_mirado.id() if aliado_mirado else 0))


func _usar_habilidade_2() -> void:
	jogador.golpear("muro")
	jogador.pedir_muro(_lugar_do_muro(), jogador.rotation.y)


func _usar_ultimate() -> void:
	super()
	jogador.golpear("construir" if sozinho() else "montanha")


## O muro nasce onde a mira toca o chão, sem encostar no Pebe.
func _lugar_do_muro() -> Vector3:
	var frente := -jogador.global_basis.z
	var eu := jogador.global_position
	var p := eu + frente * 3.0 if jogador.bot else jogador.ponto_no_chao(muro_alcance)
	if Vector2(p.x - eu.x, p.z - eu.z).length() < 1.8:
		p = Vector3(eu.x, p.y, eu.z) + frente * 1.8
	return p


func _mirar_habilidade_2(ativo: bool) -> void:
	if not jogador.local():
		return
	if _previa == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(RUNA, 0.35)
		var malha := BoxMesh.new()
		malha.size = Construcao.MURO
		malha.material = m
		_previa = MeshInstance3D.new()
		_previa.mesh = malha
		_previa.top_level = true
		_previa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jogador.add_child(_previa)
	_previa.visible = ativo
	if ativo:
		_previa.global_position = _lugar_do_muro() + Vector3.UP * Construcao.MURO.y / 2.0
		_previa.global_rotation = Vector3(0, jogador.rotation.y, 0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera_punho = maxf(_espera_punho - delta, 0.0)
	if atacando and not mirando and _espera_punho <= 0.0 and not jogador.golpeando():
		if sozinho():
			_espera_punho = 0.5
			jogador.golpear("basico")
			return
		_combo += 1
		_tempo_combo = 2.0
		_espera_punho = punho_intervalo
		if _combo >= 3:
			_combo = 0
			_espera_punho = punho_intervalo * 1.25
			jogador.golpear("marretada")
		else:
			jogador.golpear("basico")


func _golpes_do_gnomo(tipo: String) -> Dictionary:
	match tipo:
		"basico":
			return {
				"dano": cajado_dano, "alcance": 2.3, "recarga": 0.5, "duracao": 0.45, "arma": "cajadada"}
		"f":
			return {
				"forma": "linha", "largura": 0.55, "dano": pedrada_dano, "alcance": 15.0, "momento": 0.4,
				"recarga": pedrada_recarga, "duracao": 0.45, "arma": "pedrada"}
		"construir":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.0, "recarga": tempo_de_construir, "duracao": tempo_de_construir,
				"refaz": tempo_de_construir, "arma": "golem novo"}
	return {}


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	if sozinho():
		return _golpes_do_gnomo(tipo)
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"dano": punho_dano, "alcance": punho_alcance, "recarga": punho_intervalo,
				"duracao": punho_intervalo * 0.92, "todos": true, "arma": "punho de pedra"}
		"marretada":
			return {
				"dano": marretada_dano, "alcance": punho_alcance + 0.5, "recarga": punho_intervalo * 2.0, "momento": 0.42,
				"duracao": punho_intervalo * 1.15, "todos": true, "empurrao": 5.0, "subida": 3.5, "arma": "marretada"}
		"casca":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "casca": {"escudo": casca_escudo, "tempo": casca_tempo},
				"dano": 0, "alcance": casca_alcance, "recarga": recarga_1, "duracao": 0.5, "momento": 0.25, "arma": "casca de pedra"}
		"f":
			return {
				"forma": "linha", "largura": 1.3, "todos": true, "momento": 0.4, "subida": rachadura_subida,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.65, "arma": "rachadura"}
		"muro":
			return {"dano": 0, "alcance": 1.0, "recarga": recarga_2, "duracao": 0.5, "momento": 0.0, "arma": "muro"}
		"montanha":
			return {
				"forma": "area", "todos": true, "momento": 0.5, "subida": 5.0, "lentidao": 0.4, "tempo_lentidao": 3.0,
				"escudo": montanha_escudo, "tempo_escudo": duracao_ultimate, "arena": montanha_raio, "cor": RUNA,
				"chuva": {"quantos": meteoros, "raio": montanha_raio + 2.0, "dano": meteoro_dano, "raio_queda": meteoro_raio},
				"dano": montanha_dano, "alcance": montanha_raio, "recarga": 15.0, "duracao": 0.9, "arma": "montanha"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	match tipo.get_slice(":", 0):
		"marretada":
			Efeitos.pedras(jogo, Vector3(fim.x, pe.y + 0.4, fim.z), 1.8, 8)
			jogo.tremer_perto(pe, 10.0)
		"f":
			if sozinho():
				Efeitos.pedrada(jogo, pe + Vector3.UP * 0.8 - jogador.global_basis.z * 0.4, fim)
				return
			Efeitos.rachadura(jogo, pe, -jogador.global_basis.z, alcance)
			jogo.tremer_perto(pe, 14.0)
		"forma":
			Efeitos.pedras(jogo, pe + Vector3.UP * 1.1, 4.0, 34)
			Efeitos.onda_no_chao(jogo, pe, 3.5, RUNA)
			jogo.tremer_perto(pe, 14.0)
		"construir":
			Efeitos.montar_golem(jogo, pe, tempo_de_construir)
		"montanha":
			Efeitos.onda_no_chao(jogo, pe, alcance, RUNA)
			Efeitos.pedras(jogo, pe + Vector3.UP * 0.4, alcance * 0.8, 24)
			jogo.tremer_perto(pe, 28.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.65, 1.0, t))
	if sozinho():
		match tipo:
			"basico":
				p[2] = Vector3(-0.2, 0.05, -0.25) * ativo
				p[3] = Vector3(lerpf(0.6, -1.1, smoothstep(0.1, 0.4, t)), 0.3, 0) * ativo
			"f":
				p[0] = Vector3(0.2, 0.25, 0.1).lerp(Vector3(0.15, 0.12, -0.35), smoothstep(0.2, 0.45, t)) * ativo
			"construir":
				var treme := sin(t * 60.0) * 0.02
				p[0] = Vector3(0.05, 0.32 + treme, -0.05) * ativo
				p[2] = Vector3(-0.05, 0.3 - treme, -0.05) * ativo
		return p
	match tipo.get_slice(":", 0):
		"basico":
			var vai := smoothstep(0.12, 0.36, t) * (1.0 - smoothstep(0.55, 1.0, t))
			var i := 2 if lado > 0.0 else 0
			p[i] = Vector3(-0.26 * lado, 0.12, -0.45) * vai + Vector3(0, 0, 0.16) * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.12, 0.3, t))
			p[i + 1] = Vector3(0.1, 0.3 * lado, 0) * vai
		"marretada", "montanha":
			var meio := 0.42 if tipo == "marretada" else 0.5
			var sobe := smoothstep(0.0, meio * 0.7, t) * (1.0 - smoothstep(meio * 0.8, meio, t))
			var desce := smoothstep(meio * 0.85, meio, t) * (1.0 - smoothstep(0.75, 1.0, t))
			for i in [0, 2]:
				var s := 1.0 if i == 0 else -1.0
				p[i] = Vector3(0.12 * s, 0.38 * sobe - 0.12 * desce, -0.1 * sobe - 0.3 * desce)
				p[i + 1] = Vector3(0.7 * sobe - 0.5 * desce, 0, 0)
		"casca":
			p[0] = Vector3(0.12, 0.2, -0.3) * ativo
			p[1] = Vector3(0.6, 0, 0.3) * ativo
		"f":
			p[2] = Vector3(-0.2, -0.16, -0.3) * ativo
			p[3] = Vector3(-0.6, 0, 0) * ativo
		"muro":
			for i in [0, 2]:
				p[i] = Vector3(0, 0.26, -0.15) * ativo
				p[i + 1] = Vector3(0.7, 0, 0) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(6.0, 11.0) if sozinho() else Vector2(0.0, 2.0)


## Sozinho, o gnomo foge de perto, joga pedras e refaz o golem assim que pode.
func _pensar_gnomo(bot: Bot, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < 2.1 and bot.mira_boa(35.0)
	bot.cmd.melee = vendo and distancia < 13.0 and bot.mira_boa(4.0) and bot.chance_por_segundo(3.0)
	bot.cmd.habilidade_1 = vendo and distancia < 4.0 and bot.chance_por_segundo(1.5)
	bot.cmd.ultimate = carga >= 100.0 and (distancia > 3.5 or bot.chance_por_segundo(0.5))


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	if sozinho():
		_pensar_gnomo(bot, distancia, vendo)
		return
	bot.cmd.atirar = vendo and distancia < punho_alcance - 0.3 and bot.mira_boa(35.0)
	if mirando:
		bot.cmd.habilidade_2 = bot.tempo_mirando < 0.2
		return
	if vendo and distancia < melee_alcance - 1.5 and bot.mira_boa(8.0) and bot.chance_por_segundo(1.0):
		bot.cmd.melee = true
	if espera_1 <= 0.0:
		aliado_mirado = jogador.aliado_em_perigo(casca_alcance - 1.0)
		if aliado_mirado or vendo and distancia < 4.0 and jogador.tempo_sem_dano < 1.0:
			bot.cmd.habilidade_1 = true
	# Muro: corta o caminho do adversário quando está em apuros.
	if vendo and distancia > 4.0 and distancia < 10.0 and jogador.vida < vida_maxima * 0.6 and bot.mira_boa(10.0) and bot.chance_por_segundo(1.5):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	if carga >= 100.0 and vendo and distancia < 5.0:
		bot.cmd.ultimate = true
