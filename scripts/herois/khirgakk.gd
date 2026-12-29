class_name Khirgakk
extends Heroi
## Thervavt Khirgakk VIII, anão paladino de armadura dourada: tank que segura a frente e protege quem está ao lado.
## Clique: martelo | Botão direito: Julgamento | E: Juramento (escudo no aliado mirado) | Shift: Investida | Q: Solo Sagrado
## Passiva: Fé de Ferro (com escudo, sofre um pouco menos de dano).

@export_group("Martelo (clique)")
@export var martelo_dano := 36
@export var martelo_alcance := 3.2
@export var martelo_intervalo := 0.75
@export_group("Julgamento (botão direito)")
@export var julgamento_lentidao := 0.5
@export var julgamento_tempo := 1.5
@export_group("Juramento (E)")
@export var juramento_alcance := 18.0
@export var juramento_escudo := 80         # no aliado
@export var juramento_proprio := 55        # sem aliado na mira
@export var juramento_tempo := 4.0
@export_group("Investida (Shift)")
@export var investida_velocidade := 17.0
@export var investida_tempo := 0.32
@export var investida_dano := 25
@export var investida_empurrao := 9.0
@export_group("Solo Sagrado (Q)")
@export var solo_raio := 6.5
@export var solo_dano := 45                # na batida
@export var solo_escudo := 60              # até quanto o escudo do time enche lá dentro
@export var solo_escudo_ritmo := 5         # quanto enche a cada 0,25 s
@export var solo_lentidao := 0.3
@export_group("Passiva: Fé de Ferro")
@export_range(0.0, 1.0) var fe_reducao := 0.08

const LUZ := Color("ffd45e")

var _espera_martelo := 0.0


func _ready() -> void:
	alcance_aliado = juramento_alcance


func _usar_melee() -> void:
	jogador.golpear("julgamento")


func _usar_habilidade_1() -> void:
	jogador.golpear("juramento:%d" % (aliado_mirado.id() if aliado_mirado else 0))


func _usar_habilidade_2() -> void:
	var frente := -jogador.global_basis.z
	jogador.arrancar(Vector3(frente.x, 0, frente.z).normalized() * investida_velocidade, investida_tempo)
	jogador.golpear("investida")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("sagrado")


func ajustar_dano_sofrido(dano: int) -> int:
	return roundi(dano * (1.0 - fe_reducao)) if jogador.escudo > 0 else dano


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera_martelo = maxf(_espera_martelo - delta, 0.0)
	if atacando and _espera_martelo <= 0.0 and not jogador.golpeando():
		_espera_martelo = martelo_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"dano": martelo_dano, "alcance": martelo_alcance, "recarga": martelo_intervalo,
				"duracao": martelo_intervalo * 0.92, "todos": true, "arma": "martelo sagrado"}
		"julgamento":
			return {
				"forma": "linha", "largura": 1.1, "todos": true, "momento": 0.4,
				"lentidao": julgamento_lentidao, "tempo_lentidao": julgamento_tempo,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.6, "arma": "julgamento"}
		"juramento":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "momento": 0.15,
				"fortalece": {
					"aliado": {"escudo": juramento_escudo, "tempo": juramento_tempo, "limpa": true},
					"eu": {"escudo": juramento_proprio, "tempo": juramento_tempo, "limpa": true}},
				"dano": 0, "alcance": juramento_alcance, "recarga": recarga_1, "duracao": 0.45, "arma": "juramento"}
		"investida":
			return {
				"todos": true, "momento": 0.6, "empurrao": investida_empurrao, "subida": 2.5,
				"dano": investida_dano, "alcance": 3.0, "recarga": recarga_2, "duracao": investida_tempo / 0.6, "arma": "investida"}
		"sagrado":
			return {
				"forma": "area", "todos": true, "momento": 0.4,
				"dano": solo_dano, "alcance": solo_raio, "recarga": 10.0, "duracao": 0.8, "arma": "solo sagrado",
				"zona": {"tipo": "sagrado", "nos_pes": true, "raio": solo_raio, "tempo": duracao_ultimate, "escudo": solo_escudo,
					"ritmo": solo_escudo_ritmo, "lentidao": solo_lentidao, "cor": LUZ}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, _fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	var frente := -jogador.global_basis.z
	match tipo.get_slice(":", 0):
		"julgamento":
			for i in 5:
				var ponto := pe + frente * (1.4 + i * (alcance - 1.4) / 4.0)
				Efeitos.raio(jogo, ponto + Vector3.UP * 4.5, ponto, LUZ, 0.06, 0.05)
				Efeitos.onda_no_chao(jogo, ponto, 1.1, LUZ)
			jogo.tremer_perto(pe, 9.0)
		"juramento":
			var quem := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
			var onde := quem.global_position if quem else pe
			if quem:
				Efeitos.raio(jogo, pe + Vector3.UP * 1.1, onde + Vector3.UP, LUZ, 0.05, 0.1)
			Efeitos.onda_no_chao(jogo, onde, 1.6, LUZ)
			Efeitos.clarao(jogo, onde + Vector3.UP, 1.3, LUZ)
		"investida":
			Efeitos.onda_no_chao(jogo, pe + frente, 1.8, LUZ)
		"sagrado":
			Efeitos.clarao(jogo, pe + Vector3.UP * 0.4, alcance * 0.6, LUZ)
			Efeitos.onda_no_chao(jogo, pe, alcance, LUZ)
			for i in 6:
				var ponto := pe + Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * alcance * 0.8
				Efeitos.raio(jogo, ponto + Vector3.UP * 7.0, ponto, LUZ, 0.07, 0.05)
			jogo.tremer_perto(pe, 16.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			var corte := smoothstep(0.12, 0.45, t)
			p[2] = Vector3(lerpf(0.12, -0.5, corte) if lado > 0.0 else lerpf(-0.5, 0.12, corte), 0.12, -0.18) * ativo
			p[3] = Vector3(-0.5, lerpf(-0.7, 1.1, corte) if lado > 0.0 else lerpf(1.1, -0.7, corte), 0.5 * lado) * ativo
		"julgamento", "sagrado":
			# Ergue o martelo e bate no chão.
			var desce := smoothstep(0.25, 0.42, t)
			p[2] = Vector3(-0.18, lerpf(0.2, -0.16, desce), -0.15) * ativo
			p[3] = Vector3(lerpf(0.5, -0.4, desce), 0, 0) * ativo
			p[0] = Vector3(0.14, lerpf(0.25, -0.1, desce), -0.1) * ativo
		"juramento":
			p[0] = Vector3(0.14, 0.22, -0.2) * ativo
			p[1] = Vector3(0.5, 0, 0) * ativo
		"investida":
			p[0] = Vector3(0.2, 0.12, -0.2) * ativo
			p[2] = Vector3(-0.1, -0.05, 0.12) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


func aliado_do_bot() -> Jogador:
	return jogador.aliado_em_perigo(juramento_alcance - 1.0) if espera_1 <= 0.0 else null


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance_aliado)
	bot.cmd.habilidade_1 = aliado_mirado == aliado


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	bot.cmd.atirar = vendo and distancia < martelo_alcance - 0.3 and bot.mira_boa(35.0)
	bot.cmd.melee = vendo and distancia < melee_alcance - 0.5 and bot.mira_boa(6.0) and bot.chance_por_segundo(1.2)
	# Sem aliado em perigo, o escudo fica para ele mesmo.
	if vendo and jogador.escudo == 0 and jogador.vida < vida_maxima * 0.7 and jogador.tempo_sem_dano < 0.5 and bot.chance_por_segundo(1.0):
		bot.cmd.habilidade_1 = true
	if vendo and distancia > 3.5 and distancia < 8.0 and bot.mira_boa(8.0) and bot.chance_por_segundo(1.5):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	bot.cmd.ultimate = carga >= 100.0 and vendo and distancia < solo_raio - 2.0
