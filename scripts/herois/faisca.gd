class_name Faisca
extends Heroi
## Esfaki Ador, goblin das garras de choque: quanto mais acerta, mais rápido fica.
## Acertar enche a VOLTAGEM, que acelera as pernas e as garras e se esvazia se ele parar de brigar.
## Passiva: Estática (quem bate nele de perto leva um choquinho).
## As garras deixam até 3 MARCAS no alvo; a arrancada detona as marcas e, com 3, volta na hora.
## Clique: garras | Shift: Arrancada (vai para onde você olha) | F: Cabo elétrico (puxa você até a parede ou o inimigo)
## Botão direito: Bomba grudenta; de novo detona de longe | Q: Raio Vivo: vira uma bola de raio

@export_group("Garras (clique)")
@export var garras_dano := 22
@export var garras_alcance := 2.9
@export var garras_intervalo := 0.36
@export_group("Passiva: Estática")
@export var estatica_dano := 3
@export_group("Voltagem")
@export var voltagem_por_dano := 0.35
@export var voltagem_perdida := 14.0       # por segundo, depois de 2 s sem acertar
@export var voltagem_velocidade := 0.3     # 0.3 = até 30% mais rápido
@export var voltagem_garras := 0.35        # 0.35 = intervalo até 35% menor
@export_group("Arrancada (Shift)")
@export var velocidade_arrancada := 30.0
@export var duracao_arrancada := 0.22
@export var arrancada_dano := 15
@export var dano_por_marca := 22
@export_group("Cabo elétrico (F)")
@export var cabo_velocidade := 32.0
@export var cabo_sobra := 15.0             # velocidade que continua depois do puxão
@export_group("Raio Vivo (Q)")
@export var raio_vivo_dano := 15           # a cada choque
@export var raio_vivo_ritmo := 0.3
@export var raio_vivo_raio := 4.0
@export var raio_vivo_velocidade := 1.6
@export var estouro_dano := 60             # quando a ultimate acaba

const CHOQUE := Color("a8ecff")

var _espera_garras := 0.0
var _detonou_tudo := false
var _sem_acertar := 0.0
var _bomba := 0.0                # tempo em que ainda dá para detonar a bomba


func _init() -> void:
	recurso = 0.0
	nome_recurso = "VOLTAGEM"


func _ready() -> void:
	revide = estatica_dano


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_bomba = maxf(_bomba - delta, 0.0)
	_sem_acertar += delta
	if jogador.rede_ultimate:
		recurso = 100.0
	elif _sem_acertar > 2.0:
		recurso = maxf(recurso - voltagem_perdida * delta, 0.0)
	if livre and _bomba > 0.0 and cmd.habilidade_2_agora and tem_bomba():
		_bomba = 0.0
		cmd.habilidade_2_agora = false
		jogador.detonar_bomba()
	super(delta, livre, cmd)
	# Detonar 3 marcas devolve a arrancada na hora (o aviso chega depois do uso).
	if _detonou_tudo:
		_detonou_tudo = false
		espera_1 = minf(espera_1, 0.35)


func reiniciar() -> void:
	super()
	recurso = 0.0
	_bomba = 0.0


func ao_causar_dano(dano: int) -> void:
	super(dano)
	_sem_acertar = 0.0
	recurso = minf(recurso + dano * voltagem_por_dano, 100.0)


func tem_bomba() -> bool:
	return jogador.minha_bomba() != null


func aviso() -> String:
	return "%s: detonar a bomba" % nome_tecla(tecla_2) if _bomba > 0.0 and tem_bomba() else ""


func _usar_habilidade_1() -> void:
	var m := jogador.cmd.mover
	var direcao := (jogador.global_basis * Vector3(m.x, 0, m.y)).normalized()
	if m == Vector2.ZERO or m.y < -0.5 and absf(m.x) < 0.5:
		# Para a frente, segue a mira: dá para subir em cima das coisas.
		direcao = -jogador.camera.global_basis.z
		direcao.y = clampf(direcao.y, -0.4, 0.75)
		direcao = direcao.normalized()
	jogador.arrancar(direcao * velocidade_arrancada, duracao_arrancada, true)
	jogador.golpear("arrancada", direcao)
	if jogador.rede_ultimate:
		recarregar_arrancada.call_deferred(0.7)


func recarregar_arrancada(tempo: float) -> void:
	espera_1 = minf(espera_1, tempo)


func ao_detonar(marcas: int) -> void:
	if marcas >= Jogo.MARCAS_MAXIMAS:
		_detonou_tudo = true


## O cabo gruda no inimigo mirado ou na parede e puxa Esfaki Ador até lá.
func _usar_melee() -> void:
	var alvo := jogador.inimigo_na_mira(melee_alcance)
	var peito := jogador.global_position + Vector3.UP * 0.7
	var ate := Vector3.ZERO
	if alvo:
		var volta := (jogador.global_position - alvo.global_position).normalized()
		ate = alvo.global_position + Vector3.UP * 0.7 + volta * 1.3
		jogador.golpear("f", (alvo.global_position + Vector3.UP * 0.9 - jogador.camera.global_position).normalized())
	else:
		var gancho := jogador.parede_na_mira(melee_alcance)
		if gancho.is_empty():
			espera_melee = 0.6  # não alcançou nada: tenta de novo logo
			jogador.golpear("f")
			return
		ate = gancho.position + gancho.normal * 0.6 + Vector3.UP * 0.5
		jogador.golpear("f")
	var caminho := ate - peito
	jogador.arrancar(caminho.normalized() * cabo_velocidade, maxf(caminho.length() / cabo_velocidade, 0.05), false, cabo_sobra)


func _mirar_habilidade_2(ativo: bool) -> void:
	jogador.mirar_granada(ativo)


func _usar_habilidade_2() -> void:
	jogador.lancar_granada()
	_bomba = Granada.TEMPO_MAXIMO + Granada.PAVIO


func _terminar_ultimate() -> void:
	super()
	if not jogador.morto:
		jogador.golpear("estouro")


func fator_velocidade(em_ultimate: bool) -> float:
	return velocidade * (raio_vivo_velocidade if em_ultimate else 1.0 + voltagem_velocidade * recurso / 100.0)


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_espera_garras = maxf(_espera_garras - delta, 0.0)
	if _espera_garras > 0.0 or jogador.golpeando() or jogador.morto:
		return
	if jogador.rede_ultimate:
		_espera_garras = raio_vivo_ritmo
		jogador.golpear("choque")
	elif atacando and not mirando:
		_espera_garras = _intervalo_das_garras()
		jogador.golpear("basico")


func _intervalo_das_garras() -> float:
	return garras_intervalo * (1.0 - voltagem_garras * recurso / 100.0)


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	match tipo:
		"basico":
			# O host não conhece a voltagem, então aceita o ritmo mais rápido.
			return {
				"dano": garras_dano, "alcance": garras_alcance, "recarga": garras_intervalo * (1.0 - voltagem_garras),
				"duracao": _intervalo_das_garras() * 0.92, "marca": 1, "arma": "garras"}
		"arrancada":
			# Recarga curta aqui porque detonar 3 marcas libera a arrancada de novo.
			return {
				"forma": "linha", "largura": 1.3, "todos": true, "momento": 0.0, "detona": dano_por_marca,
				"dano": arrancada_dano, "alcance": 6.6, "recarga": 0.4, "duracao": 0.28, "arma": "arrancada"}
		"f":
			return {
				"forma": "linha", "largura": 0.8, "momento": 0.0, "marca": 1, "lentidao": 0.4, "tempo_lentidao": 0.8,
				"dano": melee_dano, "alcance": melee_alcance, "recarga": melee_recarga, "duracao": 0.3, "arma": "cabo elétrico"}
		"estouro":
			return {
				"forma": "area", "todos": true, "momento": 0.0, "empurrao": 11.0, "subida": 5.0,
				"dano": estouro_dano, "alcance": 5.5, "recarga": 4.0, "duracao": 0.4, "arma": "raio vivo"}
		"choque":
			if em_ultimate:
				return {
					"forma": "area", "todos": true, "momento": 0.0, "dano": raio_vivo_dano, "alcance": raio_vivo_raio,
					"recarga": raio_vivo_ritmo, "duracao": raio_vivo_ritmo * 0.8, "arma": "raio vivo"}
	return {}


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var peito := jogador.global_position + Vector3.UP * 0.85
	match tipo:
		"f":
			var mao := peito - jogador.global_basis.z * 0.5
			var parede := jogo.primeiro_bloco(mao, fim)
			var ate: Vector3 = parede.position if not parede.is_empty() else fim
			Efeitos.raio(jogo, mao, ate, CHOQUE, 0.045, 0.08)
			Efeitos.raio(jogo, mao, ate, Color("ffc93c"), 0.02, 0.25)
			Efeitos.clarao(jogo, ate, 0.5, CHOQUE)
		"choque":
			for j in jogo.adversarios_perto(jogador, alcance):
				Efeitos.raio(jogo, peito, j.global_position + Vector3.UP, CHOQUE, 0.04)
			for i in 2:
				Efeitos.raio(jogo, peito, peito + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 2.2, Color("ffe98a"))
		"estouro":
			Efeitos.explosao_eletrica(jogo, peito, alcance)
			jogo.tremer_perto(peito, 14.0)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.6, 1.0, t))
	match tipo:
		"basico":
			# Rasga em diagonal, de fora para dentro, alternando as mãos.
			var corte := smoothstep(0.12, 0.5, t)
			var i := 2 if lado > 0.0 else 0
			p[i] = Vector3(lerpf(0.1, -0.42, corte) * lado, lerpf(0.26, -0.06, corte), -0.2 * sin(corte * PI) - 0.08) * ativo
			p[i + 1] = Vector3(lerpf(0.4, -0.35, corte), lerpf(-0.2, 0.6, corte) * lado, 0.5 * lado) * ativo
		"arrancada":
			p[0] = Vector3(0.1, 0.1, -0.22) * ativo
			p[2] = Vector3(-0.1, 0.1, -0.22) * ativo
			p[1] = Vector3(0, -0.3, 0.4) * ativo
			p[3] = Vector3(0, 0.3, -0.4) * ativo
		"f":
			p[0] = Vector3(0.14, 0.12, -0.3) * ativo
		"estouro":
			p[0] = Vector3(-0.2, 0.2, -0.1) * ativo
			p[2] = Vector3(0.2, 0.2, -0.1) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(0.0, 2.0)


func pensar_bot(bot: Bot, alvo: Jogador, distancia: float, vendo: bool) -> void:
	bot.cmd.atirar = vendo and distancia < garras_alcance - 0.3 and bot.mira_boa(35.0)
	# Bomba: segura um instante para mirar e solta.
	if mirando:
		bot.cmd.habilidade_2 = bot.tempo_mirando < 0.35
		return
	if _bomba > 0.0:
		var g := jogador.minha_bomba()
		if g and g.global_position.distance_to(alvo.global_position) < 3.5 and bot.chance_por_segundo(4.0):
			bot.cmd.habilidade_2_agora = true
	elif vendo and espera_2 <= 0.0 and distancia > 4.0 and distancia < 13.0 and bot.mira_boa(6.0) and bot.chance_por_segundo(1.2):
		bot.cmd.habilidade_2 = true
		bot.cmd.habilidade_2_agora = true
	if vendo and distancia > 5.0 and distancia < melee_alcance - 1.0 and bot.mira_boa(6.0) and bot.chance_por_segundo(1.5):
		bot.cmd.melee = true
	# Arrancada: detona as marcas ou foge quando está apanhando.
	if espera_1 <= 0.0:
		var marcas := jogador.marcas_em(alvo)
		if vendo and marcas >= 3 and distancia < 5.5 and bot.mira_boa(14.0):
			bot.cmd.mover = Vector2(0, -1)
			bot.cmd.habilidade_1 = true
		elif jogador.vida < vida_maxima * 0.3 and jogador.tempo_sem_dano < 0.5 and bot.chance_por_segundo(2.0):
			bot.cmd.mover = Vector2(bot.lado, 0.4)
			bot.cmd.habilidade_1 = true
	if carga >= 100.0 and vendo and distancia < 6.0:
		bot.cmd.ultimate = true
