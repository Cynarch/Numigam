class_name Taehl
extends Heroi
## Taehl Indiganium, elfo curandeiro do elemento Oculto: o único herói que cura o time.
## Clique: Fio Oculto: cura o aliado mirado ou fere o inimigo (e parte vai para o aliado mais ferido)
## E: Maldição (quem fere o amaldiçoado recupera vida) | F: Purificação (cura e solta o time)
## Shift: Véu Oculto (esconde o aliado mirado ou a si) | Q: Ritual do Pryzma: ninguém do time morre dentro do círculo
## Passiva: Dádiva do Pryzma (curar os outros devolve um pouco de vida).

@export_group("Fio Oculto (clique)")
@export var fio_cura := 14
@export var fio_dano := 17
@export var fio_cura_do_dano := 9          # vai para o aliado mais ferido por perto
@export var fio_alcance := 20.0
@export var fio_intervalo := 0.42
@export_group("Maldição (E)")
@export var maldicao_tempo := 5.0
@export var maldicao_dano := 25
@export_group("Purificação (F)")
@export var purificacao_cura := 50
@export_group("Véu Oculto (Shift)")
@export var veu_tempo := 2.5               # segundos invisível
@export var veu_escudo := 40
@export_group("Passiva: Dádiva do Pryzma")
@export var dadiva := 0.12                 # parte da cura que volta para Taehl
@export_group("Ritual do Pryzma (Q)")
@export var ritual_raio := 6.5
@export var ritual_cura := 5               # a cada 0,25 s

const OCULTO := Color("7a5cff")
const CURA := Color("7dffb8")
const MALDICAO_CURA := 0.35                # parte do dano no amaldiçoado que vira vida

var _espera := 0.0


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	super(delta, livre, cmd)
	if jogador.bot:
		aliado_mirado = jogador.aliado_na_mira(alcance_aliado) if livre else null


func _init() -> void:
	alcance_aliado = 20.0


func _usar_habilidade_1() -> void:
	jogador.golpear("maldicao")


func _usar_habilidade_2() -> void:
	jogador.golpear("veu:%d" % (aliado_mirado.id() if aliado_mirado else 0))


func ao_curar_aliado(quanto: int) -> void:
	jogador.curar(maxi(roundi(quanto * dadiva), 1))


func _usar_ultimate() -> void:
	super()
	jogador.golpear("ritual")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if not atacando or _espera > 0.0 or jogador.golpeando():
		return
	_espera = fio_intervalo
	if aliado_mirado and aliado_mirado.vida < aliado_mirado.heroi.vida_maxima:
		jogador.golpear("cura:%d" % aliado_mirado.id())
	else:
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"forma": "linha", "largura": 0.5, "momento": 0.15, "cura_time": fio_cura_do_dano,
				"dano": fio_dano, "alcance": fio_alcance, "recarga": fio_intervalo, "duracao": fio_intervalo * 0.9, "arma": "fio oculto"}
		"cura":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "cura_aliado": fio_cura, "momento": 0.15,
				"dano": 0, "alcance": fio_alcance, "recarga": fio_intervalo, "duracao": fio_intervalo * 0.9, "arma": "cura"}
		"maldicao":
			return {
				"forma": "linha", "largura": 1.0, "momento": 0.3, "amaldicoa": maldicao_tempo,
				"dano": maldicao_dano, "alcance": fio_alcance, "recarga": recarga_1, "duracao": 0.45, "arma": "maldição"}
		"f":
			return {
				"cura_area": purificacao_cura, "limpa": true, "momento": 0.25,
				"dano": 0, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.5, "arma": "purificação"}
		"veu":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "veu": {"oculta": veu_tempo, "escudo": veu_escudo}, "momento": 0.15,
				"dano": 0, "alcance": fio_alcance, "recarga": recarga_2, "duracao": 0.35, "arma": "véu oculto"}
		"ritual":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.35, "recarga": 10.0, "duracao": 0.8, "arma": "ritual do pryzma",
				"zona": {"tipo": "ritual", "nos_pes": true, "raio": ritual_raio, "tempo": duracao_ultimate, "cura": ritual_cura, "cor": OCULTO}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	var mao := pe + Vector3.UP * 1.35 - jogador.global_basis.z * 0.6 + jogador.global_basis.x * 0.28
	match tipo.get_slice(":", 0):
		"basico", "maldicao":
			var parede := jogo.primeiro_bloco(mao, fim)
			var ate: Vector3 = parede.position if not parede.is_empty() else fim
			Efeitos.raio(jogo, mao, ate, OCULTO, 0.03 if tipo == "basico" else 0.07, 0.07)
			Efeitos.clarao(jogo, ate, 0.35 if tipo == "basico" else 1.0, OCULTO)
		"cura":
			var quem := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
			if quem:
				Efeitos.raio(jogo, mao, quem.global_position + Vector3.UP * 1.1, CURA, 0.045, 0.05)
				Efeitos.clarao(jogo, quem.global_position + Vector3.UP * 1.0, 0.7, CURA)
		"f":
			Efeitos.onda_no_chao(jogo, pe, alcance, CURA)
			Efeitos.clarao(jogo, pe + Vector3.UP, 2.0, CURA)
		"veu":
			var coberto := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
			if coberto:
				Efeitos.raio(jogo, mao, coberto.global_position + Vector3.UP * 1.1, OCULTO, 0.05, 0.1)
		"ritual":
			Efeitos.clarao(jogo, pe + Vector3.UP, ritual_raio, OCULTO)
			jogo.tremer_perto(pe, 14.0)


func pose_das_maos(tipo: String, t: float, _lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.55, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			p[2] = Vector3(-0.06, 0.06, -0.18) * ativo
			p[3] = Vector3(0.35, 0, 0.1) * ativo
		"cura", "veu":
			p[0] = Vector3(0.1, 0.12, -0.2) * ativo
			p[1] = Vector3(0.4, 0, 0) * ativo
		"maldicao":
			p[2] = Vector3(-0.15, 0.15, -0.25) * ativo
			p[3] = Vector3(0.5, 0, 0.3) * ativo
		"f", "ritual":
			for i in [0, 2]:
				p[i] = Vector3(0.06 if i == 0 else -0.06, 0.12, -0.12) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(8.0, 15.0)


func segue_aliados() -> bool:
	return true


func aliado_do_bot() -> Jogador:
	return jogador.aliado_ferido(fio_alcance - 1.0, 0.85)


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	bot.cmd.atirar = aliado_mirado == aliado
	if aliado_mirado == aliado and aliado.vida < aliado.heroi.vida_maxima * 0.4 and aliado.tempo_sem_dano < 0.8 and bot.chance_por_segundo(2.0):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	_pedir_socorro(bot)


func _pedir_socorro(bot: Bot) -> void:
	var feridos := jogador.aliados_feridos(melee_alcance - 0.5)
	bot.cmd.melee = feridos >= 2 or feridos >= 1 and bot.chance_por_segundo(1.0) or jogador.vida < vida_maxima * 0.6
	if aliado_mirado == null and jogador.vida < vida_maxima * 0.6 and jogador.tempo_sem_dano < 0.5 and bot.chance_por_segundo(2.5):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	var perigo := jogador.aliado_em_perigo(ritual_raio - 1.0)
	bot.cmd.ultimate = perigo != null and (perigo.vida < perigo.heroi.vida_maxima * 0.45 or feridos >= 2) \
		or jogador.vida < vida_maxima * 0.4 and jogador.tempo_sem_dano < 1.0


func pensar_bot(bot: Bot, alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < fio_alcance - 1.0 and bot.mira_boa(3.0)
	bot.cmd.habilidade_1 = vendo and not alvo.amaldicoado and distancia < fio_alcance - 1.0 and bot.mira_boa(4.0) and bot.chance_por_segundo(2.0)
	_pedir_socorro(bot)
