class_name Sillus
extends Heroi
## Sillusjargunbandonio, gnomo da Liga dos Construtores: decide quem pesa e quem flutua.
## Clique: pedras que orbitam | E: Atração (puxa o aliado mirado até você; sem aliado, as pedras viram um escudo)
## F: Levitar (prende o inimigo no ar) | Shift: Campo Leve (o time salta alto, inimigos ficam lentos)
## Q: Gravidade Zero: todos os inimigos da área sobem e despencam
## Passiva: Pés Leves (cai devagar).

@export_group("Pedras (clique)")
@export var pedra_dano := 20
@export var pedra_alcance := 15.0
@export var pedra_intervalo := 0.5
@export_group("Atração (E)")
@export var atracao_alcance := 22.0
@export var atracao_escudo := 60
@export var orbita_escudo := 45            # escudo próprio, sem aliado na mira
@export_group("Passiva: Pés Leves")
@export var queda_leve := 6.0              # velocidade máxima ao cair
@export_group("Levitar (F)")
@export var levitar_tempo := 1.5
@export_group("Campo Leve (Shift)")
@export var campo_alcance := 16.0
@export var campo_raio := 5.0
@export var campo_tempo := 8.0
@export_group("Gravidade Zero (Q)")
@export var zero_alcance := 20.0
@export var zero_raio := 6.5
@export var zero_tempo := 2.2
@export var zero_dano := 30                # ao subir
@export var zero_queda := 65               # ao despencar

const LEVE := Color("ff9ff0")

var _espera := 0.0


func _init() -> void:
	alcance_aliado = 22.0


func _ready() -> void:
	queda_maxima = queda_leve


func _usar_habilidade_1() -> void:
	if aliado_mirado:
		jogador.golpear("atracao:%d" % aliado_mirado.id())
	else:
		jogador.golpear("orbita")


func _usar_habilidade_2() -> void:
	jogador.golpear("campo")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("zero")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if atacando and _espera <= 0.0 and not jogador.golpeando():
		_espera = pedra_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"forma": "linha", "largura": 0.55, "momento": 0.25, "dano": pedra_dano, "alcance": pedra_alcance,
				"recarga": pedra_intervalo, "duracao": pedra_intervalo * 0.9, "arma": "pedra em órbita"}
		"atracao":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "puxa_aliado": atracao_escudo, "momento": 0.1,
				"dano": 0, "alcance": atracao_alcance, "recarga": recarga_1, "duracao": 0.4, "arma": "atração"}
		"orbita":
			return {
				"escudo": orbita_escudo, "tempo_escudo": 3.5, "so_eu": true, "momento": 0.1,
				"dano": 0, "alcance": 1.0, "recarga": recarga_1, "duracao": 0.4, "arma": "escudo de pedras"}
		"f":
			return {
				"forma": "linha", "largura": 0.9, "momento": 0.3, "flutua": levitar_tempo,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.45, "arma": "levitação"}
		"campo":
			return {
				"dano": 0, "alcance": campo_alcance, "momento": 0.3, "recarga": recarga_2, "duracao": 0.5, "arma": "campo leve",
				"zona": {"tipo": "leve", "nos_pes": false, "raio": campo_raio, "tempo": campo_tempo, "gravidade": 0.45, "lentidao": 0.35, "cor": LEVE}}
		"zero":
			return {
				"dano": 0, "alcance": zero_alcance, "momento": 0.3, "recarga": 10.0, "duracao": 0.8, "arma": "gravidade zero",
				"gravidade_zero": {"raio": zero_raio, "espera": 0.5, "tempo": zero_tempo, "dano": zero_dano, "queda": zero_queda,
					"cor": LEVE, "arma": "gravidade zero"}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, _alcance: float) -> void:
	var pe := jogador.global_position
	var mao := pe + Vector3.UP * 1.05 - jogador.global_basis.z * 0.5 + jogador.global_basis.x * 0.25
	match tipo.get_slice(":", 0):
		"basico":
			var parede := jogo.primeiro_bloco(mao, fim)
			Efeitos.pedrada(jogo, mao, parede.position if not parede.is_empty() else fim)
		"atracao":
			var quem := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
			if quem:
				for i in 3:
					Efeitos.raio(jogo, mao, quem.global_position + Vector3.UP * 0.9, LEVE, 0.03, 0.3)
		"orbita":
			Efeitos.onda_no_chao(jogo, pe, 1.6, LEVE)
			Efeitos.pedras_flutuando(jogo, pe, 1.2, 6, LEVE)
		"f":
			Efeitos.raio(jogo, mao, fim, LEVE, 0.04, 0.12)
			Efeitos.pedras_flutuando(jogo, fim - Vector3.UP, 1.2, 8, LEVE)
		"campo", "zero":
			Efeitos.clarao(jogo, mao, 1.0, LEVE)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.55, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			p[2 if lado > 0.0 else 0] = Vector3(-0.08 * lado, 0.08, -0.22) * ativo
		"atracao", "orbita":
			for i in [0, 2]:
				p[i] = Vector3(0.1 if i == 0 else -0.1, 0.1, lerpf(-0.3, 0.15, smoothstep(0.2, 0.6, t))) * ativo
		"f", "campo", "zero":
			for i in [0, 2]:
				p[i] = Vector3(0.08 if i == 0 else -0.08, lerpf(-0.05, 0.32, smoothstep(0.15, 0.5, t)), -0.12) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(7.0, 13.0)


func segue_aliados() -> bool:
	return true


func aliado_do_bot() -> Jogador:
	if espera_1 > 0.0:
		return null
	var j := jogador.aliado_em_perigo(atracao_alcance - 1.0)
	return j if j and j.global_position.distance_to(jogador.global_position) > 5.0 else null


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance_aliado)
	bot.cmd.habilidade_1 = aliado_mirado == aliado


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	bot.cmd.atirar = vendo and distancia < pedra_alcance - 1.0 and bot.mira_boa(3.0)
	bot.cmd.melee = vendo and distancia < melee_alcance - 1.0 and bot.mira_boa(4.0) and bot.chance_por_segundo(1.0)
	if vendo and distancia < 10.0 and bot.mira_boa(8.0) and bot.chance_por_segundo(0.6):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	# Sem aliado para puxar, levanta o escudo quando está apanhando.
	if vendo and jogador.vida < vida_maxima * 0.6 and jogador.tempo_sem_dano < 0.5 and bot.chance_por_segundo(1.5):
		bot.cmd.habilidade_1 = true
	bot.cmd.ultimate = carga >= 100.0 and vendo and distancia < zero_alcance - 4.0 and bot.mira_boa(6.0)
