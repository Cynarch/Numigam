class_name Ork
extends Heroi
## Sebastião, o ogro de pijama: tank da linha de frente. (Antes era o Colosso; por dentro a chave continua "ork".)
## Acertar golpes, apanhar e esperar enche a PRESSÃO, que paga as habilidades.
## Clique: punho a vapor | Botão direito: Soco-Foguete (segure para carregar) | F: Pisão | Shift: Jato de Vapor | Q: Caldeira
## Passiva: Blindagem (abaixo de metade da vida, sofre um pouco menos de dano).

@export_group("Pressão")
@export var pressao_por_segundo := 5.0
@export var pressao_por_acerto := 9.0       # a cada 35 de dano causado
@export var pressao_por_dano := 0.16        # por ponto de dano sofrido
@export var custo_soco := 25.0
@export var custo_pisao := 30.0
@export var custo_vapor := 35.0
@export_group("Passiva: Blindagem")
@export var blindagem := 0.06               # 0.06 = 6% menos dano
@export_group("Punho (clique)")
@export var punho_dano := 35
@export var punho_alcance := 3.1
@export var punho_intervalo := 0.66
@export_group("Soco-Foguete (botão direito)")
@export var soco_dano := Vector2(30, 80)        # sem carga, carga máxima
@export var soco_distancia := Vector2(5, 14)    # metros de avanço
@export var soco_velocidade := 27.0
@export var soco_empurrao := Vector2(12, 26)
@export var soco_batida := 40                   # dano extra se o alvo bater na parede
@export_group("Pisão (F)")
@export var pisao_subida := 8.0
@export_group("Jato de Vapor (Shift)")
@export var vapor_escudo := 90
@export var vapor_duracao := 5.0
@export var vapor_raio := 8.0
@export_group("Caldeira (Q)")
@export var caldeira_dano := 110
@export var caldeira_raio := 8.0

const BRONZE := Color("ffb04a")

var _espera_punho := 0.0
var _voando := 0.0   # tempo restante do avanço do soco


func _ready() -> void:
	recurso = 50.0
	nome_recurso = "PRESSÃO"


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	if ultimate_restante > 0.0:
		recurso = 100.0  # caldeira aberta: pressão sem fim
	elif livre:
		recurso = minf(recurso + pressao_por_segundo * delta, 100.0)
	super(delta, livre, cmd)
	if _voando > 0.0:
		_voando -= delta
		if not livre:
			_voando = 0.0
		elif jogador.inimigo_a_frente(2.4):
			_voando = 0.0
			jogador.parar_arrancada()
			jogador.golpear("soco:%d" % roundi(forca * 10.0), -jogador.global_basis.z)


func reiniciar() -> void:
	super()
	recurso = 50.0
	_voando = 0.0


func custo(habilidade: int) -> float:
	return [custo_soco, custo_pisao, custo_vapor][habilidade]


func ao_causar_dano(dano: int) -> void:
	super(dano)
	recurso = minf(recurso + dano * pressao_por_acerto / 35.0, 100.0)


func ajustar_dano_sofrido(dano: int) -> int:
	return ceili(dano * (1.0 - blindagem)) if jogador.vida < vida_maxima / 2.0 else dano


func ao_sofrer_dano(dano: int) -> void:
	recurso = minf(recurso + dano * pressao_por_dano, 100.0)


func _usar_habilidade_1() -> void:
	# Voa reto para onde está virado e para no primeiro inimigo.
	var frente := -jogador.global_basis.z
	_voando = lerpf(soco_distancia.x, soco_distancia.y, forca) / soco_velocidade
	jogador.arrancar(frente * soco_velocidade, _voando)
	jogador.golpear("disparo", frente)


func fator_velocidade(_em_ultimate: bool) -> float:
	return velocidade * (0.55 if carregando else 1.0)


func _usar_habilidade_2() -> void:
	jogador.golpear("vapor")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("caldeira")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera_punho = maxf(_espera_punho - delta, 0.0)
	if atacando and _espera_punho <= 0.0 and not jogador.golpeando() and not carregando:
		_espera_punho = punho_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	if tipo.begins_with("soco:"):
		var f := clampf(tipo.get_slice(":", 1).to_int() / 10.0, 0.0, 1.0)
		return {
			"todos": true, "momento": 0.0, "empurrao": lerpf(soco_empurrao.x, soco_empurrao.y, f), "subida": 3.5,
			"batida": soco_batida, "dano": roundi(lerpf(soco_dano.x, soco_dano.y, f)),
			"alcance": 3.6, "recarga": recarga_1, "duracao": 0.45, "arma": "soco-foguete"}
	match tipo:
		"basico":
			return {
				"dano": punho_dano, "alcance": punho_alcance, "recarga": punho_intervalo,
				"duracao": punho_intervalo * 0.92, "todos": true, "arma": "punho a vapor"}
		"disparo":
			return {"dano": 0, "alcance": 1.0, "recarga": recarga_1, "duracao": 0.6, "momento": 0.0, "arma": "soco-foguete"}
		"f":
			return {
				"forma": "area", "todos": true, "momento": 0.45, "subida": pisao_subida, "empurrao": 2.0,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.6, "arma": "pisão"}
		"vapor":
			return {
				"escudo": vapor_escudo, "tempo_escudo": vapor_duracao,
				"dano": 0, "alcance": vapor_raio, "recarga": recarga_2, "duracao": 0.5, "arma": "vapor"}
		"caldeira":
			return {
				"forma": "area", "todos": true, "momento": 0.75, "subida": 9.0, "empurrao": 9.0,
				"dano": caldeira_dano, "alcance": caldeira_raio, "recarga": 15.0, "duracao": 1.0, "arma": "caldeira"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	if tipo.begins_with("soco:"):
		Efeitos.clarao(jogo, fim, 1.6, BRONZE)
		Efeitos.vapor(jogo, fim, 2.2, 12)
		jogo.tremer_perto(pe, 12.0)
		return
	match tipo:
		"disparo":
			Efeitos.vapor(jogo, pe + Vector3.UP + jogador.global_basis.z * 0.6, 1.6, 12)
		"f":
			Efeitos.onda_no_chao(jogo, pe, alcance, BRONZE)
			Efeitos.vapor(jogo, pe, alcance * 0.6, 10)
			jogo.tremer_perto(pe, 14.0)
		"vapor":
			Efeitos.vapor(jogo, pe + Vector3.UP, 3.0, 26)
			Efeitos.onda_no_chao(jogo, pe, alcance, Color("ffd76a"))
		"caldeira":
			Efeitos.onda_no_chao(jogo, pe, alcance, Color("ff7a2e"))
			Efeitos.clarao(jogo, pe + Vector3.UP, alcance * 0.7, Color("ff8a3a"))
			Efeitos.vapor(jogo, pe + Vector3.UP * 0.6, alcance * 0.7, 34)
			jogo.tremer_perto(pe, 26.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var vai := smoothstep(0.12, 0.36, t) * (1.0 - smoothstep(0.55, 1.0, t))
	var recua := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.14, 0.34, t))
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	if tipo == "carregar":
		# Puxa o punho para trás; treme quando está no máximo.
		var treme := 0.012 * smoothstep(0.5, 1.0, t)
		p[2] = Vector3(0.06 + randf_range(-1, 1) * treme, 0.05 + randf_range(-1, 1) * treme, 0.24 * smoothstep(0.0, 0.5, t))
		p[0] = Vector3(0.1, 0.04, -0.12) * smoothstep(0.0, 0.4, t)
		return p
	if tipo == "disparo" or tipo.begins_with("soco:"):
		var estica := 1.0 - smoothstep(0.6, 1.0, t)
		p[2] = Vector3(-0.24, 0.16, -0.4) * estica
		p[3] = Vector3(0.1, 0.28, 0.0) * estica
		p[0] = Vector3(-0.05, -0.1, 0.12) * estica
		return p
	match tipo:
		"basico":
			# Soco reto com o braço mecânico; alternado, um gancho com a outra mão.
			var i := 2 if lado > 0.0 else 0
			p[i] = Vector3(-0.3 * lado * vai, 0.16 * vai, -0.42 * vai + 0.2 * recua)
			p[i + 1] = Vector3(0.1 * vai, 0.35 * lado * vai, 0.0)
		"f", "caldeira":
			var sobe := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.35, 0.45, t))
			if tipo == "caldeira":
				sobe = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.65, 0.75, t))
			var desce := smoothstep(0.35, 0.5, t) * (1.0 - smoothstep(0.75, 1.0, t))
			for i in [0, 2]:
				p[i] = Vector3(0.0, 0.3 * sobe - 0.2 * desce, -0.12 * sobe)
				p[i + 1] = Vector3(0.7 * sobe - 0.4 * desce, 0, 0)
		"vapor":
			p[0] = Vector3(-0.14, 0.05, -0.05) * vai
			p[2] = Vector3(0.1, 0.12, -0.12) * vai
			p[3] = Vector3(0.5, 0, -0.5) * vai
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < punho_alcance - 0.3 and bot.mira_boa(35.0)
	if vendo and distancia < melee_alcance - 0.8 and bot.chance_por_segundo(0.8):
		bot.cmd.melee = true
	# Soco: carrega de longe e solta com o alvo na mira.
	if carregando:
		bot.cmd.habilidade_1_segura = not (vendo and distancia < 4.0 + 9.0 * forca and bot.mira_boa(7.0))
	elif vendo and espera_1 <= 0.0 and distancia > 4.0 and distancia < 13.0 and bot.mira_boa(12.0) and bot.chance_por_segundo(1.5):
		bot.cmd.habilidade_1 = true
		bot.cmd.habilidade_1_segura = true
	if jogador.aliados_feridos(vapor_raio) > 0 and jogador.tempo_sem_dano < 3.0:
		bot.cmd.habilidade_2_agora = true
	if vendo and distancia < 8.0 and jogador.tempo_sem_dano < 1.0 and jogador.vida < vida_maxima * 0.8:
		bot.cmd.habilidade_2_agora = true
	if carga >= 100.0 and vendo and distancia < 5.0:
		bot.cmd.ultimate = true
