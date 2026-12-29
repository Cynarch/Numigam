class_name Jekel
extends Heroi
## Jekel Fusion, orc magilâmina que virou músico: luta com o Martelo D'Alma no ritmo da banda.
## O metrônomo em volta da mira marca o tempo. Clicar na batida bate mais forte e anima o time;
## quatro acertos seguidos no tempo soltam um solo. Segurar o clique também ataca, mas sem ritmo.
## E: troca a música (Marcha = velocidade, Peso = dano) | F: Riff | Shift: Refrão (escudo) | Q: Show dos Novos Fusion
## Passiva: Ouvido de Músico (acertar na batida dá um escudinho).

@export_group("Martelo (clique)")
@export var martelo_dano := 28
@export var compasso_dano := 42            # clicando na batida
@export var martelo_alcance := 3.3
@export_group("Ritmo")
@export var batida := 0.72                 # segundos entre as batidas
@export var folga := 0.15                  # quanto pode errar, em segundos
@export var solo_dano := 40
@export var solo_escudo := 40
@export_group("Passiva: Ouvido de Músico")
@export var ouvido_escudo := 10
@export_group("Músicas (E)")
@export var marcha_velocidade := 1.2
@export var peso_dano := 1.15
@export var virada_velocidade := 1.4       # logo depois de trocar
@export var virada_dano := 1.3
@export var alcance_do_som := 11.0
@export_group("Refrão (Shift)")
@export var refrao_escudo := 65
@export var refrao_tempo := 4.5
@export_group("Show dos Novos Fusion (Q)")
@export var show_raio := 9.0
@export var show_danca := 2.6              # segundos que os inimigos dançam

const CORES: Array[Color] = [Color("ffcf3f"), Color("ff5a4d")]
const NOMES: Array[String] = ["Marcha", "Peso"]

var musica := 0
var combo := 0
var acertou_batida := 0.0        # brilho do metrônomo depois de acertar
var _tempo := 0.0
var _espera := 0.0
var _segurando := false


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	var antes := fase()
	_tempo += delta
	if fase() < antes and jogador.local():
		Sons.na_tela(jogador, "batida", -14.0)  # o ritmo também dá para ouvir
	acertou_batida = maxf(acertou_batida - delta * 4.0, 0.0)
	super(delta, livre, cmd)


## 0 = na batida; perto de 1 = quase na próxima.
func fase() -> float:
	return fmod(_tempo, batida) / batida


func no_ritmo() -> bool:
	return minf(fase(), 1.0 - fase()) * batida <= folga


func aviso() -> String:
	return "Música: %s" % NOMES[musica]


func _usar_habilidade_1() -> void:
	musica = 1 - musica
	jogador.golpear("virada:%d" % musica)


func _usar_habilidade_2() -> void:
	jogador.golpear("refrao")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("show")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	var clicou := atacando and not _segurando
	_segurando = atacando
	if not atacando or _espera > 0.0 or jogador.golpeando():
		return
	if clicou and no_ritmo():
		combo += 1
		acertou_batida = 1.0
		_espera = batida - folga * 2.0
		if combo >= 4:
			combo = 0
			jogador.golpear("solo:%d" % musica)
		else:
			jogador.golpear("compasso:%d" % musica)
	else:
		combo = 0
		_espera = batida
		jogador.golpear("basico")


func _musica(qual: int, virada: bool) -> Dictionary:
	var d := {"raio": alcance_do_som, "tempo": 3.0 if virada else batida * 3.0}
	if qual == 0:
		d.embalo = virada_velocidade if virada else marcha_velocidade
	else:
		d.furia = virada_dano if virada else peso_dano
	return d


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	var qual := clampi(tipo.get_slice(":", 1).to_int(), 0, 1) if tipo.contains(":") else 0
	var curto := batida - folga * 2.0
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"todos": true, "momento": 0.35, "dano": martelo_dano, "alcance": martelo_alcance, "recarga": batida,
				"duracao": batida * 0.7, "arma": "martelo d'alma"}
		"compasso":
			return {
				"todos": true, "momento": 0.25, "dano": compasso_dano, "alcance": martelo_alcance + 0.2, "recarga": curto,
				"escudo": ouvido_escudo, "tempo_escudo": 2.0, "so_eu": true,
				"duracao": curto * 0.95, "apoio": _musica(qual, false), "arma": "martelo no ritmo"}
		"solo":
			return {
				"forma": "area", "todos": true, "momento": 0.25, "dano": solo_dano, "alcance": 5.0, "empurrao": 5.0, "subida": 3.5,
				"escudo": solo_escudo, "tempo_escudo": 3.0, "recarga": batida * 3.0, "duracao": curto * 0.95,
				"apoio": _musica(qual, false), "arma": "solo"}
		"virada":
			return {
				"dano": 0, "alcance": alcance_do_som, "momento": 0.1, "recarga": recarga_1, "duracao": 0.4,
				"apoio": _musica(qual, true), "arma": "virada"}
		"f":
			return {
				"forma": "linha", "largura": 1.6, "todos": true, "momento": 0.3, "empurrao": 9.0, "subida": 3.0,
				"lentidao": 0.35, "tempo_lentidao": 1.5,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.5, "arma": "riff"}
		"refrao":
			return {
				"dano": 0, "alcance": alcance_do_som, "momento": 0.3, "recarga": recarga_2, "duracao": 0.6,
				"escudo": refrao_escudo, "tempo_escudo": refrao_tempo, "arma": "refrão"}
		"show":
			return {
				"forma": "area", "todos": true, "momento": 0.4, "danca": show_danca, "dano": 30, "alcance": show_raio, "recarga": 10.0,
				"duracao": 0.9, "arma": "show dos novos fusion",
				"apoio": {"raio": show_raio + 3.0, "tempo": duracao_ultimate, "embalo": 1.35, "furia": 1.3}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	var qual := clampi(tipo.get_slice(":", 1).to_int(), 0, 1) if tipo.contains(":") else 0
	match tipo.get_slice(":", 0):
		"basico":
			Efeitos.corte(jogo, pe + Vector3.UP * 1.1, jogador.rotation.y, alcance * 0.9, Color("9aa7b4"), true)
		"compasso":
			Efeitos.corte(jogo, pe + Vector3.UP * 1.1, jogador.rotation.y, alcance, CORES[qual], true)
			Efeitos.notas(jogo, pe + Vector3.UP * 0.6, 2.2, 4, CORES[qual])
		"solo", "virada":
			Efeitos.notas(jogo, pe + Vector3.UP * 0.6, 4.5, 9, CORES[qual])
			Efeitos.onda_no_chao(jogo, pe, 5.0 if tipo.begins_with("solo") else alcance, CORES[qual])
			if tipo.begins_with("solo"):
				jogo.tremer_perto(pe, 10.0)
		"f":
			var giro := jogador.rotation.y
			for i in 3:
				Efeitos.onda_cortante(jogo, pe + Vector3.UP * 1.0, giro, alcance, Color("5edbff").lerp(Color("ff5ad0"), i / 2.0), i * 0.08)
			Efeitos.clarao(jogo, fim, 0.8, Color("ff5ad0"))
		"refrao":
			Efeitos.onda_no_chao(jogo, pe, alcance, Color("ffd98a"))
			Efeitos.notas(jogo, pe + Vector3.UP * 0.6, 5.0, 8, Color("ffd98a"))
		"show":
			for i in 3:
				Efeitos.notas(jogo, pe + Vector3.UP * (0.4 + i * 0.5), alcance * (0.5 + i * 0.25), 12, CORES[i % 2])
			Efeitos.onda_no_chao(jogo, pe, alcance, Color("ff5ad0"))
			Efeitos.clarao(jogo, pe + Vector3.UP, 4.0, Color("ffcf3f"))
			jogo.tremer_perto(pe, 18.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico", "compasso":
			var corte := smoothstep(0.12, 0.45, t)
			var k := corte if lado > 0.0 else 1.0 - corte
			p[2] = Vector3(lerpf(0.1, -0.5, k), 0.12, -0.2 * sin(corte * PI)) * ativo
			p[3] = Vector3(-0.4, 0, lerpf(-0.9, 1.4, k)) * ativo
		"solo":
			var desce := smoothstep(0.1, 0.3, t)
			p[2] = Vector3(-0.2, lerpf(0.35, -0.1, desce), -0.15) * ativo
			p[3] = Vector3(lerpf(0.5, -0.9, desce), 0, 0.2) * ativo
		"f", "virada", "refrao", "show":
			# Deita o martelo como uma guitarra e toca.
			p[2] = Vector3(-0.22, 0.05, 0.02) * ativo
			p[3] = Vector3(0, 0, 1.25) * ativo
			p[0] = Vector3(0.12, 0.1 + sin(t * 40.0) * 0.05, -0.05) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.2)


func segue_aliados() -> bool:
	return true


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	# O bot solta o clique entre os golpes e acerta quase todas as batidas.
	var perto := vendo and distancia < martelo_alcance - 0.2 and bot.mira_boa(35.0)
	bot.cmd.atirar = perto and _espera <= 0.0 and not _segurando and fase() < 0.12
	bot.cmd.melee = vendo and distancia < melee_alcance - 2.0 and bot.mira_boa(12.0) and bot.chance_por_segundo(0.8)
	if vendo and distancia < 12.0 and jogador.tempo_sem_dano < 1.5 and bot.chance_por_segundo(1.2):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	bot.cmd.habilidade_1 = vendo and bot.chance_por_segundo(0.5)
	bot.cmd.ultimate = carga >= 100.0 and vendo and distancia < 5.5
