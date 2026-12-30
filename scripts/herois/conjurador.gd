extends Heroi
## As cinco chaves seguem as poses dos modelos. Os efeitos passam pelo árbitro
## de golpes de Jogo, inclusive escudos, estados e alvos escolhidos pelo jogador.
const ORDEM := ["basico", "lanca", "pacto", "algemas", "escarlate"]

var golpes := {}
var _intervalo := 0.0
var _apoio := false
var _procurar_em := 0.0
var _protegido: Jogador


func _ready() -> void:
	configurar()
	_apoio = Sessao.HEROIS[jogador.tipo].funcao == "suporte"
	var textos: Array = Habilidades.TEXTOS[jogador.tipo]
	for i in ORDEM.size():
		golpes[ORDEM[i]].arma = textos[i][1]
	# Mantém as luvas de cada personagem independentes das outras instâncias.
	for parte in ["Faixa", "Manga", "Gota"]:
		var material := StandardMaterial3D.new()
		material.albedo_color = cor_ultimate.darkened(0.62) if parte == "Manga" else cor_ultimate
		material.metallic = 0.55 if parte == "Faixa" else 0.05
		if parte == "Gota":
			material.emission_enabled = true
			material.emission = cor_ultimate
		for mao in ["MaoE", "MaoD"]:
			var malha := jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/%s/%s" % [mao, parte]) as MeshInstance3D
			malha.material_override = material


func configurar() -> void:
	pass


func ataque(dano: int, alcance: float, recarga: float, extra: Dictionary = {}) -> Dictionary:
	var dados := {"dano": dano, "alcance": alcance, "recarga": recarga,
		"duracao": minf(0.5, recarga * 0.9), "momento": 0.27, "forma": "linha", "largura": 0.55}
	dados.merge(extra, true)
	if dados.forma == "area":
		dados.todos = true
	return dados


func secundario(extra: Dictionary = {}) -> Dictionary:
	return ataque(melee_dano, melee_alcance, melee_recarga, extra)


func protecao(alcance: float, aliado: Dictionary, proprio: Dictionary) -> Dictionary:
	alcance_aliado = alcance
	return ataque(0, alcance, recarga_1, {"aliado": 0, "momento": 0.15,
		"fortalece": {"aliado": aliado, "eu": proprio}})


func reiniciar() -> void:
	super()
	_intervalo = 0.0
	_protegido = null
	_procurar_em = 0.0


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_procurar_em -= delta
	super(delta, livre, cmd)


func _usar_melee() -> void:
	jogador.golpear("lanca")


func _usar_habilidade_1() -> void:
	var id := aliado_mirado.id() if alcance_aliado > 0 and is_instance_valid(aliado_mirado) else 0
	jogador.golpear("pacto:%d" % id)


func _usar_habilidade_2() -> void:
	var impulso: Vector3 = golpes.algemas.get("impulso_local", Vector3.ZERO)
	if not impulso.is_zero_approx():
		var eixo := jogador.cmd.mover
		if eixo.is_zero_approx():
			eixo = Vector2(0, -1)
		var rumo := (jogador.global_basis * Vector3(eixo.x, 0, eixo.y)).normalized()
		jogador.arrancar(rumo * impulso.x + Vector3.UP * impulso.y, impulso.z, golpes.algemas.get("atravessa", false))
	jogador.golpear("algemas")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("escarlate")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_intervalo = maxf(0.0, _intervalo - delta)
	if atacando and _intervalo <= 0.0 and not jogador.golpeando():
		_intervalo = golpes.basico.recarga
		jogador.golpear("basico")


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	var chave := tipo.get_slice(":", 0)
	if not golpes.has(chave):
		return {}
	# Jogo pode acrescentar campos ao golpe. Não reutilize o dicionário em outra ativação.
	var g: Dictionary = golpes[chave].duplicate()
	if g.has("aliado"):
		g.aliado = tipo.get_slice(":", 1).to_int()
	return g


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var chave := tipo.get_slice(":", 0)
	var g: Dictionary = golpes[chave]
	var pe := jogador.global_position
	var mao := pe + Vector3.UP * 1.24 - jogador.global_basis.z * 0.55
	var cor := cor_ultimate
	if g.has("aliado"):
		var outro := jogo.jogadores.get_node_or_null(tipo.get_slice(":", 1)) as Jogador
		if outro and outro != jogador and jogo.aliados(jogador, outro):
			Efeitos.raio(jogo, mao, outro.global_position + Vector3.UP, cor, 0.045, 0.18)
			pe = outro.global_position
		Efeitos.onda_no_chao(jogo, pe, 1.8, cor)
	elif g.has("queda") or g.has("gravidade_zero") or g.has("esfera"):
		# O sistema de poderes já desenha a zona de impacto.
		Efeitos.clarao(jogo, mao, 0.4, cor)
	elif g.forma == "area" or g.dano == 0:
		Efeitos.onda_no_chao(jogo, pe, minf(alcance, 9.0), cor)
		if chave == "escarlate":
			Efeitos.pedras_flutuando(jogo, pe, minf(alcance, 5.0), 8, cor)
	elif g.forma == "frente":
		Efeitos.corte(jogo, mao, jogador.rotation.y, alcance, cor, true)
	else:
		var parede := jogo.primeiro_bloco(mao, fim)
		var ate: Vector3 = fim if parede.is_empty() else parede.position
		Efeitos.raio(jogo, mao, ate, cor, 0.025 if chave == "basico" else 0.065, 0.12)
		if chave != "basico":
			Efeitos.clarao(jogo, ate, 0.55, cor)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var arco := sin(t * PI)
	var impulso := smoothstep(0.09, 0.28, t) * (1.0 - smoothstep(0.35, 1.0, t))
	match tipo.get_slice(":", 0):
		"basico":
			var i := 2 if lado > 0 else 0
			p[i] = Vector3(-lado * 0.11 * arco, 0.07 * impulso, 0.08 * arco - 0.26 * impulso)
			p[i+1] = Vector3(0.28, 0.16 * lado, -0.3 * lado) * arco
		"lanca":
			p[2] = Vector3(-0.15 * arco, 0.15 * arco, 0.14 * arco - 0.38 * impulso)
			p[3] = Vector3(0.3, 0.1, -0.65) * impulso
		"pacto":
			p[0] = Vector3(0.18, 0.22, -0.14) * arco
			p[1] = Vector3(0.7, 0, 0.5) * arco
			p[2] = Vector3(-0.12, 0.05, 0.1) * arco
		"algemas", "escarlate":
			var altura := 0.34 if tipo == "escarlate" else 0.12
			for i in [0, 2]:
				var s := 1.0 if i == 0 else -1.0
				p[i] = Vector3(s * (0.2 * arco - 0.25 * impulso), altura * impulso, -0.12 * impulso)
				p[i+1] = Vector3(0.65, 0.15 * s, 0.5 * s) * arco
	return p


func distancia_bot() -> Vector2:
	var alcance: float = golpes.basico.alcance
	return Vector2(0, alcance - 0.3) if alcance < 5 else Vector2(alcance * 0.38, alcance * 0.8)


func segue_aliados() -> bool:
	return _apoio


func aliado_do_bot() -> Jogador:
	if alcance_aliado <= 0 or espera_1 > 0 or jogador.time == 0:
		return null
	if _procurar_em <= 0.0:
		_procurar_em = 0.18
		_protegido = jogador.aliado_em_perigo(alcance_aliado - 0.4)
	if is_instance_valid(_protegido) and not _protegido.morto:
		return _protegido
	return null


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance_aliado)
	bot.cmd.habilidade_1 = aliado_mirado == aliado


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	if jogador.preparando_habilidade():
		return
	var perigo := jogador.vida < vida_maxima * 0.6 and jogador.tempo_sem_dano < 1.5
	if carga >= 100 and vendo and distancia < golpes.escarlate.alcance and (golpes.escarlate.forma == "area" or bot.mira_boa(5.0)):
		bot.cmd.ultimate = true
	elif espera_1 <= 0 and (perigo or (vendo and alcance_aliado <= 0 and bot.chance_por_segundo(0.7))):
		bot.cmd.habilidade_1 = true
	elif vendo and espera_melee <= 0 and distancia <= melee_alcance and bot.mira_boa(4.0):
		bot.cmd.melee = true
	elif espera_2 <= 0 and vendo and _usar_shift_bot(distancia, perigo, bot):
		bot.cmd.habilidade_2_agora = true
		bot.cmd.habilidade_2 = true
	else:
		var perto: bool = golpes.basico.forma == "frente"
		bot.cmd.atirar = vendo and distancia <= golpes.basico.alcance and bot.mira_boa(32.0 if perto else 4.5)


func _usar_shift_bot(distancia: float, perigo: bool, bot: Bot) -> bool:
	var g: Dictionary = golpes.algemas
	if g.has("impulso_local"):
		return perigo or (distancia > golpes.basico.alcance and distancia <= 12.0)
	if g.forma == "area":
		return distancia < g.alcance
	if g.dano == 0:
		return perigo or bot.chance_por_segundo(0.5)
	return distancia <= g.alcance and bot.mira_boa(5.0)
