class_name Arc
extends Heroi
## Arc Predonius, Logidis senhor dos raios: luta de longe e é frágil.
## Clique: raio | E: Descarga (afasta quem chegou perto) | F: Queda de Raio | Botão direito: Esfera de Tempestade
## Q: Espada Roxa: arranca a espada do chão e vira espadachim enquanto ela durar.
## Passiva: Ar Carregado (um pouco mais de dano em quem está lento).

@export_group("Raio (clique)")
@export var raio_dano := 20
@export var raio_alcance := 24.0
@export var raio_intervalo := 0.55
@export var raio_corrente := 8           # dano que salta para outro inimigo
@export_group("Descarga (E)")
@export var descarga_dano := 20
@export var descarga_raio := 4.8
@export var descarga_empurrao := 11.0
@export var descarga_lentidao := 0.35
@export_group("Queda de Raio (F)")
@export var queda_raio := 2.6
@export var queda_espera := 0.6
@export_group("Esfera de Tempestade (botão direito)")
@export var esfera_dano := 9             # a cada choque
@export var esfera_raio := 4.2
@export var esfera_velocidade := 4.5
@export var esfera_tempo := 4.0
@export_group("Passiva: Ar Carregado")
@export var ar_carregado := 1.08         # 1.08 = 8% a mais em quem está lento
@export_group("Espada Roxa (Q)")
@export var espada_dano := 70
@export var espada_alcance := 3.7
@export var espada_intervalo := 0.45
@export var onda_dano := 45              # onda roxa do terceiro corte
@export var espada_velocidade := 1.3
@export var espada_escudo := 80

const RAIO := Color("d9a6ff")
const ROXO := Color("a03cff")

var _espera := 0.0
var _cortes := 0

@onready var _espada: Node3D = jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/MaoD/Espada")


func _process(_delta: float) -> void:
	_espada.visible = jogador.rede_ultimate


func _usar_habilidade_1() -> void:
	jogador.golpear("descarga")


func _usar_habilidade_2() -> void:
	jogador.golpear("esfera")


func _usar_ultimate() -> void:
	super()
	_cortes = 0
	jogador.golpear("espada")


func ajustar_dano_causado(dano: int, alvo: Node3D) -> int:
	return roundi(dano * ar_carregado) if alvo is Jogador and alvo.lentidao > 0.0 else dano


func fator_velocidade(em_ultimate: bool) -> float:
	return velocidade * (espada_velocidade if em_ultimate else 1.0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if not atacando or _espera > 0.0 or jogador.golpeando():
		return
	if jogador.rede_ultimate:
		_cortes += 1
		_espera = espada_intervalo
		jogador.golpear("onda" if _cortes % 3 == 0 else "corte")
	else:
		_espera = raio_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	match tipo:
		"basico":
			return {
				"forma": "linha", "largura": 0.45, "corrente": raio_corrente, "cor": RAIO, "momento": 0.15,
				"dano": raio_dano, "alcance": raio_alcance, "recarga": raio_intervalo, "duracao": 0.4, "arma": "raio"}
		"descarga":
			return {
				"forma": "area", "todos": true, "momento": 0.15, "empurrao": descarga_empurrao, "subida": 3.5,
				"lentidao": descarga_lentidao, "tempo_lentidao": 1.5,
				"dano": descarga_dano, "alcance": descarga_raio, "recarga": recarga_1, "duracao": 0.4, "arma": "descarga"}
		"f":
			return {
				"dano": 0, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.45, "momento": 0.3, "arma": "queda de raio",
				"queda": {"raio": queda_raio, "espera": queda_espera, "dano": melee_dano, "lentidao": 0.5, "tempo_lentidao": 1.0,
					"cor": RAIO, "arma": "queda de raio"}}
		"esfera":
			return {
				"dano": 0, "alcance": 1.0, "recarga": recarga_2, "duracao": 0.5, "momento": 0.35, "arma": "esfera",
				"esfera": {"raio": esfera_raio, "velocidade": esfera_velocidade, "tempo": esfera_tempo, "ritmo": 0.4,
					"dano": esfera_dano, "cor": RAIO, "arma": "esfera de tempestade"}}
		"espada":
			return {
				"forma": "area", "todos": true, "momento": 0.6, "empurrao": 6.0, "subida": 4.0,
				"escudo": espada_escudo, "tempo_escudo": duracao_ultimate, "so_eu": true,
				"dano": 40, "alcance": 4.5, "recarga": 15.0, "duracao": 0.8, "arma": "espada roxa"}
	if not em_ultimate:
		return {}
	match tipo:
		"corte":
			return {
				"todos": true, "momento": 0.3, "dano": espada_dano, "alcance": espada_alcance, "recarga": espada_intervalo,
				"duracao": espada_intervalo * 0.95, "arma": "espada roxa"}
		"onda":
			return {
				"forma": "linha", "largura": 1.4, "todos": true, "momento": 0.3, "empurrao": 4.0, "perto": espada_alcance,
				"dano_perto": espada_dano + 15, "dano": onda_dano, "alcance": 12.0, "recarga": espada_intervalo * 3.0,
				"duracao": espada_intervalo * 1.05, "arma": "onda roxa"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	var mao := pe + Vector3.UP * 1.35 - jogador.global_basis.z * 0.6 + jogador.global_basis.x * 0.28
	match tipo:
		"basico":
			var parede := jogo.primeiro_bloco(mao, fim)
			var ate: Vector3 = parede.position if not parede.is_empty() else fim
			Efeitos.raio(jogo, mao, ate, RAIO, 0.03)
			Efeitos.raio(jogo, mao, ate, Color.WHITE, 0.015)
			Efeitos.clarao(jogo, ate, 0.35, RAIO)
		"descarga":
			Efeitos.onda_no_chao(jogo, pe, alcance, RAIO)
			for i in 6:
				var ang := i * TAU / 6.0
				Efeitos.raio(jogo, pe + Vector3.UP * 0.9, pe + Vector3(cos(ang), 0.1, sin(ang)) * alcance, RAIO)
		"espada":
			Efeitos.onda_no_chao(jogo, pe, alcance, ROXO)
			Efeitos.pedras(jogo, pe - jogador.global_basis.z, 2.5, 12)
			Efeitos.clarao(jogo, pe + Vector3.UP, 2.4, ROXO)
			for i in 3:
				Efeitos.raio(jogo, pe + Vector3(randf_range(-2, 2), 15, randf_range(-2, 2)), pe + Vector3.UP * 2.0, ROXO, 0.08, 0.8)
			jogo.tremer_perto(pe, 16.0)
		"corte", "onda":
			Efeitos.corte(jogo, pe + Vector3.UP * 1.1, jogador.rotation.y, espada_alcance, ROXO, _cortes % 2 == 0)
			if tipo == "onda":
				Efeitos.onda_cortante(jogo, pe + Vector3.UP * 1.0, jogador.rotation.y, alcance, ROXO)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.6, 1.0, t))
	match tipo:
		"basico":
			p[2] = Vector3(-0.08, 0.1, -0.22) * ativo
			p[3] = Vector3(0.35, 0, 0) * ativo
		"descarga":
			p[0] = Vector3(-0.2, 0.12, -0.2) * ativo
			p[2] = Vector3(0.2, 0.12, -0.2) * ativo
		"f":
			p[0] = Vector3(0.12, lerpf(0.4, 0.0, smoothstep(0.25, 0.45, t)), -0.15) * ativo
		"esfera":
			for i in [0, 2]:
				p[i] = Vector3(0.14 if i == 0 else -0.14, 0.12, -0.25 * smoothstep(0.2, 0.45, t)) * ativo
		"espada":
			# As duas mãos descem até o chão e sobem com a espada.
			var sobe := smoothstep(0.45, 0.65, t)
			for i in [0, 2]:
				p[i] = Vector3(0.2 if i == 0 else -0.2, lerpf(-0.35, 0.3, sobe), -0.05) * ativo
			p[3] = Vector3(lerpf(-0.8, 0.5, sobe), 0, 0) * ativo
		"corte", "onda":
			var corte := smoothstep(0.1, 0.5, t)
			var k := corte if lado > 0.0 else 1.0 - corte
			p[2] = Vector3(lerpf(0.1, -0.5, k), 0.12, -0.2 * sin(corte * PI)) * ativo
			p[3] = Vector3(-0.3, 0, lerpf(-1.0, 1.5, k)) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.2) if jogador.rede_ultimate else Vector2(8.0, 15.0)


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	if jogador.rede_ultimate:
		bot.cmd.atirar = vendo and distancia < espada_alcance and bot.mira_boa(40.0)
		return
	bot.cmd.atirar = vendo and distancia < raio_alcance - 1.0 and bot.mira_boa(3.0)
	bot.cmd.melee = vendo and distancia < melee_alcance and bot.mira_boa(5.0) and bot.chance_por_segundo(1.0)
	if vendo and distancia < 13.0 and bot.mira_boa(8.0) and bot.chance_por_segundo(0.8):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	if vendo and distancia < descarga_raio - 0.5 and bot.chance_por_segundo(3.0):
		bot.cmd.habilidade_1 = true
	bot.cmd.ultimate = carga >= 100.0 and vendo and distancia < 9.0
