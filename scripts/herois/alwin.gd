class_name Alwin
extends Heroi

const SANGUE := Color("ef174b")
const VEU := Color("51ffe2")
const LUZ := Color("ffdb73")
const Visual := preload("res://scripts/herois/luz_alwin.gd")

@export_group("Véus")
@export var alcance := 15.0
@export var sucao := 8
const LIMITE_SIFAO := 100
const RECUPERACAO := 3.0
const CURA_SEGUNDO := 30
var dano_sifao := 0
var resfriamento := 0.0
var _cura_entregue := 0
@export var roubo := 3
@export var custo_cura := 5
@export var cura := 10
@export_group("Cadeia")
@export var duracao_elo := 8.0
@export var distancia_elo := 20.0
@export_group("Lança")
@export var impulso := 18.0
@export var dano_lanca := 55
@export_group("Eclipse")
@export var tempo_esfera := 4.0
@export var raio_esfera := 7.0
@export var dano_esfera := 300
@export var custo_por_segundo := 20.0
@export_group("Sol")
@export var duracao_sol := 7.0
@export var recarga_sol := 240.0
@export var dano_renascer := 45
@export var raio_renascer := 6.0
@export var raio_nova := 11.0
@export var dano_nova := 300
@export var dano_feixe := 9
@export var dano_bomba := 60
@export var tempo_bomba := 1.2

var sol := 0.0
var espera_sol := 0.0
var teto_voo := 0.0
var elo := 0.0
var tecendo := false
var ligados: Array[Jogador] = []
var esfera := false
var energia := 0.0
var bomba := 0.0
var _segurando_cura := false
var _cura_visual := 0.0
var _pulso_visual := 0.0
var _cadeia_visual := 0.0
var _giros := [0.0, 0.0]
var _preparo_lanca := 0.0
var _ritmo_eclipse := 0.0
var _forca_visual := 0.0
var _postura: Array[float] = [0.0, 0.0]
var _erguer := 0.0
var canal := 0.0
var _pulso := 0.0
var _dreno := 0.0
var _visual := Visual.new()
var _em_impacto := false
var _jogo: Jogo


func _ready() -> void:
	alcance_aliado = distancia_elo


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_jogo = jogador._jogo
	if resfriamento > 0.0 and not jogador.morto:
		resfriamento = maxf(0.0, resfriamento - delta)
		if resfriamento < 0.00001:
			resfriamento = 0.0
		var devido := floori((RECUPERACAO - resfriamento) * CURA_SEGUNDO + 0.00001)
		_curar(jogador, devido - _cura_entregue)
		_cura_entregue = devido
	espera_sol = maxf(0, espera_sol - delta)
	_pulso = maxf(0, _pulso - delta)
	if _pulso < 0.00001:
		_pulso = 0
	if sol > 0:
		sol = maxf(0, sol - delta)
		if sol < 0.00001:
			_fim_sol()
	if espera_sol < 0.00001:
		espera_sol = 0
	if _preparo_lanca > 0.0:
		_preparo_lanca = maxf(0.0, _preparo_lanca - delta)
		if jogador.morto:
			_preparo_lanca = 0.0
		elif _preparo_lanca == 0.0:
			_lancar("lanca", melee_alcance, 26.0, LUZ if sol > 0 else SANGUE, dano_lanca, 0.0)
	_atualizar_elo(delta)
	# M2 é contínuo. A leitura do botão é feita abaixo.
	var direito := cmd.melee or cmd.melee_seguro
	_segurando_cura = livre and direito and sol <= 0.0 and not jogador.morto
	canal = move_toward(canal, 1.0 if livre and resfriamento <= 0 and cmd.atirar and not direito and not esfera else 0.0, delta * 7.0)
	var toque := cmd.melee
	cmd.melee = false
	super(delta, livre and not esfera, cmd)
	cmd.melee = toque
	if jogador.morto or not livre:
		return
	if tecendo:
		_conectar(jogador.aliado_na_mira(distancia_elo))
		if not cmd.habilidade_1_segura or ligados.size() == 2:
			_confirmar()
	if esfera:
		_carregar(delta, cmd.ultimate_segura)
		return
	if sol > 0:
		if direito and _pulso <= 0:
			bomba = minf(1, bomba + delta / tempo_bomba)
			_visual.orbe(jogador, bomba, LUZ)
			return
		if bomba > 0:
			_disparar_bomba()
			return
	if _pulso > 0:
		return
	if direito and sol <= 0:
		_doar()
	elif cmd.atirar and resfriamento <= 0:
		_sugar()


func tem_recurso(habilidade: int) -> bool:
	if habilidade == 0:
		return not tecendo and not is_instance_valid(jogador.cadeia)
	if habilidade == 1:
		return sol > 0 or jogador.vida > custo_cura
	return true


func _usar_habilidade_1() -> void:
	if is_instance_valid(jogador.cadeia):
		return
	tecendo = true
	jogador.gesticular("cadeia", 0.4)


func _conectar(j: Jogador) -> void:
	if not j or j.morto or j == jogador or j in ligados or ligados.size() >= 2:
		return
	if not _jogo.aliados(jogador, j) or is_instance_valid(j.cadeia):
		return
	ligados.append(j)


func _confirmar() -> void:
	tecendo = false
	if ligados.is_empty():
		espera_1 = 0
		return
	elo = duracao_elo
	espera_1 = recarga_1
	jogador.cadeia = self
	for j in ligados:
		j.cadeia = self
	Sons.no_mapa(_jogo, "sombria", jogador.global_position)


func membros() -> Array[Jogador]:
	var lista: Array[Jogador] = []
	if elo > 0 and not jogador.morto:
		lista.append(jogador)
		for j in ligados:
			if is_instance_valid(j) and not j.morto and j.cadeia == self:
				lista.append(j)
	return lista


func _atualizar_elo(delta: float) -> void:
	if not tecendo and elo <= 0:
		return
	elo = maxf(0, elo - delta)
	for i in range(ligados.size() - 1, -1, -1):
		var j := ligados[i]
		if not is_instance_valid(j) or j.morto or jogador.global_position.distance_to(j.global_position) > distancia_elo or (is_instance_valid(j.cadeia) and j.cadeia != self):
			if is_instance_valid(j) and j.cadeia == self:
				j.cadeia = null
			ligados.remove_at(i)
	if not tecendo and (elo <= 0 or ligados.is_empty()):
		_desligar()
	else:
		_visual.elos(jogador, ligados, LUZ if sol > 0 else SANGUE, tecendo)


func _desligar() -> void:
	if jogador.cadeia == self:
		jogador.cadeia = null
	for j in ligados:
		if is_instance_valid(j) and j.cadeia == self:
			j.cadeia = null
	ligados.clear()
	tecendo = false
	elo = 0
	_visual.limpar_elos()


var _animadores: Array[AnimationPlayer] = []

# Referencial dos ombros atrás da câmera. A escala externa encaixa os
# mesmos pivôs nas articulações do tronco de Alwin.
const CENTRO_OMBROS := Vector3(0, -0.195, 0.055)
const MEIA_LARGURA := 0.23

var _busto: Skeleton3D

func _criar_busto(base: Node3D) -> void:
	_busto = Skeleton3D.new()
	_busto.name = "BustoAlwin"
	base.add_child(_busto)
	_busto.position = CENTRO_OMBROS
	_busto.add_bone("Torax")
	for lado in [-1, 1]:
		var indice := _busto.add_bone("OmbroE" if lado < 0 else "OmbroD")
		_busto.set_bone_parent(indice, 0)
		_busto.set_bone_rest(indice, Transform3D(Basis.IDENTITY, Vector3.RIGHT * lado * MEIA_LARGURA))
	_busto.reset_bone_poses()


func montar_bracos(arma: Node3D, corpo: ModeloHeroi) -> void:
	var tronco := corpo.get_node("Tronco") as Node3D
	var ombros := tronco.get_node("Bracos") as Node3D
	ombros.get_node("BracoE/Visual").hide()
	ombros.get_node("BracoD/Visual").hide()
	var suporte := Node3D.new()
	suporte.name = "OmbrosAlwin"
	tronco.add_child(suporte)
	suporte.position = ombros.position
	suporte.scale = Vector3.ONE * absf(ombros.get_node("BracoD").position.x) / MEIA_LARGURA
	arma.reparent(suporte, false)
	for lado in ["MaoE", "MaoD"]:
		arma.get_node(lado + "/Luva").escala_palma = 0.78
	arma.position = -CENTRO_OMBROS


func animar_maos(delta: float, esquerda: Node3D, direita: Node3D, golpe: String, restante: float) -> void:
	if _animadores.is_empty():
		_criar_busto(esquerda.get_parent_node_3d())
		for pulso in [esquerda, direita]:
			_animadores.append(pulso.get_node("Luva/AnimationPlayer"))
	var curando := (_segurando_cura or (golpe == "pacto" and restante > 0.0)) and not tecendo and not esfera
	_cura_visual = move_toward(_cura_visual, 1.0 if curando else 0.0, delta * (5.5 if curando else 3.0))
	var gesto := "M1"
	var fase := smoothstep(0.0, 1.0, canal) * (0.354 + 0.023 * sin(_pulso_visual * 2.0))
	if esfera:
		gesto = "Q"
		fase = 0.52
	elif restante > 0.0:
		match golpe.get_slice(":", 0):
			"lanca":
				gesto = "Shift"
				fase = 1.0 - restante
			"escarlate":
				gesto = "Q"
				fase = lerpf(0.52, 1.0, 1.0 - restante)
	if _cura_visual > 0.0 and gesto == "M1" and canal == 0.0:
		gesto = "M2"
		var abertura := smoothstep(0.0, 1.0, _cura_visual)
		fase = abertura * (0.42 + 0.055 * sin(_pulso_visual * 2.0))
		esquerda.position += Vector3(0.025, 0.026, 0.059) * abertura
		esquerda.rotate_object_local(Vector3.BACK, -0.18 * abertura)
		esquerda.rotate_object_local(Vector3.RIGHT, 0.13 * abertura)
	for i in _animadores.size():
		var animador := _animadores[i]
		animador.get_parent().restaurar_palma()
		var ativa := gesto == "Q" or (i == 0 and gesto == "M2") or (i == 1 and gesto != "M2")
		var clipe := gesto if ativa else "M1"
		var progresso := fase if ativa else 0.0
		if animador.assigned_animation != clipe:
			animador.play(clipe)
			animador.pause()
		var tempo := progresso * animador.get_animation(clipe).length
		animador.seek(tempo, true)
	_pulso_visual = fmod(_pulso_visual + delta * 2.4, TAU)
	if esfera:
		_forca_visual = energia
		_ritmo_eclipse = fmod(_ritmo_eclipse + delta * (2.1 + 0.9 * energia), TAU)
	elif _erguer <= 0.0:
		_ritmo_eclipse = 0.0
	_erguer = move_toward(_erguer, 1.0 if esfera else 0.0, delta * 3.5)
	var cadeia := (tecendo or not ligados.is_empty()) and not esfera and gesto != "M2"
	_cadeia_visual = move_toward(_cadeia_visual, 1.0 if cadeia else 0.0, delta * 5.0)
	var elo_visual := smoothstep(0.0, 1.0, _cadeia_visual)
	var carga_visual := smoothstep(0.0, 1.0, _erguer)
	var dreno := smoothstep(0.0, 1.0, canal) if gesto == "M1" else 0.0
	var conjurar := maxf(carga_visual, sin(PI * fase) if gesto == "Q" else 0.0)
	var esquerda_ativa := maxf(conjurar, maxf(elo_visual, _cura_visual))
	var direita_ativa := maxf(conjurar, maxf(dreno, sin(PI * fase) if gesto == "Shift" else 0.0))
	var inclinacao := 0.055 * sin(_ritmo_eclipse) * carga_visual + 0.065 * (dreno - _cura_visual)
	_busto.set_bone_pose_rotation(0, Quaternion(Vector3.UP, inclinacao))
	for mao: Node3D in [esquerda, direita]:
		var lado := 1.0 if mao == direita else -1.0
		var onda := sin(_pulso_visual + lado)
		var indice := 1 if mao == direita else 0
		var acao := direita_ativa if mao == direita else esquerda_ativa
		var outra := esquerda_ativa if mao == direita else direita_ativa
		var velocidade := 18.0 if acao > _postura[indice] else 9.0
		_postura[indice] = lerpf(_postura[indice], acao, 1.0 - exp(-velocidade * delta))
		var repouso := 1.0 - _postura[indice]
		var recuo := outra * repouso
		var descanso := Vector3(0.003 * lado, -0.052 + lado * 0.012, 0.113 + lado * 0.014)
		mao.position += descanso * repouso + Vector3(0, -0.049, 0.012) * recuo
		mao.rotate_object_local(Vector3.RIGHT, (0.24 + onda * 0.028) * repouso)
		mao.rotate_object_local(Vector3.UP, lado * 0.24 * repouso)
		mao.get_node("Luva").relaxar(_pulso_visual + lado, repouso)
		var virar := dreno if mao == direita else elo_visual
		var ciclo := _ritmo_eclipse + lado * PI * 0.5
		var arco := sin(ciclo)
		var torcao := cos(ciclo)
		var alvo_giro := -1.84 + 0.22 * torcao if esfera else -(0.94 + lado * 0.21) * repouso
		if virar > 0.0:
			alvo_giro = lerpf(alvo_giro, -3.62 if mao == direita else -3.24, virar)
		var giro := move_toward(_giros[indice], alvo_giro, 9.0 * delta)
		_giros[indice] = giro
		mao.rotate_object_local(Vector3.BACK, lado * (0.11 + onda * 0.036 + giro))
		mao.position.y += 0.006 * onda
		var puxada := sin(_pulso_visual * 2.0)
		if mao == direita and dreno > 0.0 and sol <= 0:
			var puxar := sin(_pulso_visual * 3.0)
			mao.position += Vector3(0.009 * onda, 0.014 * puxar, 0.021 * puxar) * dreno
			mao.rotate_object_local(Vector3.RIGHT, 0.075 * puxar * dreno)
			mao.get_node("Luva").ondular(_pulso_visual * 3.0, 5, dreno * (0.56 + 0.24 * puxar))
		if mao == esquerda:
			mao.position += Vector3(0.074, 0.065 + 0.014 * puxada, 0.028 + 0.024 * puxada) * elo_visual
			if elo_visual > 0.0:
				mao.get_node("Luva").ondular(_pulso_visual * 3, 3 if ligados.size() == 2 else 2, elo_visual)
		if carga_visual > 0.0:
			var raio := 0.057 - 0.048 * _forca_visual + 0.036 * torcao
			mao.position += Vector3(-lado * raio, 0.151 + 0.055 * arco, -0.058 + 0.026 * torcao) * carga_visual
			mao.rotate_object_local(Vector3.RIGHT, 0.24 * torcao * carga_visual)
			mao.rotate_object_local(Vector3.UP, lado * (0.17 - 0.19 * arco) * carga_visual)
			mao.get_node("Luva").ondular(2.0 * ciclo + lado, 5, carga_visual)
		var base := mao.get_parent() as Node3D
		var avancar := sin(PI * fase) if gesto == "Shift" and mao == direita else 0.0
		var apoio := Vector3(lado * (0.425 - 0.065 * carga_visual), -0.385, -0.175)
		apoio.y += 0.047 * virar + 0.028 * carga_visual * onda + 0.065 * avancar
		apoio.z -= 0.14 * avancar + 0.042 * carga_visual
		# O cotovelo conduz o arco e o ombro acompanha com amplitude menor.
		apoio += Vector3(lado * 0.045 * arco, 0.048 * sin(ciclo + 0.65), 0.04 * torcao) * carga_visual
		apoio += Vector3(lado * 0.11, -0.10, 0.0) * repouso
		var ombro := _busto.transform * _busto.get_bone_global_pose(indice + 1).origin
		if base.get_parent() is Camera3D:
			# O polo guia a flexão sem prender o cotovelo a um ponto da tela.
			apoio += Vector3(lado * 0.16, -0.02, -0.04)
			mao.position += Vector3(-lado * 0.014, 0.004, -0.031) * repouso
		if mao == esquerda:
			apoio += Vector3(-0.065, -0.12, -0.025) * _cura_visual
			# Abre o cotovelo antes de recolher a palma, mantendo os ossos rígidos.
			apoio += Vector3(-0.065, -0.095 + 0.055 * cos(_pulso_visual * 2.0), -0.09) * elo_visual
		mao.get_node("Luva").dobrar_braco(base.to_global(apoio), base.to_global(ombro))


func _doar() -> void:
	var alvo := jogador.aliado_na_mira(alcance)
	if not alvo or alvo.vida >= alvo.heroi.vida_maxima or jogador.vida <= custo_cura:
		return
	_pulso = 0.5
	espera_melee = 0.5
	jogador.doar_vida(custo_cura)
	var ganho := _curar(alvo, cura)
	ganhar_carga(ganho * 50.0 / dano_para_ultimate)
	jogador.gesticular("pacto", 0.45)
	_visual.fluxo(jogador, alvo.global_position + Vector3.UP, VEU, true)


func _curar(j: Jogador, valor: int) -> int:
	if j.morto or valor <= 0:
		return 0
	var antes := j.vida
	j.vida = mini(j.heroi.vida_maxima, antes + valor)
	return j.vida - antes


func _atingir(alvo: Node3D, ponto: Vector3, valor: int, golpe: String, amigos := false) -> int:
	var resultado := {"dano": 0}
	_jogo.aplicar_dano(jogador.id(), alvo, valor, ponto, false, golpe, true, amigos, resultado)
	return resultado.get("dano", 0)


func _escolher_sifao(alvos: Array[Dictionary], olho: Vector3, dir: Vector3, mira: Object) -> Dictionary:
	var perto := {}
	var mirado := {}
	var menor := INF
	var distancia_mira := INF
	var angulo := INF
	for a in alvos:
		if a.alvo is Jogador and a.alvo.oculto:
			continue
		var distancia := jogador.global_position.distance_to(a.alvo.global_position)
		if a.alvo is Construcao:
			distancia = olho.distance_to(a.ponto)
		if distancia > alcance:
			continue
		if distancia < menor:
			menor = distancia
			perto = a
		var ate: Vector3 = a.ponto - olho
		var erro := dir.angle_to(ate)
		if a.alvo == mira:
			erro = -1.0
		elif erro > atan2(0.39, ate.length()):
			continue
		if erro < angulo:
			angulo = erro
			distancia_mira = distancia
			mirado = a
	return mirado if distancia_mira <= menor + 1.5 else perto


func _sugar() -> void:
	_pulso = 0.2
	var olho := jogador.camera.global_position
	var dir := -jogador.camera.global_basis.z
	var solar := sol > 0
	var dados := {"forma": "linha" if solar else "frente", "largura": 0.6, "alcance": 22.0 if solar else alcance}
	var alvos := _jogo.alvos_do_golpe(jogador, olho, dir, dados)
	if solar:
		var fim: Vector3 = jogador.parede_na_mira(22).get("position", olho + dir * 22)
		_visual.fluxo(jogador, fim, LUZ, false, true)
	else:
		var raio := PhysicsRayQueryParameters3D.create(olho, olho + dir * alcance, 0xffffffff, [jogador.get_rid()])
		var hit := jogador.get_world_3d().direct_space_state.intersect_ray(raio)
		var escolhido := _escolher_sifao(alvos, olho, dir, hit.get("collider"))
		if escolhido.is_empty():
			return
		alvos.assign([escolhido])
	for a in alvos:
		var feito := _atingir(a.alvo, a.ponto, dano_feixe if solar else sucao, "Feixe solar" if solar else "Sifão")
		if not solar and feito > 0:
			_curar(jogador, mini(roubo, feito))
			_visual.sugar(jogador, a.ponto)
			dano_sifao += feito
			if dano_sifao >= LIMITE_SIFAO:
				dano_sifao -= LIMITE_SIFAO
				resfriamento = RECUPERACAO
				_cura_entregue = 0
	if solar or not alvos.is_empty():
		jogador.gesticular("basico", 0.2)


func _usar_habilidade_2() -> void:
	jogador.gesticular("lanca", 0.85)
	_preparo_lanca = 0.24
	_pulso = 0.55


func _disparar_bomba() -> void:
	_visual.limpar_orbe()
	_lancar("bomba", 24, 24, LUZ, roundi(dano_bomba * lerpf(0.25, 1, bomba)), 2.0 + bomba * 2)
	bomba = 0
	_pulso = 0.3
	jogador.gesticular("basico", 0.3)


func _lancar(tipo: String, distancia: float, rapidez: float, cor: Color, valor: int, raio: float) -> void:
	var origem := jogador.camera.global_position
	var dir := -jogador.camera.global_basis.z
	var destino := _destino(distancia, 0.85 if tipo == "lanca" else 0.45)
	var tempo := maxf(0.04, origem.distance_to(destino) / rapidez)
	_visual.projetil(jogador, destino, tempo, cor, tipo == "lanca")
	get_tree().create_timer(tempo, false, true).timeout.connect(_impacto.bind(tipo, destino, dir, valor, raio, cor))


func _destino(distancia: float, largura: float) -> Vector3:
	var origem := jogador.camera.global_position
	var dir := -jogador.camera.global_basis.z
	var fim: Vector3 = jogador.parede_na_mira(distancia).get("position", origem + dir * distancia)
	var alvos := _jogo.alvos_do_golpe(jogador, origem, dir, {"forma":"linha", "largura":largura, "alcance":distancia})
	if not alvos.is_empty():
		return alvos[0].ponto
	return fim - dir * 0.12


func _impacto(tipo: String, centro: Vector3, dir: Vector3, valor: int, raio: float, cor: Color) -> void:
	if not is_inside_tree() or jogador.morto:
		return
	if tipo == "lanca":
		var dano := 0
		for a in _jogo.alvos_do_golpe(jogador, centro, dir, {"forma":"area", "alcance":1.8}):
			var feito := _atingir(a.alvo, a.ponto, valor, "Lança glacial")
			dano += feito
			if feito > 0 and a.alvo is Jogador:
				_jogo.mover_atingido(jogador, a.alvo, {"empurrao":impulso, "subida":4.5}, dir)
		_curar(jogador, roundi(dano * 0.6))
		_visual.estouro(_jogo, centro, 1.8, cor)
	else:
		_explodir(centro, raio, valor, cor, false, "Bomba solar")


func _usar_ultimate() -> void:
	ultimate_restante = 0
	if sol > 0:
		_visual.limpar_orbe()
		bomba = 0
		_explodir(jogador.global_position + Vector3.UP, raio_nova, dano_nova, LUZ, true, "Supernova")
		return
	if tecendo:
		_confirmar()
	esfera = true
	energia = 0
	_dreno = 0
	jogador.gesticular("escarlate", 0.7)


func _carregar(delta: float, segurando: bool) -> void:
	var grupo: Array[Jogador] = []
	if is_instance_valid(jogador.cadeia):
		grupo = jogador.cadeia.membros()
	if grupo.is_empty():
		grupo.append(jogador)
	var taxa := 1.0 + 0.5 * (grupo.size() - 1)
	energia = minf(1.0, energia + delta * taxa / maxf(tempo_esfera, 0.01))
	_dreno += delta * custo_por_segundo * taxa
	var custo := floori(_dreno + 0.00001)
	if custo > 0:
		for j in grupo:
			j.doar_vida(custo)
		_dreno -= custo
	var centro := _destino(28, 0.6)
	_visual.orbe(jogador, energia, SANGUE, true)
	_visual.mirar(jogador, centro, raio_esfera)
	if segurando and jogador.vida > 1:
		return
	esfera = false
	_visual.limpar_orbe()
	var dano := _explodir(centro, raio_esfera, maxi(1, roundi(energia * dano_esfera)), SANGUE, false, "Eclipse")
	for j in grupo:
		_curar(j, roundi(dano * 0.5))
	energia = 0
	jogador.gesticular("escarlate", 0.6)


func _explodir(centro: Vector3, raio: float, valor: int, cor: Color, amigos: bool, golpe: String) -> int:
	var total := 0
	_em_impacto = true
	for a in _jogo.alvos_do_golpe(jogador, centro, Vector3.UP, {"forma":"area", "alcance":raio}):
		if centro.distance_to(a.ponto) <= raio:
			total += _atingir(a.alvo, a.ponto, valor, golpe)
	if amigos:
		for j: Jogador in _jogo.jogadores.get_children():
			if j == jogador or j.morto or not _jogo.aliados(jogador, j):
				continue
			var ponto := j.global_position + Vector3.UP
			if centro.distance_to(ponto) <= raio and _jogo.linha_livre(centro, ponto):
				_atingir(j, ponto, valor, golpe, true)
	_em_impacto = false
	_visual.estouro(_jogo, centro, raio, cor)
	return total


func ao_causar_dano(dano: int) -> void:
	if not _em_impacto and not esfera:
		super(dano)


func sobreviver() -> bool:
	if espera_sol > 0:
		return false
	_jogo = jogador._jogo
	espera_sol = recarga_sol
	sol = duracao_sol
	teto_voo = jogador.position.y + 12
	jogador.vida = 1
	jogador.limpar_prisoes()
	if esfera:
		carga = 100
		esfera = false
		energia = 0
		_visual.limpar_orbe()
	_visual.transformar(jogador, LUZ)
	_explodir.call_deferred(jogador.global_position + Vector3.UP, raio_renascer, dano_renascer, LUZ, true, "Primeira luz")
	return true


func _fim_sol() -> void:
	sol = 0
	bomba = 0
	jogador.velocity.y = 0
	_visual.restaurar(jogador)


func reiniciar() -> void:
	dano_sifao = 0
	resfriamento = 0.0
	_cura_entregue = 0
	_segurando_cura = false
	_cura_visual = 0.0
	canal = 0.0
	_preparo_lanca = 0.0
	super()
	_desligar()
	_fim_sol()
	esfera = false
	energia = 0
	_pulso = 0


func aviso() -> String:
	if esfera:
		return "ECLIPSE   %d%%   ·   Solte Q" % roundi(energia * 100)
	if bomba > 0:
		return "LUZ   %d%%" % roundi(bomba * 100)
	if tecendo:
		return "CADEIA   %d/2   ·   Solte E" % ligados.size()
	if resfriamento > 0:
		return "RECUPERAÇÃO   %.1fs" % resfriamento
	if elo > 0:
		return "CADEIA   %d   ·   %.1fs" % [ligados.size() + 1, elo]
	if dano_sifao > 0 and sol <= 0:
		return "SIFÃO   %d / 100" % dano_sifao
	return ""


func pose_das_maos(tipo: String, t: float, _lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.55, 1.0, t))
	match tipo.get_slice(":", 0):
		"lanca":
			p[2] = Vector3(-0.085, 0.095, lerpf(0.045, -0.14, smoothstep(0.2, 0.4, t))) * ativo
		"escarlate":
			var impulso := smoothstep(0.0, 0.23, t) * (1.0 - smoothstep(0.28, 1.0, t))
			p[2] = Vector3(0.06, 0.125, -0.15) * impulso
			p[0] = Vector3(-p[2].x, p[2].y, p[2].z)
		"algemas":
			for i in [0, 2]:
				p[i] = Vector3(0.08 if i == 0 else -0.08, lerpf(-0.025, 0.165, smoothstep(0.15, 0.45, t)), -0.12) * ativo
	return p


func distancia_bot() -> Vector2:
	return Vector2(7.0, 13.0)


func segue_aliados() -> bool:
	return true


func aliado_do_bot() -> Jogador:
	if sol > 0 or esfera or jogador.vida < 60:
		return null
	return jogador.aliado_ferido(alcance, 0.75)


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance)
	bot.cmd.melee_seguro = aliado_mirado == aliado
	bot.cmd.habilidade_1 = bot.cmd.melee_seguro and espera_1 <= 0


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	bot.cmd.atirar = vendo and distancia < alcance
	bot.cmd.habilidade_2_agora = vendo and distancia < 7 and bot.mira_boa(12)
	bot.cmd.ultimate = vendo and carga >= 100 and (distancia < raio_nova if sol > 0 else jogador.vida > 95)
	bot.cmd.ultimate_segura = vendo and energia < 0.98 and jogador.vida > 25
	if sol > 0:
		bot.cmd.subir = sol > duracao_sol - 0.5
		bot.cmd.melee_seguro = vendo and bomba < 0.9 and distancia > 8
