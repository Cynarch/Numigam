class_name Mergold
extends Heroi
## Mergold Trava-Nós, Lenqno pirata e espadachim de som: entra, corta e sai.
## Clique: sabre (o terceiro golpe empurra) | Shift: Corte Sônico | F: Rugido
## Botão direito: Contra-golpe | Q: Circuito: corta todos em volta, um por um, e volta ao ponto de partida.
## Passiva: Embalo do Mar (acertar alguém acelera um pouco os passos).

@export_group("Sabre (clique)")
@export var sabre_dano := 26
@export var sabre_alcance := 3.0
@export var sabre_intervalo := 0.4
@export var terceiro_dano := 40
@export_group("Corte Sônico (Shift)")
@export var corte_dano := 38
@export var corte_velocidade := 42.0
@export var corte_duracao := 0.2
@export var corte_devolve := 0.55        # parte da recarga devolvida quando acerta
@export_group("Rugido (F)")
@export var rugido_empurrao := 10.0
@export var rugido_lentidao := 0.4
@export_group("Contra-golpe (botão direito)")
@export var contra_tempo := 0.9
@export var contra_dano := 45
@export var contra_tontura := 0.8        # segundos sem poder andar
@export_group("Passiva: Embalo do Mar")
@export var embalo_velocidade := 1.06
@export var embalo_tempo := 1.5
@export_group("Circuito (Q)")
@export var circuito_golpes := 7
@export var circuito_dano := 48
@export var circuito_repetido := 26      # quando corta o mesmo alvo de novo
@export var circuito_alcance := 13.0

const SOM := Color("6cf0ff")

var _espera := 0.0
var _combo := 0
var _tempo_combo := 0.0
var _cortando := 0.0
var _embalado := 0.0


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_cortando -= delta
	_embalado -= delta
	_tempo_combo -= delta
	if _tempo_combo <= 0.0:
		_combo = 0
	super(delta, livre, cmd)


func ao_causar_dano(dano: int) -> void:
	super(dano)
	_embalado = embalo_tempo
	if _cortando > 0.0:
		_cortando = 0.0
		espera_1 *= 1.0 - corte_devolve


func pode_ultimate() -> bool:
	return jogador.inimigo_em_volta(circuito_alcance)


func aviso() -> String:
	return "Circuito: nenhum inimigo por perto" if carga >= 100.0 and jogador.cmd.ultimate_segura and not pode_ultimate() else ""


func _usar_habilidade_1() -> void:
	var m := jogador.cmd.mover if jogador.cmd.mover != Vector2.ZERO else Vector2(0, -1)
	var direcao := (jogador.global_basis * Vector3(m.x, 0, m.y)).normalized()
	_cortando = 0.45
	jogador.golpear("corte", direcao)
	jogador.arrancar(direcao * corte_velocidade, corte_duracao, true)


func _usar_habilidade_2() -> void:
	jogador.golpear("contra")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("circuito")


func intangivel_na_ultimate() -> bool:
	return true


func fator_velocidade(em_ultimate: bool) -> float:
	return 0.0 if em_ultimate else velocidade * (embalo_velocidade if _embalado > 0.0 else 1.0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if atacando and _espera <= 0.0 and not jogador.golpeando() and not jogador.rede_ultimate:
		_combo += 1
		_tempo_combo = 1.5
		_espera = sabre_intervalo
		if _combo >= 3:
			_combo = 0
			_espera = sabre_intervalo * 1.3
			jogador.golpear("terceiro")
		else:
			jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo:
		"basico":
			return {
				"todos": true, "dano": sabre_dano, "alcance": sabre_alcance, "recarga": sabre_intervalo,
				"duracao": sabre_intervalo * 0.92, "arma": "sabre"}
		"terceiro":
			return {
				"todos": true, "dano": terceiro_dano, "alcance": sabre_alcance + 0.6, "recarga": sabre_intervalo * 2.5,
				"duracao": sabre_intervalo * 1.2, "empurrao": 4.0, "subida": 2.0, "arma": "sabre"}
		"corte":
			return {
				"forma": "linha", "largura": 1.4, "todos": true, "momento": 0.0,
				"dano": corte_dano, "alcance": corte_velocidade * corte_duracao + 1.0, "recarga": recarga_1 * (1.0 - corte_devolve),
				"duracao": 0.3, "arma": "corte sônico"}
		"f":
			return {
				"todos": true, "momento": 0.3, "empurrao": rugido_empurrao, "subida": 3.0, "lentidao": rugido_lentidao, "tempo_lentidao": 1.8,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.6, "arma": "rugido"}
		"contra":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.0, "recarga": recarga_2, "duracao": contra_tempo, "arma": "contra-golpe",
				"apara": {"tempo": contra_tempo, "dano": contra_dano, "tontura": contra_tontura}}
		"circuito":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.0, "recarga": 10.0, "duracao": duracao_ultimate, "arma": "circuito",
				"circuito": {"golpes": circuito_golpes, "dano": circuito_dano, "repetido": circuito_repetido,
					"alcance": circuito_alcance, "ritmo": 0.26, "arma": "circuito"}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	match tipo:
		"basico", "terceiro":
			Efeitos.corte(jogo, pe + Vector3.UP * 1.1, jogador.rotation.y, alcance, SOM, tipo == "basico")
		"corte":
			for alto: float in [0.7, 1.2]:
				Efeitos.raio(jogo, pe + Vector3.UP * alto, Vector3(fim.x, pe.y + alto, fim.z), SOM, 0.04)
		"f":
			for i in 3:
				Efeitos.onda_cortante(jogo, pe + Vector3.UP * (0.8 + i * 0.35), jogador.rotation.y, alcance + 1.0, Color("ffc46b"), 0.12 * i)
			jogo.tremer_perto(pe, 10.0)
		"contra":
			Efeitos.clarao(jogo, pe + Vector3.UP * 1.1 - jogador.global_basis.z * 0.6, 1.1, SOM)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.65, 1.0, t))
	var corte := smoothstep(0.1, 0.45, t)
	match tipo:
		"basico", "circuito":
			var k := corte if lado > 0.0 or tipo == "circuito" else 1.0 - corte
			p[2] = Vector3(lerpf(0.1, -0.5, k), 0.1, -0.2 * sin(corte * PI)) * ativo
			p[3] = Vector3(-0.3, 0, lerpf(-1.0, 1.5, k)) * ativo
		"terceiro":
			p[2] = Vector3(-0.15, lerpf(0.35, -0.1, corte), -0.3 * corte) * ativo
			p[3] = Vector3(lerpf(0.6, -0.45, corte), 0, 0.3) * ativo
		"corte":
			p[2] = Vector3(-0.2, 0.05, -0.35) * ativo
			p[3] = Vector3(-0.35, 0, 1.2) * ativo
		"f":
			p[0] = Vector3(-0.2, 0.05, 0.1) * ativo
			p[2] = Vector3(0.2, 0.0, 0.1) * ativo
		"contra":
			p[2] = Vector3(-0.32, 0.12, -0.05) * ativo
			p[3] = Vector3(0.1, 0.2, 1.35) * ativo
			p[0] = Vector3(0.1, 0.15, -0.1) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.2)


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < sabre_alcance - 0.2 and bot.mira_boa(35.0)
	if vendo and distancia > 3.5 and distancia < 9.0 and bot.mira_boa(8.0) and bot.chance_por_segundo(2.0):
		bot.cmd.mover = Vector2(0, -1)
		bot.cmd.habilidade_1 = true
	elif jogador.vida < vida_maxima * 0.25 and jogador.tempo_sem_dano < 0.5 and bot.chance_por_segundo(1.5):
		bot.cmd.habilidade_1 = true
	bot.cmd.melee = vendo and distancia < melee_alcance - 0.8 and bot.mira_boa(35.0) and bot.chance_por_segundo(0.8)
	if vendo and distancia < 5.0 and jogador.tempo_sem_dano < 0.4 and bot.chance_por_segundo(1.0):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	bot.cmd.ultimate = carga >= 100.0 and vendo and distancia < circuito_alcance - 2.0
