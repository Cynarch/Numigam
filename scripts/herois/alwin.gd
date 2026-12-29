class_name Alwin
extends Heroi
## Alwin, mago de sangue: doa a própria vida para fortalecer o time e a recupera roubando a dos inimigos.
## Não cura aliados. Clique: Dardo de sangue | Botão direito: Lança rubra | E: Pacto (gasta vida, fortalece o aliado mirado)
## Shift: Algemas de sangue | Q: Ritual Escarlate (gasta vida, fortalece o time em volta)
## Passiva: Sangue Fervente (com menos da metade da vida, causa um pouco mais de dano).

@export_group("Dardo de sangue (clique)")
@export var dardo_dano := 20
@export var dardo_alcance := 15.0
@export var dardo_intervalo := 0.5
@export var dardo_roubo := 6               # vida que volta a cada acerto
@export var dardo_roubo_ritual := 14       # durante a ultimate
@export_group("Lança rubra (botão direito)")
@export var lanca_roubo := 18
@export_group("Pacto de sangue (E)")
@export var pacto_custo := 30              # vida que Alwin doa
@export var pacto_custo_proprio := 15      # sem aliado na mira
@export var pacto_alcance := 20.0
@export var pacto_dano := 1.25             # multiplica o dano do aliado
@export var pacto_dano_proprio := 1.15
@export var pacto_velocidade := 1.15
@export var pacto_escudo := 40
@export var pacto_tempo := 5.0
@export_group("Algemas de sangue (Shift)")
@export var algemas_dano := 15
@export var algemas_tempo := 1.1           # segundos preso no chão
@export var algemas_alcance := 13.0
@export var algemas_roubo := 10
@export_group("Ritual Escarlate (Q)")
@export var ritual_custo := 40
@export var ritual_raio := 12.0
@export var ritual_dano := 1.3
@export var ritual_velocidade := 1.2
@export var ritual_escudo := 50
@export_group("Passiva: Sangue Fervente")
@export var fervente_dano := 1.08

const SANGUE := Color("ff2f45")

var _espera := 0.0


func _ready() -> void:
	alcance_aliado = pacto_alcance


## O Pacto precisa de vida sobrando: ele nunca derrota o próprio Alwin.
func tem_recurso(habilidade: int) -> bool:
	return habilidade != 0 or jogador.vida > pacto_custo


func pode_ultimate() -> bool:
	return jogador.vida > ritual_custo


func _usar_melee() -> void:
	jogador.golpear("lanca")


func _usar_habilidade_1() -> void:
	jogador.golpear("pacto:%d" % (aliado_mirado.id() if aliado_mirado else 0))


func _usar_habilidade_2() -> void:
	jogador.golpear("algemas")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("escarlate")


func ajustar_dano_causado(dano: int, _alvo: Node3D) -> int:
	return roundi(dano * fervente_dano) if jogador.vida < vida_maxima * 0.5 else dano


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if atacando and _espera <= 0.0 and not jogador.golpeando():
		_espera = dardo_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"forma": "linha", "largura": 0.55, "momento": 0.25, "cura": dardo_roubo_ritual if em_ultimate else dardo_roubo,
				"dano": dardo_dano, "alcance": dardo_alcance, "recarga": dardo_intervalo,
				"duracao": dardo_intervalo * 0.9, "arma": "dardo de sangue"}
		"lanca":
			return {
				"forma": "linha", "largura": 0.7, "todos": true, "momento": 0.35, "cura": lanca_roubo,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.5, "arma": "lança rubra"}
		"pacto":
			return {
				"aliado": tipo.get_slice(":", 1).to_int(), "momento": 0.2,
				"fortalece": {
					"aliado": {"custo": pacto_custo, "escudo": pacto_escudo, "furia": pacto_dano, "embalo": pacto_velocidade, "tempo": pacto_tempo},
					"eu": {"custo": pacto_custo_proprio, "furia": pacto_dano_proprio, "tempo": pacto_tempo}},
				"dano": 0, "alcance": pacto_alcance, "recarga": recarga_1, "duracao": 0.5, "arma": "pacto"}
		"algemas":
			return {
				"forma": "linha", "largura": 0.8, "momento": 0.3, "lentidao": 1.0, "tempo_lentidao": algemas_tempo, "cura": algemas_roubo,
				"dano": algemas_dano, "alcance": algemas_alcance, "recarga": recarga_2, "duracao": 0.5, "arma": "algemas de sangue"}
		"escarlate":
			return {
				"momento": 0.35, "escudo": ritual_escudo, "tempo_escudo": duracao_ultimate,
				"apoio": {"raio": ritual_raio, "tempo": duracao_ultimate, "furia": ritual_dano, "embalo": ritual_velocidade},
				"fortalece": {"aliado": {}, "eu": {"custo": ritual_custo, "tempo": 0.0}},
				"dano": 0, "alcance": ritual_raio, "recarga": 10.0, "duracao": 0.9, "arma": "ritual escarlate"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	var mao := pe + Vector3.UP * 1.25 - jogador.global_basis.z * 0.5 + jogador.global_basis.x * 0.25
	match tipo.get_slice(":", 0):
		"basico", "lanca":
			var parede := jogo.primeiro_bloco(mao, fim)
			var ate: Vector3 = parede.position if not parede.is_empty() else fim
			var forte := tipo == "lanca"
			Efeitos.raio(jogo, mao, ate, SANGUE, 0.09 if forte else 0.035, 0.05 if forte else 0.15)
			Efeitos.clarao(jogo, ate, 0.7 if forte else 0.3, SANGUE)
		"pacto":
			var quem := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
			var onde := quem.global_position if quem else pe
			if quem:
				for i in 3:
					Efeitos.raio(jogo, mao, onde + Vector3.UP, SANGUE, 0.04, 0.35)
			Efeitos.onda_no_chao(jogo, onde, 1.6, SANGUE)
			Efeitos.clarao(jogo, onde + Vector3.UP, 1.1, SANGUE)
		"algemas":
			Efeitos.raio(jogo, mao, fim, SANGUE, 0.05, 0.4)
			Efeitos.onda_no_chao(jogo, fim - Vector3.UP, 1.2, SANGUE)
		"escarlate":
			Efeitos.onda_no_chao(jogo, pe, alcance, SANGUE)
			Efeitos.clarao(jogo, pe + Vector3.UP, 2.5, SANGUE)
			for j: Jogador in jogo.jogadores.get_children():
				if j != jogador and not j.morto and jogo.aliados(j, jogador) and j.global_position.distance_to(pe) <= alcance:
					Efeitos.raio(jogo, mao, j.global_position + Vector3.UP, SANGUE, 0.05, 0.35)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.55, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			p[2 if lado > 0.0 else 0] = Vector3(-0.08 * lado, 0.08, -0.22) * ativo
		"lanca":
			p[2] = Vector3(-0.12, 0.14, lerpf(0.18, -0.32, smoothstep(0.2, 0.4, t))) * ativo
		"pacto":
			p[0] = Vector3(0.12, 0.2, -0.12) * ativo
			p[1] = Vector3(0.7, 0, 0.4) * ativo
			p[2] = Vector3(-0.14, 0.06, 0.05) * ativo
		"algemas", "escarlate":
			for i in [0, 2]:
				p[i] = Vector3(0.08 if i == 0 else -0.08, lerpf(-0.05, 0.3, smoothstep(0.15, 0.45, t)), -0.12) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(7.0, 13.0)


func segue_aliados() -> bool:
	return true


## Aliado mais próximo que está lutando e ainda não foi fortalecido.
func aliado_do_bot() -> Jogador:
	if espera_1 > 0.0 or jogador.vida < vida_maxima * 0.55:
		return null
	var melhor: Jogador = null
	var menor := pacto_alcance - 1.0
	for j: Jogador in jogador.get_parent().get_children():
		if j == jogador or j.morto or j.time == 0 or j.time != jogador.time or j.furia > 1.0 or j.tempo_sem_dano > 1.5:
			continue
		var d := j.global_position.distance_to(jogador.global_position)
		if d < menor:
			menor = d
			melhor = j
	return melhor


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance_aliado)
	bot.cmd.habilidade_1 = aliado_mirado == aliado


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	bot.cmd.atirar = vendo and distancia < dardo_alcance - 1.0 and bot.mira_boa(3.0)
	bot.cmd.melee = vendo and distancia < melee_alcance - 1.0 and bot.mira_boa(3.0) and bot.chance_por_segundo(1.0)
	if vendo and distancia < algemas_alcance - 2.0 and bot.mira_boa(4.0) and bot.chance_por_segundo(0.8 if distancia > 6.0 else 2.0):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	# Sozinho, só gasta vida quando está inteiro.
	if vendo and jogador.time == 0 and jogador.vida > vida_maxima * 0.8 and bot.chance_por_segundo(0.8):
		bot.cmd.habilidade_1 = true
	bot.cmd.ultimate = carga >= 100.0 and vendo and jogador.vida > vida_maxima * 0.4
