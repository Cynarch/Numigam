class_name Bot
extends Node
## IA de um adversário. Fica dentro do Jogador que controla e "aperta as teclas"
## dele (cmd). Só enxerga o inimigo se não houver parede no caminho.

# --- Dificuldade: ajuste à vontade ---
const REACAO := 0.3             # segundos até reagir ao ver o inimigo
const ERRO_MIRA := 2.6          # graus de erro
const GIRO_MAXIMO := 300.0      # graus por segundo
const RAJADA := Vector2(0.5, 1.1)
const PAUSA := Vector2(0.3, 0.7)
const ATACANTES := 2           # quantos do time colam no mesmo adversário; os outros esperam em volta
const INVESTIDA := Vector2(1.4, 2.6)  # segundos batendo de perto antes de abrir distância
const RESPIRO := Vector2(0.7, 1.3)    # segundos afastado antes de voltar
const VIDA_PARA_RECUAR := 0.28  # foge para se curar abaixo disso

var cmd: Comandos
var lado := 1.0                 # para que lado está desviando
var tempo_mirando := 0.0
var cego := 0.0                 # segundos sem enxergar

var _eu: Jogador
var _jogo: Jogo
var _alvo: Jogador
var _tempo_vendo := 0.0
var _ultima_posicao := Vector3.ZERO  # onde viu o alvo pela última vez
var _sabe_posicao := false
var _tempo_sem_ver := 0.0
var _caminho := PackedVector3Array()
var _proximo_caminho := 0.0
var _destino_patrulha := Vector3.INF
var _erro := Vector2.ZERO
var _erro_alvo := Vector2.ZERO
var _troca_erro := 0.0
var _troca_lado := 0.0
var _rajada := 0.0
var _atirando := false
var _recuando := 0.0
var _espera_recuo := 0.0
var _angulo_mira := 180.0
var _preso := 0.0
var _posicao_preso := Vector3.ZERO
var _desatolar := 0.0
var _delta := 0.0
var _troca_alvo := 0.0
var _primeira_busca := true
var _obstaculo: Node3D          # construção ou mini-Lázaro que ele ataca antes do adversário
var _colado := false            # corpo a corpo: batendo (true) ou tomando distância
var _troca_colado := 0.0
var _caca_minis := false        # modo PVE: ora limpa os mini-Lázaros, ora bate no chefe
var _troca_caca := 0.0


func configurar(jogador: Jogador, jogo: Jogo) -> void:
	_eu = jogador
	_jogo = jogo
	cmd = jogador.cmd


## Chamada pelo Jogador antes de cada quadro de física.
func pensar(delta: float) -> void:
	_delta = delta
	cmd.limpar()
	cego = maxf(cego - delta, 0.0)
	if _eu.morto:
		_tempo_vendo = 0.0
		_sabe_posicao = false
		_recuando = 0.0
		return
	tempo_mirando = tempo_mirando + delta if _eu.heroi.mirando else 0.0
	_troca_alvo -= delta
	if _troca_alvo <= 0.0 or not is_instance_valid(_alvo) or not _alvo.is_inside_tree() or _alvo.morto:
		_troca_alvo = 0.3
		# Escolhe imediatamente, mas distribui as próximas buscas entre os bots.
		if _primeira_busca:
			_primeira_busca = false
			_troca_alvo = (1 + absi(str(_eu.name).to_int()) % 18) / 60.0
		var novo := _escolher_alvo()
		if novo != _alvo:
			_tempo_vendo = 0.0
			_sabe_posicao = false
		_alvo = novo
	var vendo := false
	var distancia := 1000.0
	if _alvo:
		distancia = _eu.global_position.distance_to(_alvo.global_position)
		vendo = _enxerga(_alvo)
	_tempo_vendo = _tempo_vendo + delta if vendo else 0.0
	_tempo_sem_ver = 0.0 if vendo else _tempo_sem_ver + delta
	if vendo:
		_ultima_posicao = _alvo.global_position
		_sabe_posicao = true
	elif _alvo and _eu.tempo_sem_dano < 0.2:
		_ultima_posicao = _alvo.global_position  # percebe de onde veio o ataque
		_sabe_posicao = true
	elif _tempo_sem_ver > 12.0:
		_sabe_posicao = false
	var reagiu := vendo and _tempo_vendo > REACAO

	_decidir_recuo(delta)
	_andar(delta, vendo, distancia)
	_obstaculo = _construcao_no_caminho(vendo, distancia)
	var aliado := _eu.heroi.aliado_do_bot() if _obstaculo == null else null
	if _obstaculo == null and aliado == null and _jogo.contra_chefe and not _eu.chefe:
		_obstaculo = _mini_por_perto(delta)
	_mirar(delta, vendo and _obstaculo == null, aliado)
	if _obstaculo:
		cmd.atirar = true
		_eu.heroi.mirando = false
	elif aliado:
		_eu.heroi.apoiar_bot(self, aliado)
	elif _alvo:
		if _eu.heroi.usa_arma:
			_atirar(delta, reagiu, distancia)
			if vendo and distancia < _eu.heroi.melee_alcance - 0.2 and mira_boa(30.0) and _eu.heroi.espera_melee <= 0.0:
				cmd.melee = true
		_eu.heroi.pensar_bot(self, _alvo, distancia, reagiu)


# --- Consultas usadas pelos heróis ---

## A mira está a menos de `graus` do alvo?
func mira_boa(graus: float) -> bool:
	return _angulo_mira < graus


## Sorteio que não depende da taxa de quadros: `vezes` por segundo, em média.
func chance_por_segundo(vezes: float) -> bool:
	return randf() < vezes * _delta


# --- Decisões ---

## Muro do adversário bloqueando a passagem, ou gerador dele ao alcance do golpe.
func _construcao_no_caminho(vendo: bool, distancia: float) -> Construcao:
	var olho := _eu.global_position + Vector3.UP
	for c in _jogo.construcoes():
		if c.do_lado_de(_eu) or c.foi_derrotado() or vendo and distancia < 3.5:
			continue
		var perto := c.ponto_perto(olho)
		var d := olho.distance_to(perto)
		if d < (2.8 if not c.bloqueia() else 2.2):
			if not c.bloqueia() or not vendo:
				return c
	return null


func _mini_por_perto(delta: float) -> MiniLazaro:
	_troca_caca -= delta
	if _troca_caca <= 0.0:
		_troca_caca = randf_range(0.8, 1.6)
		_caca_minis = randf() < 0.5
	if not _caca_minis:
		return null
	var melhor: MiniLazaro = null
	var menor := maxf(2.6, _eu.heroi.distancia_bot().y)
	for m in _jogo.bando.minis():
		var d := m.global_position.distance_to(_eu.global_position)
		if d < menor and not m.do_lado_de(_eu) and _jogo.linha_livre(_eu.camera.global_position, m.global_position + Vector3.UP * 0.4):
			menor = d
			melhor = m
	return melhor


func _escolher_alvo() -> Jogador:
	var melhor: Jogador = null
	var menor := INF
	for j: Jogador in _jogo.jogadores.get_children():
		if j == _eu or j.morto or _jogo.aliados(j, _eu) or _sumiu(j):
			continue
		# Prefere quem está perto, à vista e com pouca vida.
		var d := _eu.global_position.distance_to(j.global_position) + 5.0 * j.vida / j.heroi.vida_maxima
		if _jogo.objetivo and _jogo.objetivo.dentro(j.global_position):
			d -= 8.0 if _jogo.objetivo.prorrogacao else 4.0
		# Quem luta de perto procura um adversário que ainda não esteja cercado.
		if _de_perto():
			d += 5.0 * maxi(_atacantes(j).size() - ATACANTES + 1, 0)
		if j == _alvo:
			d -= 2.0  # evita ficar trocando
		# A penalidade de visão só aumenta a distância.
		if d >= menor:
			continue
		if _jogo.em_times() and not _enxerga(j):
			d += 12.0
		if d < menor:
			menor = d
			melhor = j
	return melhor


## Invisível, a não ser colado no bot.
func _sumiu(j: Jogador) -> bool:
	return j.oculto and j.global_position.distance_to(_eu.global_position) > 2.0


func _enxerga(j: Jogador) -> bool:
	if cego > 0.0 or _sumiu(j):
		return false
	var olho := _eu.camera.global_position
	for altura: float in [j.heroi.altura_corpo * 0.7, j.heroi.altura_corpo]:
		if _jogo.linha_livre(olho, j.global_position + Vector3.UP * altura):
			return true
	return false


func _decidir_recuo(delta: float) -> void:
	_recuando = maxf(_recuando - delta, 0.0)
	_espera_recuo = maxf(_espera_recuo - delta, 0.0)
	var fracao := float(_eu.vida) / _eu.heroi.vida_maxima
	var zona := _jogo.objetivo
	if zona and zona.prorrogacao and zona.na_zona[_eu.time] <= 1:
		_recuando = 0.0
		return
	if fracao < VIDA_PARA_RECUAR and _eu.heroi.recua_bot() and _espera_recuo <= 0.0 and not _eu.rede_ultimate:
		_recuando = 9.0
		_espera_recuo = 22.0
		_destino_patrulha = _ponto_longe_do_alvo()
	elif fracao > 0.75:
		_recuando = 0.0


func _ponto_longe_do_alvo() -> Vector3:
	var melhor := _eu.global_position
	var maior := -1.0
	for p: Node3D in _jogo.pontos_do_time(_eu.time):
		var d := p.global_position.distance_to(_ultima_posicao)
		if d > maior:
			maior = d
			melhor = p.global_position
	return melhor


var _teste_lateral := 0.0


func _andar(delta: float, vendo: bool, distancia: float) -> void:
	_teste_lateral -= delta
	_troca_lado -= delta
	if _troca_lado <= 0.0:
		_troca_lado = randf_range(0.6, 1.5)
		lado = -lado if randf() < 0.75 else lado
	var direcao := Vector3.ZERO
	var faixa := _eu.heroi.distancia_bot()
	var objetivo := _jogo.objetivo
	var destino := objetivo.destino_do_bot(_eu) if objetivo else Vector3.INF
	if objetivo and objetivo.prorrogacao and objetivo.na_zona[_eu.time] <= 1:
		# Não abandona a disputa para perseguir um inimigo ou procurar cura.
		var centro := objetivo.centro()
		if _longe(centro, objetivo.raio * 0.55):
			direcao = _seguir_caminho(delta, centro)
	elif _recuando > 0.0:
		direcao = _seguir_caminho(delta, _destino_patrulha)
	elif objetivo and _longe(destino, objetivo.raio + maxf(faixa.y, 4.0)):
		direcao = _seguir_caminho(delta, destino)  # longe da zona, não para no meio do caminho para brigar
	elif vendo and distancia <= (maxf(faixa.y, 6.0) if _de_perto() else faixa.y) and absf(_alvo.global_position.y - _eu.global_position.y) < 3.0:
		# Na distância boa: circula o alvo, afastando se ele chegar perto demais.
		var para_alvo := _alvo.global_position - _eu.global_position
		para_alvo.y = 0.0
		para_alvo = para_alvo.normalized()
		var lateral := para_alvo.cross(Vector3.UP) * lado
		if faixa.x > 0.0 and _teste_lateral <= 0.0:
			_teste_lateral = 0.12
			var peito := _eu.global_position + Vector3.UP * 0.8
			if not _jogo.linha_livre(peito, peito + lateral * 1.6):
				lado = -lado
				_troca_lado = 0.8
				lateral = -lateral
		if faixa.x > 0.0:
			direcao = lateral
			if distancia < faixa.x:
				direcao = lateral * 0.5 - para_alvo * 1.2
			if chance_por_segundo(0.25):
				cmd.pular = true
		else:
			direcao = _lutar_de_perto(delta, para_alvo, distancia)
		if objetivo and not objetivo.dentro(_eu.global_position):
			direcao = direcao * 0.6 + _seguir_caminho(delta, destino)  # briga puxando para a zona
	elif _aliado_longe():
		direcao = _seguir_caminho(delta, _aliado_longe().global_position)
	elif _sabe_posicao and (objetivo == null or _ultima_posicao.distance_to(destino) < objetivo.raio * 2.0):
		direcao = _seguir_caminho(delta, _ultima_posicao)
		if not vendo and _eu.global_position.distance_to(_ultima_posicao) < 2.5:
			_sabe_posicao = false  # chegou lá e não achou ninguém
	elif objetivo:
		direcao = _seguir_caminho(delta, destino) if _longe(destino, 0.8) else Vector3.ZERO
	else:
		# Sem pistas: ronda o mapa.
		if _destino_patrulha == Vector3.INF or _eu.global_position.distance_to(_destino_patrulha) < 3.0:
			_destino_patrulha = _ponto_de_patrulha()
		direcao = _seguir_caminho(delta, _destino_patrulha)
	direcao = _evitar_ficar_preso(delta, direcao)
	direcao += _afastar_dos_aliados()
	if direcao.length() > 0.1:
		var local := _eu.global_basis.inverse() * direcao.normalized()
		cmd.mover = Vector2(local.x, local.z).limit_length(1.0)


func _longe(ponto: Vector3, quanto: float) -> bool:
	return Vector2(ponto.x - _eu.global_position.x, ponto.z - _eu.global_position.z).length() > quanto


func _de_perto() -> bool:
	return _eu.heroi.distancia_bot().x <= 0.0


## Bots do time, fora este, que lutam de perto contra `alvo`.
func _atacantes(alvo: Jogador) -> Array[Jogador]:
	var lista: Array[Jogador] = []
	if _eu.time != 0:
		for j in _jogo.do_time(_eu.time):
			if j != _eu and j.bot and not j.morto and j.bot._alvo == alvo and j.bot._de_perto():
				lista.append(j)
	return lista


## Entra, bate, abre distância e volta por outro lado. Se já houver gente demais no alvo, ronda em volta.
func _lutar_de_perto(delta: float, para_alvo: Vector3, distancia: float) -> Vector3:
	var tank := _jogo.funcao(_eu) == "tank"
	_troca_colado -= delta if distancia < 3.5 or not _colado else 0.0
	if _troca_colado <= 0.0:
		_colado = not _colado
		_troca_colado = randf_range(INVESTIDA.x, INVESTIDA.y) * (1.5 if tank else 1.0) if _colado else randf_range(RESPIRO.x, RESPIRO.y) * (0.5 if tank else 1.0)
	var parceiros := _atacantes(_alvo)
	var na_frente := parceiros.filter(func(j: Jogador) -> bool:
		return j.global_position.distance_to(_alvo.global_position) < distancia - 0.3).size()
	var entrar := _colado and na_frente < ATACANTES or _eu.rede_ultimate or _alvo.vida < _alvo.heroi.vida_maxima * 0.25
	# Gira para longe do parceiro mais próximo, para cercar em vez de empilhar.
	var perto: Jogador = null
	for j in parceiros:
		if perto == null or j.global_position.distance_to(_eu.global_position) < perto.global_position.distance_to(_eu.global_position):
			perto = j
	var lateral := para_alvo.cross(Vector3.UP) * lado
	if perto and perto.global_position.distance_to(_eu.global_position) < 3.5:
		var longe_dele := _eu.global_position - perto.global_position
		lateral = para_alvo.cross(Vector3.UP) * (1.0 if para_alvo.cross(Vector3.UP).dot(longe_dele) >= 0.0 else -1.0)
	if entrar:
		return lateral * 0.5 + (para_alvo if distancia > 1.8 else (-para_alvo * 0.6 if distancia < 1.3 else Vector3.ZERO))
	var folga := clampf((distancia - 4.5) / 1.5, -1.0, 1.0)
	return lateral * 0.7 + para_alvo * folga


## Para quem anda com o time: o aliado mais próximo, se ele já estiver distante.
func _aliado_longe() -> Jogador:
	if _eu.time == 0 or not _eu.heroi.segue_aliados():
		return null
	var melhor: Jogador = null
	var menor := INF
	for j in _jogo.do_time(_eu.time):
		var d := j.global_position.distance_to(_eu.global_position)
		if j != _eu and not j.morto and not j.heroi.segue_aliados() and d < menor:
			menor = d
			melhor = j
	return melhor if menor > 7.0 else null


## Aliados se atravessam, então os bots abrem espaço entre si.
func _afastar_dos_aliados() -> Vector3:
	var soma := Vector3.ZERO
	const ESPACO := 2.6
	for j in _jogo.do_time(_eu.time) if _eu.time != 0 else ([] as Array[Jogador]):
		var d := _eu.global_position - j.global_position
		d.y = 0.0
		if j != _eu and not j.morto and d.length() < ESPACO:
			soma += d.normalized() * (ESPACO - d.length()) * 0.6 if d.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5)
	return soma


func _ponto_de_patrulha() -> Vector3:
	# Metade das vezes vai na direção do inimigo, para a partida não esfriar.
	if _alvo and randf() < 0.5:
		return _alvo.global_position
	return _jogo.ponto_aleatorio()


func _seguir_caminho(delta: float, destino: Vector3) -> Vector3:
	_proximo_caminho -= delta
	if _proximo_caminho <= 0.0:
		_proximo_caminho = 0.35
		_caminho = _jogo.caminho(_eu.global_position, destino)
		if _caminho.is_empty():
			_proximo_caminho = 0.1  # aguarda a navegação sem consultar a cada quadro
	if _caminho.is_empty():
		var reto := destino - _eu.global_position  # sem mapa: tenta em linha reta
		reto.y = 0.0
		return reto.normalized() if reto.length() > 1.0 else Vector3.ZERO
	for ponto in _caminho:
		var d := ponto - _eu.global_position
		var plano := Vector3(d.x, 0, d.z)
		if plano.length() > 0.7 or d.y > 1.2:
			# Pontos já ultrapassados saem da lista.
			while _caminho.size() > 0 and _caminho[0] != ponto:
				_caminho.remove_at(0)
			return plano.normalized()
	return Vector3.ZERO


func _evitar_ficar_preso(delta: float, direcao: Vector3) -> Vector3:
	if _desatolar > 0.0:
		_desatolar -= delta
		return direcao.rotated(Vector3.UP, 1.2 * lado)
	if direcao.length() < 0.1:
		_preso = 0.0
		_posicao_preso = _eu.global_position
		return direcao
	_preso += delta
	if _preso > 0.8:
		if _eu.global_position.distance_to(_posicao_preso) < 0.5:
			_desatolar = 0.5
			_proximo_caminho = 0.0
			lado = -lado
			cmd.pular = true
		_preso = 0.0
		_posicao_preso = _eu.global_position
	return direcao


func _mirar(delta: float, vendo: bool, aliado: Jogador) -> void:
	_troca_erro -= delta
	if _troca_erro <= 0.0:
		_troca_erro = randf_range(0.2, 0.45)
		var ang := randf() * TAU
		_erro_alvo = Vector2(cos(ang), sin(ang)) * deg_to_rad(ERRO_MIRA) * randf()
	_erro = _erro.lerp(_erro_alvo, 1.0 - exp(-8.0 * delta))

	var olho := _eu.camera.global_position
	var foco := Vector3.ZERO
	if _obstaculo:
		foco = _obstaculo.ponto_perto(olho) if _obstaculo is Construcao else _obstaculo.global_position + Vector3.UP * 0.4
	elif aliado:
		foco = aliado.global_position + Vector3.UP * aliado.heroi.altura_corpo * 0.7
		vendo = true
	elif vendo:
		foco = _alvo.global_position + Vector3.UP * _alvo.heroi.altura_corpo * 0.7
	elif _sabe_posicao and _recuando <= 0.0 and _tempo_sem_ver < 1.5:
		foco = _ultima_posicao + Vector3.UP * 1.2
	else:
		# Olha para onde está indo.
		var passo := Vector3.ZERO
		for ponto in _caminho:
			passo = ponto - _eu.global_position
			if Vector2(passo.x, passo.z).length() > 1.0:
				break
		if Vector2(passo.x, passo.z).length() < 0.2:
			_angulo_mira = 180.0
			return
		foco = olho + Vector3(passo.x, 0, passo.z)
	var d := foco - olho
	var giro := atan2(-d.x, -d.z)
	var mira := atan2(d.y, Vector2(d.x, d.z).length())
	if vendo:
		_angulo_mira = rad_to_deg((-_eu.camera.global_basis.z).angle_to(d))
		giro += _erro.x
		mira += _erro.y
	else:
		_angulo_mira = 180.0
	var maximo := deg_to_rad(GIRO_MAXIMO) * delta
	var suave := 1.0 - exp(-14.0 * delta)
	_eu.rotation.y += clampf(angle_difference(_eu.rotation.y, giro) * suave, -maximo, maximo)
	_eu.cabeca.rotation.x = clampf(_eu.cabeca.rotation.x + clampf((mira - _eu.cabeca.rotation.x) * suave, -maximo, maximo), -1.4, 1.4)


func _atirar(delta: float, reagiu: bool, distancia: float) -> void:
	_rajada -= delta
	if _rajada <= 0.0:
		_atirando = not _atirando
		_rajada = randf_range(RAJADA.x, RAJADA.y) if _atirando else randf_range(PAUSA.x, PAUSA.y)
		if _eu.rede_ultimate:
			_atirando = true
	cmd.atirar = reagiu and _atirando and distancia < 60.0 and mira_boa(5.0)
	if not reagiu and _tempo_sem_ver > 1.0 and _eu.municao < Jogador.PENTE * 0.5:
		cmd.recarregar = true
