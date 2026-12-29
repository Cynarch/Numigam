class_name Gel
extends Heroi
## Gel Azemn, a Sombra Ambulante: elfo assassino que dobra a luz para sumir.
## Clique: adagas de luz (dobram o dano pelas costas) | E: Refração (invisível)
## Botão direito: Adaga Lançada | Shift: Clarão (cega) | Q: Sombra Ambulante: surge atrás do inimigo mirado e o golpeia.
## Passiva: Passos de Sombra (os inimigos não ouvem seus passos nem seus pulos).

@export_group("Adagas (clique)")
@export var adaga_dano := 19
@export var adaga_alcance := 2.7
@export var adaga_intervalo := 0.3
@export var fator_costas := 1.8
@export_group("Refração (E)")
@export var refracao_tempo := 3.5
@export var refracao_velocidade := 1.3
@export var emboscada_dano := 40         # soma no primeiro golpe dado invisível
@export_group("Clarão (Shift)")
@export var clarao_raio := 6.5
@export var clarao_tempo := 1.3          # segundos sem enxergar
@export_group("Sombra Ambulante (Q)")
@export var sombra_alcance := 20.0
@export var sombra_dano := 95
@export var sombra_execucao := 160       # dano se o alvo tiver menos da metade da vida
@export var sombra_carga_de_volta := 50.0  # % devolvido se derrotar

const LUZ := Color("fff0b0")

var inimigo_mirado: Jogador
var _espera := 0.0


func _init() -> void:
	passos_leves = true


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	inimigo_mirado = jogador.inimigo_na_mira(sombra_alcance) if carga >= 100.0 and livre else null
	super(delta, livre, cmd)


func pode_ultimate() -> bool:
	return inimigo_mirado != null


func aviso() -> String:
	if carga >= 100.0:
		if inimigo_mirado:
			return "Sombra: %s" % inimigo_mirado.nome_exibido()
		if jogador.cmd.ultimate_segura:
			return "Mire em um inimigo para usar a Sombra"
	return ""


func _usar_habilidade_1() -> void:
	jogador.golpear("refracao")


func _usar_habilidade_2() -> void:
	jogador.golpear("clarao")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("sombra:%d" % inimigo_mirado.id())


func fator_velocidade(_em_ultimate: bool) -> float:
	return velocidade * (refracao_velocidade if jogador.oculto else 1.0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera = maxf(_espera - delta, 0.0)
	if atacando and _espera <= 0.0 and not jogador.golpeando():
		_espera = adaga_intervalo
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	match tipo.get_slice(":", 0):
		"basico":
			return {
				"dano": adaga_dano, "alcance": adaga_alcance, "recarga": adaga_intervalo, "duracao": adaga_intervalo * 0.92,
				"costas": fator_costas, "emboscada": emboscada_dano, "arma": "adagas de luz"}
		"f":
			return {
				"forma": "linha", "largura": 0.6, "momento": 0.3, "lentidao": 0.35, "tempo_lentidao": 1.5, "emboscada": emboscada_dano,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.35, "arma": "adaga lançada"}
		"refracao":
			return {
				"dano": 0, "alcance": 1.0, "momento": 0.0, "recarga": recarga_1, "duracao": 0.2, "oculta": refracao_tempo, "arma": "refração"}
		"clarao":
			return {
				"forma": "area", "todos": true, "momento": 0.3, "cega": clarao_tempo, "lentidao": 0.3, "tempo_lentidao": clarao_tempo,
				"dano": 15, "alcance": clarao_raio, "recarga": recarga_2, "duracao": 0.45, "arma": "clarão"}
		"sombra":
			return {
				"dano": 0, "alcance": sombra_alcance, "momento": 0.4, "recarga": 6.0, "duracao": 0.5, "arma": "sombra ambulante",
				"sombra": {"alvo": tipo.get_slice(":", 1).to_int(), "dano": sombra_dano, "execucao": sombra_execucao,
					"alcance": sombra_alcance, "carga": sombra_carga_de_volta, "oculta": 2.0, "arma": "sombra ambulante"}}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var pe := jogador.global_position
	match tipo:
		"basico":
			Efeitos.corte(jogo, pe + Vector3.UP * 1.1, jogador.rotation.y, alcance * 0.85, LUZ, randf() < 0.5)
		"f":
			Efeitos.tiro(jogo, pe + Vector3.UP * 1.3 - jogador.global_basis.z * 0.5, fim, true)
			Efeitos.clarao(jogo, fim, 0.4, LUZ)
		"refracao":
			Efeitos.clarao(jogo, pe + Vector3.UP, 1.4, LUZ)
		"clarao":
			Efeitos.clarao(jogo, pe + Vector3.UP * 1.2, alcance, Color.WHITE)
			Efeitos.onda_no_chao(jogo, pe, alcance, LUZ)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.6, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			var corte := smoothstep(0.1, 0.5, t)
			var i := 2 if lado > 0.0 else 0
			p[i] = Vector3(lerpf(0.12, -0.36, corte) * lado, lerpf(0.15, 0.0, corte), -0.3 * sin(corte * PI)) * ativo
			p[i + 1] = Vector3(-0.25, 0, lerpf(-0.7, 1.3, corte) * lado) * ativo
		"f":
			p[2] = Vector3(0.05, 0.2, 0.15).lerp(Vector3(-0.15, 0.08, -0.35), smoothstep(0.15, 0.4, t)) * ativo
		"refracao":
			for i in [0, 2]:
				p[i] = Vector3(0.18 if i == 0 else -0.18, 0.1, 0.0) * ativo
				p[i + 1] = Vector3(0, 0, 0.7 if i == 0 else -0.7) * ativo
		"clarao":
			p[0] = Vector3(0.15, 0.3, -0.15) * ativo
		"sombra":
			p[2] = Vector3(-0.2, lerpf(0.3, 0.0, smoothstep(0.4, 0.6, t)), -0.2) * ativo
			p[3] = Vector3(lerpf(0.5, -0.4, smoothstep(0.4, 0.6, t)), 0, 0.3) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


func pensar_bot(bot: Bot, alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < adaga_alcance - 0.2 and bot.mira_boa(35.0)
	if espera_1 <= 0.0 and not jogador.oculto:
		var fugindo := jogador.vida < vida_maxima * 0.4 and jogador.tempo_sem_dano < 0.5
		bot.cmd.habilidade_1 = fugindo or vendo and distancia > 5.0 and distancia < 14.0 and bot.chance_por_segundo(1.5)
	if not jogador.oculto:
		bot.cmd.melee = vendo and distancia > 3.0 and distancia < melee_alcance - 1.0 and bot.mira_boa(4.0) and bot.chance_por_segundo(1.5)
	if vendo and distancia < clarao_raio - 2.0 and jogador.tempo_sem_dano < 1.0 and bot.chance_por_segundo(1.0):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	bot.cmd.ultimate = inimigo_mirado == alvo and vendo and (alvo.vida < alvo.heroi.vida_maxima * 0.55 or bot.chance_por_segundo(0.2))
