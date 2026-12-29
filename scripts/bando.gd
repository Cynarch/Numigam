class_name Bando
extends Node
## Cuida dos mini-Lázaros. O host cria, move e faz cada um bater; os outros PCs só mostram.
## Um golpe os liga pelas chaves "bando" e "anima_bando" de Heroi.dados_golpe.

const ENVIO := 50            # milissegundos entre os avisos de posição
const VISAO := 24.0          # até onde procuram adversários
const ALCANCE := 1.25

@onready var jogo: Jogo = get_parent()

var _contador := 0
var _proximo_envio := 0


func minis() -> Array[MiniLazaro]:
	var lista: Array[MiniLazaro] = []
	for m: MiniLazaro in get_tree().get_nodes_in_group("minis"):
		if not m.is_queued_for_deletion():
			lista.append(m)
	return lista


func do_dono(id: int) -> Array[MiniLazaro]:
	return minis().filter(func(m: MiniLazaro) -> bool: return m.dono == id)


## Só no host.
func ao_golpear(quem: Jogador, golpe: Dictionary) -> void:
	if golpe.has("anima_bando"):
		for m in do_dono(quem.id()):
			m.animado = golpe.anima_bando
	if not golpe.has("bando"):
		return
	var n: int = golpe.bando.quantos
	# Uma turma por vez; o chefe junta várias. Os mais antigos dão lugar aos novos.
	var antigos := do_dono(quem.id())
	for i in maxi(antigos.size() + n - int(golpe.bando.maximo), 0):
		_sumir.rpc(antigos[i].name)
	for i in n:
		# Em leque, na frente dele.
		var ang := quem.rotation.y + (i - (n - 1) / 2.0) * 0.8
		var peito := quem.global_position + Vector3.UP * 0.6
		var pos := quem.global_position - Vector3(sin(ang), 0, cos(ang)) * 1.3 + Vector3.UP * 0.05
		if not jogo.linha_livre(peito, pos + Vector3.UP * 0.55):
			pos = quem.global_position + Vector3.UP * 0.05
		_contador += 1
		var dados: Dictionary = golpe.bando.duplicate()
		dados.merge({"nome": "Mini%d" % _contador, "dono": quem.id(), "time": quem.time, "pos": pos, "giro": ang, "lugar": i})
		_criar.rpc(dados)


@rpc("authority", "call_local", "reliable")
func _criar(dados: Dictionary) -> void:
	jogo.add_child(MiniLazaro.criar(dados))
	Efeitos.clarao(jogo, dados.pos + Vector3.UP * 0.35, 0.8, Lazaro.LUZ)


@rpc("authority", "call_local", "reliable")
func _sumir(nome: String) -> void:
	var m := jogo.get_node_or_null(nome) as MiniLazaro
	if m == null:
		return
	Efeitos.vapor(jogo, m.global_position + Vector3.UP * 0.2, 0.6, 4)
	Sons.no_mapa(jogo, "some", m.global_position, -9.0, 1.7)
	m.queue_free()


## Só no host: todos vão embora.
func dispensar() -> void:
	for m in minis():
		_sumir.rpc(m.name)


## Só no host: avisa os outros PCs quando um deles é atingido.
func feriu(m: MiniLazaro) -> void:
	if m.foi_derrotado():
		_sumir.rpc(m.name)


func _process(_delta: float) -> void:
	var eu := jogo.jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	for m in minis():
		m.mostrar_lado(eu)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	var nomes := PackedStringArray()
	var lugares := PackedVector3Array()
	var giros := PackedFloat32Array()
	for m in minis():
		m.restante -= delta
		var quem := jogo.jogadores.get_node_or_null(str(m.dono)) as Jogador
		if quem == null or m.restante <= 0.0 or m.position.y < -15.0:
			_sumir.rpc(m.name)
			continue
		_agir(m, quem, delta)
		nomes.append(m.name)
		lugares.append(m.position)
		giros.append(m.rotation.y)
	if not nomes.is_empty() and jogo.agora() >= _proximo_envio and not multiplayer.get_peers().is_empty():
		_proximo_envio = jogo.agora() + ENVIO
		_mover.rpc(nomes, lugares, giros)


@rpc("authority", "unreliable_ordered")
func _mover(nomes: PackedStringArray, lugares: PackedVector3Array, giros: PackedFloat32Array) -> void:
	for i in nomes.size():
		var m := jogo.get_node_or_null(nomes[i]) as MiniLazaro
		if m:
			m.rede_posicao = lugares[i]
			m.rede_giro = giros[i]


func _agir(m: MiniLazaro, quem: Jogador, delta: float) -> void:
	m.espera -= delta * (2.0 if m.animado > 0.0 else 1.0)
	m.animado = maxf(m.animado - delta, 0.0)
	m.pensar_em -= delta
	if m.pensar_em <= 0.0 or not _serve(m.alvo):
		m.pensar_em = 0.35
		m.alvo = _escolher(m, quem)
		var meta: Vector3 = (m.alvo if m.alvo else quem as Node3D).global_position
		m.caminho = jogo.caminho(m.global_position, meta)
	var destino: Vector3 = (m.alvo if m.alvo else quem as Node3D).global_position
	var ate := destino - m.global_position
	var plano := Vector3(ate.x, 0, ate.z)
	var perto := ALCANCE if m.alvo else 2.4 + 0.5 * m.lugar
	var anda := Vector3.ZERO
	if plano.length() > perto * 0.8 or absf(ate.y) > 1.6:
		anda = _rumo(m, destino)
	for outro in do_dono(m.dono):  # abrem espaço entre si
		var d := m.global_position - outro.global_position
		if outro != m and d.length() < 0.6:
			anda += (Vector3(d.x, 0, d.z).normalized() if d.length() > 0.02 else Vector3.RIGHT.rotated(Vector3.UP, m.lugar * 2.1)) * 0.7
	anda = anda.limit_length(1.0) * MiniLazaro.VELOCIDADE * (Ritmo.VELOCIDADE if quem.ritmo else 1.0) * (1.25 if m.animado > 0.0 else 1.0)
	m.velocity = Vector3(anda.x, m.velocity.y - MiniLazaro.GRAVIDADE * delta if not m.is_on_floor() else 0.0, anda.z)
	if m.is_on_floor() and m.is_on_wall() and anda.length() > 1.0:
		m.velocity.y = 6.0  # pula o que estiver na frente
	m.move_and_slide()
	var olhar := plano if plano.length() < 2.0 or anda.length() < 0.5 else anda
	if olhar.length() > 0.1:
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-olhar.x, -olhar.z), 1.0 - exp(-14.0 * delta))
	if m.alvo and m.espera <= 0.0 and plano.length() < ALCANCE and absf(ate.y) < 1.6:
		m.espera = m.ritmo
		_bater.rpc(m.name)
		var ponto := m.alvo.global_position + Vector3.UP * 0.6
		if jogo.aplicar_dano(m.dono, m.alvo, m.dano, ponto, false, "mini-Lázaro") and m.alvo is Jogador:
			quem.curar(m.cura)


@rpc("authority", "call_local", "unreliable")
func _bater(nome: String) -> void:
	var m := jogo.get_node_or_null(nome) as MiniLazaro
	if m:
		m.bater(0.35)
		Sons.no_mapa(jogo, "tambor", m.global_position, -12.0, 1.9)


func _rumo(m: MiniLazaro, destino: Vector3) -> Vector3:
	while not m.caminho.is_empty():
		var d := m.caminho[0] - m.global_position
		if Vector2(d.x, d.z).length() > 0.45:
			return Vector3(d.x, 0, d.z).normalized()
		m.caminho.remove_at(0)
	var reto := destino - m.global_position
	return Vector3(reto.x, 0, reto.z).normalized()


## Não persegue quem morreu, saiu ou ficou invisível.
func _serve(alvo: Variant) -> bool:
	return is_instance_valid(alvo) and alvo.is_inside_tree() and not alvo.foi_derrotado() and not (alvo is Jogador and alvo.oculto)


func _escolher(m: MiniLazaro, quem: Jogador) -> Node3D:
	var melhor: Node3D = null
	var menor := VISAO
	for a: Node3D in jogo.adversarios_perto(quem, 1000.0):
		if Jogo.montado(a) or not _serve(a):
			continue
		var d := a.global_position.distance_to(m.global_position)
		if d < menor:
			menor = d
			melhor = a
	return melhor
