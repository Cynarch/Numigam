class_name Rebite
extends Heroi
## Rebite, o troll mecânico: tank que fica perto do time e divide o dano com ele.
## Passiva: Sangue de Troll (como todo troll, começa a se curar mais cedo: `espera_regenerar`).
## Clique: chave gigante | E: Gerador de Campo | Botão direito: Rebitador | Shift: Salto Guardião (no aliado mirado) | Q: Fortaleza

@export_group("Chave (clique)")
@export var chave_dano := 34
@export var chave_alcance := 3.3
@export var chave_intervalo := 0.7
@export_group("Gerador de Campo (E)")
@export var gerador_vida := 140
@export var gerador_tempo := 8.0
@export var gerador_raio := 4.5
@export_group("Rebitador (botão direito)")
@export var rebites_tempo := 1.0        # segundos com o pé preso no chão
@export_group("Salto Guardião (Shift)")
@export var salto_alcance := 13.0       # sem aliado na mira
@export var salto_alcance_aliado := 20.0
@export var salto_dano := 30
@export var salto_raio := 3.6
@export var elo_tempo := 4.0            # metade do dano do aliado vem para o Rebite
@export_group("Fortaleza (Q)")
@export var fortaleza_raio := 8.0
@export var fortaleza_devolve := 12     # dano em quem acerta alguém protegido

const VERDE := Color("9dff5a")

var _espera_chave := 0.0
var _destino_bot := Vector3.INF


func _ready() -> void:
	alcance_aliado = salto_alcance_aliado


func _usar_habilidade_1() -> void:
	jogador.golpear("gerador")


func _usar_habilidade_2() -> void:
	var para := _destino_bot
	_destino_bot = Vector3.INF
	var id := 0
	if aliado_mirado:
		id = aliado_mirado.id()
		var volta := jogador.global_position - aliado_mirado.global_position
		para = aliado_mirado.global_position + Vector3(volta.x, 0, volta.z).normalized() * 1.2
	elif para == Vector3.INF:
		para = jogador.ponto_no_chao(salto_alcance)
	jogador.saltar_para(para)
	jogador.golpear("salto:%d" % id)


func ao_pousar() -> void:
	jogador.golpear("pouso")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("fortaleza")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera_chave = maxf(_espera_chave - delta, 0.0)
	if atacando and _espera_chave <= 0.0 and not jogador.golpeando():
		_espera_chave = chave_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"dano": chave_dano, "alcance": chave_alcance, "recarga": chave_intervalo,
				"duracao": chave_intervalo * 0.92, "todos": true, "arma": "chave gigante"}
		"gerador":
			return {
				"constroi": {"tipo": "gerador", "vida": gerador_vida, "tempo": gerador_tempo, "raio": gerador_raio, "cor": VERDE},
				"dano": 0, "alcance": 1.5, "recarga": recarga_1, "duracao": 0.45, "arma": "gerador"}
		"f":
			return {
				"forma": "linha", "largura": 0.9, "momento": 0.3, "lentidao": 1.0, "tempo_lentidao": rebites_tempo,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.45, "arma": "rebitador"}
		"salto":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "elo": elo_tempo, "momento": 0.0,
				"dano": 0, "alcance": salto_alcance_aliado, "recarga": recarga_2, "duracao": 0.5, "arma": "salto"}
		"pouso":
			return {
				"forma": "area", "todos": true, "momento": 0.0, "empurrao": 7.0, "subida": 4.0,
				"dano": salto_dano, "alcance": salto_raio, "recarga": recarga_2, "duracao": 0.4, "arma": "salto guardião"}
		"fortaleza":
			return {"dano": 0, "alcance": fortaleza_raio, "recarga": 15.0, "duracao": 0.8, "arma": "fortaleza"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	match tipo.get_slice(":", 0):
		"f":
			Efeitos.rebites(jogo, pe + Vector3.UP * 1.1 - jogador.global_basis.z * 0.8, fim)
		"salto":
			Efeitos.onda_no_chao(jogo, pe, 2.0, VERDE)
		"pouso":
			Efeitos.onda_no_chao(jogo, pe, alcance, VERDE)
			Efeitos.pedras(jogo, pe + Vector3.UP * 0.2, alcance * 0.7, 10, Color("6b6f75"))
			jogo.tremer_perto(pe, 14.0)
		"fortaleza":
			var campo := Cupula.new()
			campo.raio = alcance
			campo.cor = VERDE
			campo.dono = jogador
			jogador.add_child(campo)
			Efeitos.onda_no_chao(jogo, pe, alcance, VERDE)
			jogo.tremer_perto(pe, 18.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			# A chave varre a tela, indo e voltando.
			var corte := smoothstep(0.12, 0.45, t)
			p[2] = Vector3(lerpf(0.12, -0.5, corte) if lado > 0.0 else lerpf(-0.5, 0.12, corte), 0.12, -0.18) * ativo
			p[3] = Vector3(-0.5, lerpf(-0.7, 1.1, corte) if lado > 0.0 else lerpf(1.1, -0.7, corte), 0.5 * lado) * ativo
		"gerador":
			p[0] = Vector3(0.16, -0.1, -0.22) * ativo
			p[1] = Vector3(-0.5, 0, 0) * ativo
		"f":
			p[0] = Vector3(0.18, 0.12, -0.16) * ativo + Vector3(0, 0, 0.12) * smoothstep(0.3, 0.4, t) * ativo
			p[1] = Vector3(0.15, 0.1, 0) * ativo
		"salto":
			p[2] = Vector3(-0.1, 0.3, 0.1) * ativo
			p[3] = Vector3(0.9, 0, 0) * ativo
		"pouso", "fortaleza":
			p[2] = Vector3(-0.15, -0.16, -0.2) * ativo
			p[3] = Vector3(-0.8, 0, 0) * ativo
			p[0] = Vector3(0.05, -0.12, -0.1) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


func pensar_bot(bot: Bot, alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < chave_alcance - 0.3 and bot.mira_boa(35.0)
	if vendo and distancia > 2.5 and distancia < melee_alcance - 0.5 and bot.mira_boa(5.0) and bot.chance_por_segundo(1.2):
		bot.cmd.melee = true
	if vendo and distancia < 5.0 and jogador.tempo_sem_dano < 1.0 and bot.chance_por_segundo(2.0):
		bot.cmd.habilidade_1 = true
	if espera_2 <= 0.0:
		aliado_mirado = jogador.aliado_em_perigo(salto_alcance_aliado - 1.0)
		if aliado_mirado and aliado_mirado.global_position.distance_to(jogador.global_position) > 4.0:
			bot.cmd.habilidade_2_agora = true
		elif vendo and distancia > 5.0 and distancia < salto_alcance and bot.mira_boa(12.0) and bot.chance_por_segundo(1.0):
			aliado_mirado = null
			_destino_bot = alvo.global_position
			bot.cmd.habilidade_2_agora = true
	if carga >= 100.0 and vendo and distancia < 5.0:
		bot.cmd.ultimate = true
