class_name Lazaro
extends Heroi
## Lázaro: batuca, some e chama os mini-Lázaros.
## Clique: baquetadas | E: Sumiço (invisível) | Botão direito: Tambor | F: Mini-Lázaros
## Ultimate automática: com 100% de carga, ao morrer ele volta na hora, explode e fica invisível.
## Passiva: Turma unida (cada golpe dos mini-Lázaros devolve um pouco de vida a ele).

@export_group("Baquetas (clique)")
@export var baqueta_dano := 22
@export var baqueta_alcance := 2.8
@export var baqueta_intervalo := 0.34
@export_group("Sumiço (E)")
@export var sumico_tempo := 4.0
@export var sumico_velocidade := 1.25
@export_group("Tambor (botão direito)")
@export var tambor_animo := 4.0           # segundos em que os mini-Lázaros batem mais rápido
@export_group("Mini-Lázaros (F)")
@export var minis_quantos := 3
@export var minis_vida := 35
@export var minis_tempo := 12.0
@export var minis_dano := 7
@export var minis_ritmo := 0.9            # segundos entre os golpes de cada um
@export var minis_cura := 2               # passiva: vida devolvida por golpe
@export_group("Levanta-te (ultimate)")
@export var volta_vida := 120
@export var volta_dano := 90
@export var volta_raio := 6.0
@export var volta_invisivel := 3.0

@export_group("Chefe (modo PVE)")
@export var chefe_vida := 10000
@export var chefe_tamanho := 1.55
@export var chefe_alcance := 3.6          # das baquetas
@export var chefe_recarga_minis := 2.5    # segundos entre as invocações
@export var chefe_minis := 4              # quantos vêm por vez
@export var chefe_dano := 32               # das baquetas
@export var chefe_minis_maximo := 16      # os mais antigos somem para os novos virem
@export var chefe_minis_tempo := 20.0
@export_range(0.0, 1.0) var chefe_volta := 0.35  # vida com que levanta, uma vez por luta

const LUZ := Color("8fd0ff")

var chefe := false                        # ver Jogador.virar_chefe()
var _espera := 0.0
var _voltou := -100000                    # só no host: quando reviveu pela última vez

@onready var _tambor: Node3D = jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/Tambor")


func _init() -> void:
	tecla_ultimate = "Auto"


## Troca os números pelos do chefe. Chamada antes de ele entrar na partida.
func virar_chefe() -> void:
	chefe = true
	vida_maxima = chefe_vida
	baqueta_alcance = chefe_alcance
	baqueta_dano = chefe_dano
	recarga_2 = chefe_recarga_minis
	minis_quantos = chefe_minis
	minis_tempo = chefe_minis_tempo
	firmeza = 0.85
	resistencia = 0.35
	espera_regenerar = INF
	altura_corpo *= chefe_tamanho


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	super(delta, livre, cmd)
	jogador.rede_carregada = _voltou < 0 if chefe else carga >= 100.0


## A ultimate funciona sozinha: o Q não gasta nada.
func pode_ultimate() -> bool:
	return false


func aviso() -> String:
	return "Levanta-te pronta: se morrer, você volta" if carga >= 100.0 else ""


func _usar_habilidade_1() -> void:
	jogador.golpear("sumir")


func _usar_melee() -> void:
	jogador.golpear("tambor")


func _usar_habilidade_2() -> void:
	jogador.golpear("bando")


func fator_velocidade(_em_ultimate: bool) -> float:
	return velocidade * (sumico_velocidade if jogador.oculto else 1.0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	_tambor.visible = jogador.fazendo("tambor")
	if atacando and _espera <= 0.0 and not jogador.golpeando():
		_espera = baqueta_intervalo
		jogador.golpear("basico")


## Só no host: com a ultimate carregada, a morte vira uma explosão.
func sobreviver() -> bool:
	var agora := jogador.relogio()
	# A espera cobre o tempo de a carga gasta chegar pela rede.
	if not jogador.rede_carregada or agora - _voltou < 3000 or chefe and _voltou >= 0:
		return false
	_voltou = agora
	jogador.vida = roundi(vida_maxima * chefe_volta) if chefe else volta_vida
	jogador.escudo = 0
	jogador.lentidao = 0.0
	jogador.limpar_estados()
	jogador.protecao = 1.0
	jogador.ressuscitar({
		"dano": volta_dano, "raio": volta_raio, "empurrao": 11.0, "subida": 5.0,
		"oculta": volta_invisivel, "cor": LUZ, "arma": "levanta-te"})
	return true


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo:
		"basico":
			return {
				"dano": baqueta_dano, "alcance": baqueta_alcance, "recarga": baqueta_intervalo,
				"duracao": baqueta_intervalo * 0.95, "arma": "baquetas"}
		"sumir":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.0, "recarga": recarga_1, "duracao": 0.3,
				"oculta": sumico_tempo, "arma": "sumiço"}
		"tambor":
			return {
				"forma": "area", "todos": true, "momento": 0.42, "dano": melee_dano, "alcance": melee_alcance,
				"recarga": melee_recarga, "duracao": 0.75, "empurrao": melee_empurrao, "subida": 2.5,
				"lentidao": 0.3, "tempo_lentidao": 1.5, "anima_bando": tambor_animo, "arma": "tambor"}
		"bando":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.4, "recarga": recarga_2, "duracao": 0.6, "arma": "mini-Lázaros",
				"bando": {"quantos": minis_quantos, "vida": minis_vida, "tempo": minis_tempo,
					"dano": minis_dano, "ritmo": minis_ritmo, "cura": minis_cura,
					"maximo": chefe_minis_maximo if chefe else minis_quantos}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, _fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	match tipo:
		"sumir":
			Efeitos.vapor(jogo, pe + Vector3.UP * 0.6, 1.4, 10)
		"tambor":
			Efeitos.onda_no_chao(jogo, pe, alcance, Color("ffb45e"))
			Efeitos.onda_no_chao(jogo, pe, alcance * 0.6, Color("ff7a4d"))
			Efeitos.notas(jogo, pe, alcance * 0.5, 6, Color("ffb45e"))
			jogo.tremer_perto(pe, alcance + 2.0)
		"bando":
			Efeitos.notas(jogo, pe, 1.5, 5, LUZ)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.65, 1.0, t))
	match tipo:
		"basico":
			var desce := smoothstep(0.12, 0.4, t)
			var i := 2 if lado > 0.0 else 0
			p[i] = Vector3(-0.14 * lado * desce, lerpf(0.22, -0.02, desce), lerpf(0.08, -0.26, desce)) * ativo
			p[i + 1] = Vector3(lerpf(0.6, -0.25, desce), 0, 0) * ativo
		"tambor":
			for i: int in [0, 2]:
				var alto := 0.5 + 0.5 * sin(t * 30.0 + (0.0 if i == 0 else PI)) if t < 0.3 else 1.0 - smoothstep(0.34, 0.42, t)
				p[i] = Vector3(0.1 if i == 0 else -0.1, lerpf(-0.06, 0.12, alto), -0.08) * ativo
				p[i + 1] = Vector3(lerpf(-0.22, 0.35, alto), 0, 0) * ativo
		"sumir":
			for i: int in [0, 2]:
				p[i] = Vector3(0.22 if i == 0 else -0.22, 0.2, 0.05) * ativo
				p[i + 1] = Vector3(0.3, 0, -0.5 if i == 0 else 0.5) * ativo
		"bando":
			var sobe := smoothstep(0.1, 0.4, t)
			for i: int in [0, 2]:
				p[i] = Vector3(0, lerpf(-0.1, 0.3, sobe), -0.1) * ativo
				p[i + 1] = Vector3(0.5 * sobe, 0, 0) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


## O chefe luta até o fim.
func recua_bot() -> bool:
	return not chefe


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < baqueta_alcance - 0.2 and bot.mira_boa(35.0)
	if espera_1 <= 0.0 and not jogador.oculto:
		var fugindo := not chefe and jogador.vida < vida_maxima * 0.4 and jogador.tempo_sem_dano < 0.5
		bot.cmd.habilidade_1 = fugindo or vendo and distancia > 6.0 and distancia < 15.0 and bot.chance_por_segundo(1.2)
	if chefe and espera_2 <= 0.0:  # invoca sem parar, mesmo sem ver ninguém
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	if jogador.oculto:
		return  # chega perto antes de se mostrar
	if vendo and distancia < 16.0 and bot.chance_por_segundo(2.0):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	bot.cmd.melee = vendo and distancia < melee_alcance - 1.5 and bot.chance_por_segundo(2.5)
