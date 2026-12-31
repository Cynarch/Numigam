class_name Jogo
extends Node3D
## Controla a partida: conexão, entrada e saída de jogadores e validação dos tiros.
## O host é a autoridade: quem atira avisa, mas é o host que confirma o dano.

const REVIDE := "estática"
const DEVOLVIDO := "campo elétrico"
## Danos que são resposta a outro golpe. Eles nunca provocam outra resposta, para não entrar em laço.
const RESPOSTAS: Array[String] = [REVIDE, DEVOLVIDO, "contra-golpe"]
const CENA_GRANADA := "res://cenas/granada.tscn"
const MARCAS_MAXIMAS := 3
const CHEFE := "lazaro"  # quem é o chefe do modo PVE, em Sessao.HEROIS
const AZUL := 1
const LARANJA := 2
const CORES_TIMES: Array[Color] = [Color.WHITE, Color("4cc3ff"), Color("ff9a3c")]
const NOMES_TIMES: Array[String] = ["", "Azul", "Laranja"]
## Composição ideal de cada time, por tamanho.
const COMPOSICAO := {
	3: ["tank", "dps", "suporte"],
	6: ["tank", "tank", "dps", "dps", "suporte", "suporte"],
}
## Modo PVE: o time Azul inteiro contra o Lázaro.
const TIME_CONTRA_CHEFE: Array[String] = ["tank", "dps", "dps", "suporte"]
const RENASCER_CONTRA_CHEFE := 8.0   # segundos; se os quatro caírem juntos, é derrota
const PAUSA_ENTRE_LUTAS := 8.0       # segundos entre o fim de uma luta e a próxima
const DURACAO_MARCAS := 6000  # milissegundos
const CORES: Array[Color] = [
	Color("4cc3ff"), Color("ff9a3c"), Color("7ee081"), Color("e56bd8"), Color("ffe066"),
	Color("ff6b6b"), Color("9d8cff"), Color("5ce0c6"), Color("c9d1d9"), Color("b5895b"),
]

@onready var jogadores: Node3D = $Jogadores
@onready var gerador: MultiplayerSpawner = $GeradorDeJogadores
@onready var hud: HUD = $HUD
@onready var poderes: Poderes = $Poderes
@onready var bando: Bando = $Bando

var _ultimo_tiro := {}  # id do jogador -> _relogio do último tiro aceito
var _ultima_granada := {}
var _ultimo_golpe := {}
var _relogio := 0      # milissegundos de partida (para na pausa)
var _cascas := {}      # id de quem tem a casca do Pebe -> {autor, ate}
var _chuvas := {}      # id do Pebe -> meteoros que o gnomo ainda vai chamar
var _meteoros: Array[Dictionary] = []  # já caindo: {autor, ponto, quando, dano, raio, gigante}
var _obras := {}       # id do gnomo -> quando o golem novo fica pronto
var _elos := {}        # id do aliado -> {guarda, ate}
var _contador_construcoes := 0
var _batidas := {}     # id de quem foi socado -> {autor, dano, ate}
var placar_times: Array[int] = [0, 0, 0]
var _marcas := {}      # "alvo|autor" -> {n, ate, alvo}
var _contador_granadas := 0
var _proximo_ponto := 0
var _saindo := false
var contra_chefe := false            # modo PVE; os clientes ficam sabendo pelo host
var _recomeca_em := 0.0              # só no host: maior que 0 = a luta acabou
var _comecou := 0                    # _relogio do início da luta
var objetivo: Objetivo               # ponto ou carga do mapa; null = partida só por abates
var tregua := false                  # só no host: entre rodadas ninguém se fere
var _proximo_bot := -2  # bots usam números negativos no lugar do id de rede
var mapa_nav := RID()
var _regiao_nav := RID()


const PORTO_SOL := "res://cenas/porto_sol.tscn"


## As cenas de teste podem indicar explicitamente outro mapa. Em partidas
## normais o host escolhe antes de criar jogadores, e o cliente segue o host.
func _notification(oque: int) -> void:
	if oque != NOTIFICATION_SCENE_INSTANTIATED:
		return
	if Sessao.mapa != "":
		_trocar_mapa(Sessao.mapa)
	elif em_times() and not Sessao.chefe and Sessao.objetivo == "carga":
		_trocar_mapa(PORTO_SOL)


func _trocar_mapa(caminho_mapa: String) -> void:
	var antigo := $Mapa
	remove_child(antigo)
	antigo.free()
	var novo := (load(caminho_mapa) as PackedScene).instantiate()
	novo.name = "Mapa"
	add_child(novo)
	move_child(novo, 0)


func _ready() -> void:
	Efeitos.preparar_notas(self)
	gerador.spawn_function = _montar_jogador
	jogadores.child_entered_tree.connect(func(_j: Node) -> void: _mostrar_lados.call_deferred())
	multiplayer.peer_disconnected.connect(_ao_desconectar)
	multiplayer.connected_to_server.connect(_ao_conectar)
	multiplayer.connection_failed.connect(sair.bind("Não foi possível conectar. Confira o IP e se a partida está aberta."))
	multiplayer.server_disconnected.connect(sair.bind("O host encerrou a partida."))

	contra_chefe = Sessao.chefe and Sessao.modo in [Sessao.Modo.BOT, Sessao.Modo.HOST]
	match Sessao.modo:
		Sessao.Modo.TREINO:
			hud.definir_status("Treino")
			_adicionar(1, Sessao.nome, Sessao.heroi)
		Sessao.Modo.BOT:
			hud.definir_status("Contra o Lázaro" if contra_chefe else "Contra bots")
			# Os alvos de treino saem de cena. A pausa congela a luta.
			_tirar_alvos()
			process_mode = Node.PROCESS_MODE_PAUSABLE
			hud.process_mode = Node.PROCESS_MODE_ALWAYS
			if em_times():
				_entrar_no_time(1, Sessao.nome, Sessao.heroi, Sessao.time)
				_ligar_objetivo()
				return
			_adicionar(1, Sessao.nome, Sessao.heroi)
			var escolhido := Sessao.heroi_bot
			if escolhido == "":
				escolhido = Sessao.HEROIS.keys().pick_random()
			adicionar_bot(escolhido)
		Sessao.Modo.HOST:
			var peer := ENetMultiplayerPeer.new()
			if peer.create_server(Sessao.PORTA, Sessao.MAX_JOGADORES - 1) != OK:
				sair.call_deferred("Não foi possível criar a partida. Já existe outra aberta neste PC?")
				return
			multiplayer.multiplayer_peer = peer
			hud.definir_status("Host  |  IP local: %s" % _ip_local())
			if em_times():
				_tirar_alvos()
				_entrar_no_time(1, Sessao.nome, Sessao.heroi, Sessao.time)
				_ligar_objetivo()
			else:
				_adicionar(1, Sessao.nome, Sessao.heroi)
		Sessao.Modo.CLIENTE:
			var peer := ENetMultiplayerPeer.new()
			if peer.create_client(Sessao.ip, Sessao.PORTA) != OK:
				sair.call_deferred("Endereço IP inválido.")
				return
			multiplayer.multiplayer_peer = peer
			hud.definir_status("Conectando a %s..." % Sessao.ip)


func _physics_process(delta: float) -> void:
	_relogio += roundi(delta * 1000.0)
	if multiplayer.is_server():
		for j: Jogador in jogadores.get_children():
			j.atualizar_no_host(delta)
		_vencer_marcas()
		_vencer_cascas()
		_vencer_construcoes(delta)
		_chover_meteoros()
		_vencer_obras()
		if contra_chefe:
			_vigiar_luta(delta)


## Milissegundos de partida. Para na pausa.
func agora() -> int:
	return _relogio


func sair(mensagem := "") -> void:
	if _saindo:
		return
	_saindo = true
	get_tree().paused = false
	Sessao.aviso = mensagem
	Sessao.mapa = ""
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	get_tree().change_scene_to_file("res://cenas/menu.tscn")


func _ao_conectar() -> void:
	hud.definir_status("Conectado a %s" % Sessao.ip)
	_registrar.rpc_id(1, Sessao.nome, Sessao.heroi, Sessao.time)


func _ao_desconectar(id: int) -> void:
	_ultimo_tiro.erase(id)
	_ultima_granada.erase(id)
	for chave: String in _ultimo_golpe.keys():
		if chave.begins_with("%d/" % id):
			_ultimo_golpe.erase(chave)
	if multiplayer.is_server() and jogadores.has_node(str(id)):
		_tirar(jogadores.get_node(str(id)))
		if em_times():
			_completar_com_bots()


@rpc("any_peer", "reliable")
func _registrar(nome: String, heroi: String, time: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if em_times():
		if contra_chefe and do_time(AZUL).filter(func(j: Jogador) -> bool: return j.bot == null).size() >= TIME_CONTRA_CHEFE.size():
			_recusar.rpc_id(id, "Essa luta contra o Lázaro já tem quatro pessoas.")
			return
		_preparar_cliente.rpc_id(id, placar_times, contra_chefe, $Mapa.scene_file_path == PORTO_SOL)
		_entrar_no_time(id, nome, heroi, time)
	else:
		_adicionar(id, nome, heroi)


# ---------------------------------------------------------------- times

func em_times() -> bool:
	return (Sessao.formato > 1 or contra_chefe) and Sessao.modo in [Sessao.Modo.BOT, Sessao.Modo.HOST]


## Em times não há alvos de treino. O placar chega pronto para quem entra no meio.
@rpc("authority", "reliable")
func _preparar_cliente(placar: Array[int], pve: bool, porto: bool) -> void:
	contra_chefe = pve
	if porto and $Mapa.scene_file_path != PORTO_SOL:
		# O estado periódico da carga pode chegar antes da mensagem confiável.
		if objetivo:
			for painel in hud.get_children():
				if painel is PainelObjetivo and painel.objetivo == objetivo:
					painel.free()
			objetivo = null
		_trocar_mapa(PORTO_SOL)
	_tirar_alvos()
	placar_times = placar
	hud.definir_placar_times(placar_times)


func _tirar_alvos() -> void:
	if $Mapa.has_node("Alvos"):
		$Mapa/Alvos.free()


## Só no host: se o mapa tiver um objetivo, a partida passa a ser decidida por ele.
func _ligar_objetivo() -> void:
	if contra_chefe:
		return
	for o: Objetivo in $Mapa.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Objetivo):
		if (Sessao.objetivo == "" or o.modo == Sessao.objetivo) and not (o is Carga and not o.pronto()):
			o.ligar(self)
			return


## Só no host: todos voltam às bases. `do_zero` também apaga placar, mortes e ultimates.
func recomecar_partida(do_zero: bool) -> void:
	bando.dispensar()
	for c in construcoes():
		_desfazer_construcao.rpc(c.name)
	if do_zero:
		placar_times = [0, 0, 0]
		_zerar_ultimates.rpc()
	var lugar: Array[int] = [0, 0, 0]
	for j: Jogador in jogadores.get_children():
		if do_zero:
			j.abates = 0
			j.mortes = 0
		var pontos := pontos_do_time(j.time)
		_trazer_de_volta(j, pontos[lugar[j.time] % pontos.size()])
		lugar[j.time] += 1


@rpc("authority", "call_local", "reliable")
func _zerar_ultimates() -> void:
	for j: Jogador in jogadores.get_children():
		if j.is_multiplayer_authority():
			j.heroi.reiniciar()
			j.heroi.carga = 0.0


func do_time(time: int) -> Array[Jogador]:
	var lista: Array[Jogador] = []
	for j: Jogador in jogadores.get_children():
		if j.time == time and not j.is_queued_for_deletion():
			lista.append(j)
	return lista


## Só no host: quem chega vai para o time que pediu, se houver vaga, ou para o
## lado com menos gente. Toma o lugar de um bot.
func _entrar_no_time(id: int, nome: String, heroi: String, pedido := 0) -> void:
	var gente := func(t: int) -> int: return do_time(t).filter(func(j: Jogador) -> bool: return j.bot == null).size()
	var time := AZUL if gente.call(AZUL) <= gente.call(LARANJA) else LARANJA
	if contra_chefe:
		time = AZUL
	elif pedido in [AZUL, LARANJA] and gente.call(pedido) < Sessao.formato:
		time = pedido
	if not Sessao.HEROIS.has(heroi):
		heroi = "faisca"
	if contra_chefe and heroi == CHEFE:
		heroi = _heroi_para("dps", AZUL)
		_avisar.rpc_id(id, "Lázaro é o chefe", "Aqui ele não pode ser escolhido. Você entrou de %s." % Sessao.HEROIS[heroi].nome)
	var bots := do_time(time).filter(func(j: Jogador) -> bool: return j.bot != null)
	if not bots.is_empty():
		var mesma := bots.filter(func(j: Jogador) -> bool: return funcao(j) == Sessao.HEROIS[heroi].funcao)
		_tirar((mesma if not mesma.is_empty() else bots)[0])
	_adicionar(id, nome, heroi, time)
	_completar_com_bots()
	hud.definir_placar_times(placar_times)


## Sai da árvore na hora, para o lugar ficar livre.
func _tirar(j: Jogador) -> void:
	jogadores.remove_child(j)
	j.queue_free()


func funcao(j: Jogador) -> String:
	return Sessao.HEROIS[j.tipo].funcao


## Só no host: preenche cada time com as funções que faltam.
func _completar_com_bots() -> void:
	if contra_chefe and chefe() == null:
		_chamar_chefe()
	for time: int in ([AZUL] if contra_chefe else [AZUL, LARANJA]):
		var faltam: Array = (TIME_CONTRA_CHEFE if contra_chefe else COMPOSICAO[Sessao.formato]).duplicate()
		var faltam_no_time := faltam.size()
		var atuais := do_time(time)
		for j in atuais:
			faltam.erase(funcao(j))
		for i in faltam_no_time - atuais.size():
			adicionar_bot(_heroi_para(faltam[i], time), time)


## Sorteia um herói da função, de preferência um que o time ainda não tenha.
func _heroi_para(qual: String, time: int) -> String:
	var opcoes := Sessao.HEROIS.keys().filter(func(h: String) -> bool:
		return Sessao.HEROIS[h].funcao == qual and not (contra_chefe and h == CHEFE))
	if opcoes.is_empty():
		return _heroi_para("dps", time)  # ainda não existe herói dessa função
	var usados := do_time(time).map(func(j: Jogador) -> String: return j.tipo)
	var novos := opcoes.filter(func(h: String) -> bool: return not usados.has(h))
	return (novos if not novos.is_empty() else opcoes).pick_random()


# -------------------------------------------------- modo PVE: o chefe

## O Lázaro gigante (null = não está em campo).
func chefe() -> Jogador:
	for j: Jogador in jogadores.get_children():
		if j.chefe and not j.is_queued_for_deletion():
			return j
	return null


func _chamar_chefe() -> void:
	_preparar_navegacao()
	_adicionar(_proximo_bot, "Lázaro", CHEFE, LARANJA, true)
	_proximo_bot -= 1
	_comecou = _relogio


## Só no host: vê se a luta acabou e, depois de uma pausa, começa outra.
func _vigiar_luta(delta: float) -> void:
	if _recomeca_em > 0.0:
		_recomeca_em -= delta
		if _recomeca_em <= 0.0:
			_recomecar_luta()
		return
	var lazaro := chefe()
	var time := do_time(AZUL)
	if lazaro == null or time.is_empty():
		return
	if lazaro.morto:
		_acabar_luta(true)
	elif time.all(func(j: Jogador) -> bool: return j.morto):
		_acabar_luta(false)


func _acabar_luta(vitoria: bool) -> void:
	_recomeca_em = PAUSA_ENTRE_LUTAS
	bando.dispensar()
	_mostrar_fim.rpc(vitoria, (_relogio - _comecou) / 1000)


func _recomecar_luta() -> void:
	bando.dispensar()
	var lazaro := chefe()
	if lazaro:
		_tirar(lazaro)
	for j in do_time(AZUL):
		_trazer_de_volta(j)
	_chamar_chefe()


@rpc("authority", "call_local", "reliable")
func _mostrar_fim(vitoria: bool, segundos: int) -> void:
	hud.esconder_morte()
	var tempo := "%d:%02d" % [segundos / 60, segundos % 60]
	if vitoria:
		hud.mostrar_faixa("Vitória!", "Lázaro caiu em %s. Ele volta em instantes." % tempo, Color("ffd23c"), PAUSA_ENTRE_LUTAS)
		Sons.na_tela(self, "ultimate")
	else:
		hud.mostrar_faixa("Derrota", "Os quatro caíram juntos depois de %s. Nova luta em instantes." % tempo, Color("ff5a4d"), PAUSA_ENTRE_LUTAS)
		Sons.na_tela(self, "morte")


@rpc("authority", "call_local", "reliable")
func _avisar(titulo: String, texto: String) -> void:
	hud.mostrar_faixa(titulo, texto, Color("8fd0ff"), 6.0)


## O host não tem vaga para este PC.
@rpc("authority", "reliable")
func _recusar(motivo: String) -> void:
	sair(motivo)


func meu_time() -> int:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	return eu.time if eu else 0


## Joga no mesmo time de quem está neste PC?
func aliado_meu(j: Jogador) -> bool:
	return j.time != 0 and j.time == meu_time()


func _mostrar_lados() -> void:
	if not is_inside_tree():
		return
	for j: Jogador in jogadores.get_children():
		j.mostrar_lado(meu_time())


## Corpos que um disparo deste jogador atravessa: o dele e os dos aliados.
func corpos_do_time(quem: Jogador) -> Array[RID]:
	var lista: Array[RID] = []
	for j: Jogador in jogadores.get_children():
		if j == quem or quem and aliados(j, quem):
			lista.append(j.get_rid())
	for m in bando.minis():
		if quem and m.do_lado_de(quem):
			lista.append(m.get_rid())
	return lista


## Coloca um adversário controlado pela IA na partida (só no host).
func adicionar_bot(heroi: String, time := 0) -> Jogador:
	_preparar_navegacao()
	var id := _proximo_bot
	_proximo_bot -= 1
	var nome := "Bot %s" % Sessao.HEROIS[heroi].nome
	var iguais := do_time(time).filter(func(j: Jogador) -> bool: return j.bot != null and j.tipo == heroi).size()
	_adicionar(id, nome if iguais == 0 else "%s %d" % [nome, iguais + 1], heroi, time)
	return jogadores.get_node(str(id))


func _adicionar(id: int, nome: String, heroi: String, time := 0, como_chefe := false) -> void:
	if jogadores.has_node(str(id)):
		return
	if not Sessao.HEROIS.has(heroi):
		heroi = "faisca"
	if heroi == "lazaro":
		_preparar_navegacao()  # os mini-Lázaros precisam saber andar pelo mapa
	var pontos := pontos_do_time(time)
	var ponto: Node3D = pontos[_proximo_ponto % pontos.size()]
	var desvio := Vector3.ZERO  # se o mapa tiver menos lugares do que gente no time
	if time != 0:
		var vez := do_time(time).size()
		ponto = pontos[vez % pontos.size()]
		desvio = ponto.global_basis.x * 1.3 * (vez / pontos.size())
	gerador.spawn({
		"id": id,
		"heroi": heroi,
		"time": time,
		"chefe": como_chefe,
		"ritmo": not contra_chefe,
		"nome": nome.strip_edges().left(24),
		"pos": ponto.global_position + desvio,
		"giro": ponto.global_rotation.y,
		"cor": CORES_TIMES[time] if time != 0 else CORES[_proximo_ponto % CORES.size()],
	})
	_proximo_ponto += 1


## Executada em todos os PCs para cada jogador que entra.
func _montar_jogador(dados: Dictionary) -> Node:
	var j: Jogador = (load(Sessao.HEROIS[dados.heroi].cena) as PackedScene).instantiate()
	j.name = str(dados.id)
	j.set_multiplayer_authority(maxi(dados.id, 1))  # bots pertencem ao host
	j.get_node("SincronizadorHost").set_multiplayer_authority(1)  # vida e placar são do host
	j.time = dados.time
	j.tipo = dados.heroi
	j.ritmo = dados.ritmo
	if dados.chefe:
		j.virar_chefe()
	j.preparar(dados.nome, dados.pos, dados.giro, dados.cor)
	if dados.id < 0:
		j.bot = Bot.new()
		j.bot.name = "IA"
		j.bot.configurar(j, self)
		j.add_child(j.bot)
	return j


## Calcula por onde dá para andar no mapa. Como é feito na hora, continua
## valendo se você mudar o mapa no editor.
func _preparar_navegacao() -> void:
	if mapa_nav.is_valid():
		return
	# Mapa próprio dos bots, atualizado na hora (sem depender do padrão da Godot).
	mapa_nav = NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(mapa_nav, false)
	NavigationServer3D.map_set_cell_size(mapa_nav, 0.2)
	NavigationServer3D.map_set_cell_height(mapa_nav, 0.1)
	NavigationServer3D.map_set_active(mapa_nav, true)
	var malha := NavigationMesh.new()
	malha.cell_size = 0.2
	malha.cell_height = 0.1  # fino, para reconhecer as escadas
	malha.agent_radius = 0.4
	malha.agent_height = 2.2
	malha.agent_max_climb = 0.3
	malha.agent_max_slope = 45.0
	# Espera os blocos do mapa ficarem prontos.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var geometria := NavigationMeshSourceGeometryData3D.new()
	for bloco: CSGShape3D in $Mapa.find_children("*", "CSGShape3D", true, false):
		if bloco.use_collision and bloco.is_root_shape():
			geometria.add_faces(bloco.bake_collision_shape().get_faces(), bloco.global_transform)
	# Também aceita peças com colisão comum (por exemplo, modelos .glb).
	for peca: CollisionShape3D in $Mapa.find_children("*", "CollisionShape3D", true, false):
		if peca.get_parent().is_in_group("movel"):
			continue
		if peca.get_parent() is StaticBody3D and peca.shape and not peca.disabled:
			var forma := peca.shape as ConcavePolygonShape3D
			var faces := forma.get_faces() if forma else peca.shape.get_debug_mesh().get_faces()
			geometria.add_faces(faces, peca.global_transform)
	NavigationServer3D.bake_from_source_geometry_data(malha, geometria)
	_regiao_nav = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(_regiao_nav, false)
	NavigationServer3D.region_set_navigation_mesh(_regiao_nav, malha)
	NavigationServer3D.region_set_map(_regiao_nav, mapa_nav)
	# Passagens marcadas à mão no mapa (por exemplo, escadas estreitas).
	for ligacao: NavigationLink3D in $Mapa.find_children("*", "NavigationLink3D", true, false):
		ligacao.set_navigation_map(mapa_nav)


## Caminho a pé entre dois pontos (vazio enquanto o mapa não está pronto).
func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	if not _nav_pronta():
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(mapa_nav, de, ate, true)


func ponto_aleatorio() -> Vector3:
	return NavigationServer3D.map_get_random_point(mapa_nav, 1, true) if _nav_pronta() else Vector3.ZERO


func _nav_pronta() -> bool:
	return _regiao_nav.is_valid() and NavigationServer3D.map_get_iteration_id(mapa_nav) > 0


func _exit_tree() -> void:
	for rid: RID in [_regiao_nav, mapa_nav]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)


## Cada time nasce no seu lado do mapa; sem times, vale qualquer ponto.
func pontos_do_time(time: int) -> Array[Node]:
	var bases := _bases()
	if time != 0 and not contra_chefe and not bases.is_empty():
		var lado := objetivo.lado_do_time(time) if objetivo else time
		for b in bases:
			if b.lado == lado:
				return b.pontos()
	return pontos_de_nascimento().filter(func(p: Node3D) -> bool:
		return time == 0 or (p.global_position.z > 0.0) == (time == AZUL))


func _bases() -> Array[BaseDoTime]:
	var lista: Array[BaseDoTime] = []
	lista.assign($Mapa.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is BaseDoTime))
	return lista


## Vêm do nó PontosDeNascimento ou, em mapas sem ele, das bases (cenas/objetivos/base.tscn).
func pontos_de_nascimento() -> Array[Node]:
	if $Mapa.has_node("PontosDeNascimento"):
		return $Mapa/PontosDeNascimento.get_children()
	var lista: Array[Node] = []
	for b in _bases():
		lista.append_array(b.pontos())
	return lista


## Não há parede entre os dois pontos? (Personagens e `alvo` não contam.)
func linha_livre(de: Vector3, ate: Vector3, alvo: Node3D = null) -> bool:
	var r := primeiro_bloco(de, ate)
	return r.is_empty() or r.collider is Alvo or r.collider == alvo


## Primeira coisa sólida entre dois pontos. Personagens, mini-Lázaros e geradores não contam.
func primeiro_bloco(de: Vector3, ate: Vector3) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(de, ate)
	consulta.collision_mask = ~MiniLazaro.CAMADA
	var ignorar: Array[RID] = []
	for j: Jogador in jogadores.get_children():
		ignorar.append(j.get_rid())
	for c in construcoes():
		if not c.bloqueia():
			ignorar.append(c.get_rid())
	consulta.exclude = ignorar
	return get_world_3d().direct_space_state.intersect_ray(consulta)


# ---------------------------------------------------------------- tiros

# Cada pedido vem em dupla: solicitar_* é chamado por quem age e pedir_* é a
# versão que viaja pela rede. Os bots já estão no host, então vão direto.

func solicitar_dano(quem: Jogador, caminho_alvo: NodePath, ponto: Vector3) -> void:
	if quem.bot:
		_processar_dano(quem, caminho_alvo, ponto)
	else:
		pedir_dano.rpc_id(1, caminho_alvo, ponto)


func _remetente() -> Jogador:
	if not multiplayer.is_server():
		return null
	return jogadores.get_node_or_null(str(multiplayer.get_remote_sender_id())) as Jogador


@rpc("any_peer", "call_local", "reliable")
func pedir_dano(caminho_alvo: NodePath, ponto: Vector3) -> void:
	_processar_dano(_remetente(), caminho_alvo, ponto)


func _processar_dano(atirador: Jogador, caminho_alvo: NodePath, ponto: Vector3) -> void:
	var alvo := get_node_or_null(caminho_alvo) as Node3D
	if atirador == null or atirador.morto or not atirador.heroi.usa_arma or alvo == null or alvo == atirador or not alvo.has_method("receber_dano"):
		return
	var id := atirador.id()
	# Limita a cadência (com folga para oscilações da internet).
	var agora := _relogio
	var espera: float = atirador.heroi.intervalo_tiro(atirador.rede_ultimate) * 1000.0 * 0.5
	if agora - int(_ultimo_tiro.get(id, -10000)) < espera:
		return
	# O ponto atingido precisa estar perto do alvo e dentro do alcance da arma.
	if not ponto.is_finite() or ponto.distance_to(alvo.global_position) > 4.0:
		return
	if ponto.distance_to(atirador.global_position) > Jogador.ALCANCE + 4.0:
		return
	_ultimo_tiro[id] = agora
	var critico: bool = alvo.to_local(ponto).y >= alvo.altura_critico
	var dano: int = Jogador.DANO * (2 if critico else 1)
	aplicar_dano(id, alvo, dano, ponto, critico, "tiro na cabeça" if critico else "tiro")


## Só no host: todo dano do jogo passa por aqui.
func aplicar_dano(autor: int, alvo: Node3D, dano: int, ponto: Vector3, critico: bool, arma: String, dano_final := false, fogo_amigo := false, resultado: Dictionary = {}) -> bool:
	var quem := jogadores.get_node_or_null(str(autor)) as Jogador
	if quem and not fogo_amigo and (alvo is Jogador and aliados(quem, alvo) or montado(alvo) and alvo.do_lado_de(quem)):
		return false
	if tregua:
		return false
	if not dano_final and quem and quem.ritmo and dano > 0:
		dano = maxi(roundi(dano * Ritmo.DANO), 1)
	if alvo is Jogador:
		if alvo.morto or (alvo.heroi is Alwin and alvo.heroi.sol > 0.0) or alvo.protecao > 0.0:
			return false
		if quem:
			dano = quem.heroi.ajustar_dano_causado(roundi(dano * quem.furia), alvo)
		dano = alvo.heroi.ajustar_dano_sofrido(dano)
		dano = _amortecer(alvo, dano, quem, arma)
		if dano > 0 and is_instance_valid(alvo.cadeia):
			var grupo: Array[Jogador] = alvo.cadeia.membros()
			if grupo.size() >= 2 and grupo.has(alvo):
				var reduzido := maxi(1, roundi(dano * 0.85))
				var parcela := floori(float(reduzido) / grupo.size())
				var sobra := reduzido % grupo.size()
				# Distribui uma vez. Cada membro usa seu próprio escudo e passiva.
				var acertou := false
				for membro: Jogador in grupo:
					var parte := parcela + int(sobra > 0)
					sobra -= 1
					if parte > 0 and _entregar_dano(quem, membro, parte, membro.global_position + Vector3.UP, critico, arma, resultado):
						acertou = true
				return acertou
	return _entregar_dano(quem, alvo, dano, ponto, critico, arma, resultado)


func _entregar_dano(quem: Jogador, alvo: Node3D, dano: int, ponto: Vector3, critico: bool, arma: String, resultado: Dictionary) -> bool:
	var amigo := quem != null and alvo is Jogador and aliados(quem, alvo)
	var limite := dano
	if resultado.has("dano"):
		# Cura proporcional não conta o excesso de dano do golpe fatal.
		limite = alvo.vida + alvo.escudo if alvo is Jogador else alvo._vida if alvo is Alvo else alvo.vida
	var forma: int = alvo.forma if alvo is Jogador else 0
	dano = alvo.receber_dano(dano)
	if dano <= 0:
		return false
	if not amigo and resultado.has("dano"):
		resultado.dano += mini(limite, dano)
	if alvo is Jogador and alvo.forma != forma:
		_anunciar_quebra.rpc(quem.nome_exibido() if quem else "?", alvo.nome_exibido(), quem.time if quem else 0)
	if alvo is Jogador and alvo.amaldicoado and quem:
		quem.curar(ceili(dano * Taehl.MALDICAO_CURA))
	var derrotou: bool = alvo.foi_derrotado()
	if quem and quem.bot and not amigo:
		quem.heroi.ao_causar_dano(dano)
	elif quem and not amigo:
		_confirmar_acerto.rpc_id(quem.id(), dano, ponto, critico, derrotou)
	if alvo is Construcao:
		_ferir_construcao.rpc(alvo.name, alvo.vida)
	if alvo is MiniLazaro:
		bando.feriu(alvo)
	if derrotou and alvo is Jogador:
		alvo.mortes += 1
		if quem and not amigo:
			quem.abates += 1
		if quem and not amigo and quem.time != 0:
			placar_times[quem.time] += 1
		_anunciar_abate.rpc(quem.nome_exibido() if quem else "?", alvo.nome_exibido(), alvo.id(), arma,
			quem.time if quem else 0, placar_times)
	elif quem and not amigo and alvo is Jogador and alvo.heroi.revide > 0 and not arma in RESPOSTAS \
			and quem.global_position.distance_to(alvo.global_position) < 3.6:
		aplicar_dano(alvo.id(), quem, alvo.heroi.revide, quem.global_position + Vector3.UP, false, REVIDE)
	return true


@rpc("authority", "call_local", "reliable")
func _anunciar_abate(autor: String, vitima: String, id_vitima: int, arma: String, time_autor: int, placar: Array[int]) -> void:
	placar_times = placar
	hud.definir_placar_times(placar_times)
	hud.anunciar_abate(autor, vitima, arma, time_autor)
	if id_vitima == multiplayer.get_unique_id():
		hud.mostrar_morte(autor, arma, tempo_para_renascer())


@rpc("authority", "call_local", "reliable")
func _anunciar_quebra(autor: String, dono: String, time_autor: int) -> void:
	hud.anunciar_abate(autor, "golem de %s" % dono, "o gnomo escapou", time_autor)


## Só no host: devolve o jogador ao ponto mais longe dos adversários.
func renascer(j: Jogador) -> void:
	if j.chefe or _recomeca_em > 0.0 or tregua:
		return  # a próxima luta traz todos de volta
	_trazer_de_volta(j)


func tempo_para_renascer() -> float:
	if objetivo:
		return objetivo.tempo_renascer
	if not contra_chefe and meu_time() != 0:
		return Ritmo.RENASCER_EM_TIMES
	return RENASCER_CONTRA_CHEFE if contra_chefe else Jogador.TEMPO_PARA_RENASCER


func _trazer_de_volta(j: Jogador, melhor: Node3D = null) -> void:
	var escolhido := melhor != null
	var melhor_nota := -1.0
	for ponto: Node3D in ([] as Array[Node]) if escolhido else pontos_do_time(j.time):
		var perto := 1000.0
		for outro: Jogador in jogadores.get_children():
			if outro != j and not outro.morto and not aliados(outro, j):
				perto = minf(perto, ponto.global_position.distance_to(outro.global_position))
		perto += randf() * 3.0  # varia um pouco
		if perto > melhor_nota:
			melhor_nota = perto
			melhor = ponto
	j.forma = 0
	j.vida = j.heroi.vida_maxima
	j.protecao = Jogador.PROTECAO_AO_NASCER
	j.tempo_sem_dano = 0.0
	if j.bot:
		j.voltar_ao_mapa(melhor.global_position, melhor.global_rotation.y)
	else:
		_voltar.rpc_id(j.id(), melhor.global_position, melhor.global_rotation.y)
	j.morto = false


@rpc("authority", "call_local", "reliable")
func _voltar(pos: Vector3, giro: float) -> void:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.voltar_ao_mapa(pos, giro)


# -------------------------------------------------------- corpo a corpo

func solicitar_golpe(quem: Jogador, olho: Vector3, direcao: Vector3, tipo: String) -> void:
	if quem.bot:
		_processar_golpe(quem, olho, direcao, tipo)
	else:
		pedir_golpe.rpc_id(1, olho, direcao, tipo)


@rpc("any_peer", "call_local", "reliable")
func pedir_golpe(olho: Vector3, direcao: Vector3, tipo: String) -> void:
	_processar_golpe(_remetente(), olho, direcao, tipo)


func _processar_golpe(quem: Jogador, olho: Vector3, direcao: Vector3, tipo: String) -> void:
	if quem == null or quem.morto or not olho.is_finite() or not direcao.is_finite():
		return
	if olho.distance_to(quem.global_position) > 5.0 or direcao.is_zero_approx():
		return
	var golpe := quem.heroi.dados_golpe(tipo, quem.rede_ultimate)
	if golpe.is_empty():
		return
	var agora := _relogio
	var chave := "%d/%s" % [quem.id(), tipo.get_slice(":", 0)]
	if agora - int(_ultimo_golpe.get(chave, -100000)) < golpe.recarga * 800.0:
		return
	_ultimo_golpe[chave] = agora
	direcao = direcao.normalized()
	var emboscada := quem.oculto
	quem.ocultar(golpe.get("oculta", 0.0))
	if golpe.has("escudo"):
		for j: Jogador in jogadores.get_children():
			if j == quem or not golpe.has("so_eu") and aliados(j, quem) and j.global_position.distance_to(quem.global_position) <= golpe.alcance:
				j.dar_escudo(golpe.escudo, golpe.tempo_escudo)
	_ajudar_com_golpe(quem, golpe)
	poderes.ao_golpear(quem, golpe, olho, direcao)
	bando.ao_golpear(quem, golpe)
	var atingidos := alvos_do_golpe(quem, olho, direcao, golpe) if golpe.dano > 0 else ([] as Array[Dictionary])
	if not golpe.get("todos", false):
		atingidos = atingidos.slice(0, 1)
	var fim := olho + direcao * float(golpe.alcance)
	if not atingidos.is_empty():
		fim = atingidos[0].ponto
	_mostrar_habilidade.rpc(quem.id(), tipo, fim, golpe.alcance)
	var acertou := false
	for a in atingidos:
		var alvo: Node3D = a.alvo
		var marcas := marcas_de(quem, alvo) if golpe.has("detona") else 0
		var dano: int = golpe.dano
		if golpe.has("perto") and a.ponto.distance_to(olho) <= golpe.perto:
			dano = golpe.dano_perto
		if golpe.has("costas") and alvo is Jogador and _pelas_costas(quem, alvo):
			dano = roundi(dano * golpe.costas)
		if emboscada:
			dano += int(golpe.get("emboscada", 0))
		if golpe.get("rompe", false) and alvo is Jogador and alvo.protecao <= 0:
			alvo.escudo = 0
		if not aplicar_dano(quem.id(), alvo, dano + marcas * int(golpe.get("detona", 0)), a.ponto, marcas >= MARCAS_MAXIMAS, golpe.arma):
			continue
		acertou = true
		if quem.heroi.has_method("apos_acerto"):
			quem.heroi.apos_acerto(tipo.get_slice(":", 0), alvo)
		else:
			_mostrar_impacto.rpc(a.ponto - direcao * 0.35)
		if marcas > 0:
			_definir_marcas(quem, alvo, 0)
			if quem.bot:
				quem.heroi.ao_detonar(marcas)
			else:
				_detonou.rpc_id(quem.id(), marcas)
		if montado(alvo):
			continue
		if golpe.has("marca"):
			_definir_marcas(quem, alvo, marcas_de(quem, alvo) + int(golpe.marca))
		if golpe.has("corrente"):
			_saltar_corrente(quem, alvo, golpe.corrente, golpe.get("cor", Color("a8ecff")))
		if alvo is Alvo and golpe.get("empurrao", 0.0) > 0.0:
			alvo.recuar(direcao * float(golpe.empurrao))
		if alvo is Jogador and not alvo.morto:
			mover_atingido(quem, alvo, golpe, direcao)
			if golpe.has("lentidao"):
				alvo.deixar_lento(golpe.lentidao, golpe.tempo_lentidao)
			if golpe.has("amaldicoa"):
				alvo.dar_estado(&"amaldicoado", true, golpe.amaldicoa)
			if golpe.has("danca"):
				alvo.dar_estado(&"dancando", true, golpe.danca)
			if golpe.has("flutua"):
				alvo.dar_estado(&"gravidade", -1.0, golpe.flutua)
			if golpe.has("cega"):
				if alvo.bot:
					alvo.bot.cego = golpe.cega
				else:
					_cegar.rpc_id(alvo.id(), golpe.cega)
	if acertou and golpe.get("cura", 0) > 0:
		quem.curar(golpe.cura)
	if acertou and golpe.has("cura_time"):
		poderes.curar(quem, quem.aliado_ferido(16.0), golpe.cura_time)


func _pelas_costas(quem: Jogador, alvo: Jogador) -> bool:
	var ate := alvo.global_position - quem.global_position
	ate.y = 0.0
	return (-alvo.global_basis.z).dot(ate.normalized()) > 0.4


@rpc("authority", "call_local", "reliable")
func _cegar(tempo: float) -> void:
	hud.cegar(tempo)


## Empurra, joga para cima ou puxa quem foi atingido.
func mover_atingido(quem: Jogador, alvo: Jogador, golpe: Dictionary, direcao: Vector3) -> void:
	if golpe.get("puxa", false):
		var volta := quem.global_position - alvo.global_position
		var destino := quem.global_position - Vector3(volta.x, 0, volta.z).normalized() * 1.7 + Vector3.UP * 0.15
		if volta.length() < 2.0:
			return
		if alvo.bot:
			alvo.arrastar(destino)
		else:
			arrastar_eu.rpc_id(alvo.id(), destino)
		return
	var empurrao: float = golpe.get("empurrao", 0.0)
	var subida: float = golpe.get("subida", 3.0 if empurrao > 0.0 else 0.0)
	if empurrao <= 0.0 and subida <= 0.0:
		return
	var para := direcao
	if golpe.get("forma", "frente") == "area":
		para = alvo.global_position - quem.global_position
	var impulso := Vector3(para.x, 0, para.z).normalized() * empurrao + Vector3.UP * subida
	var pode_bater := golpe.has("batida")
	if pode_bater:
		_batidas[alvo.id()] = {"autor": quem.id(), "dano": golpe.batida, "ate": _relogio + 1200, "arma": golpe.arma}
	if alvo.bot:
		alvo.empurrar(impulso, pode_bater)
	else:
		_empurrar.rpc_id(alvo.id(), impulso, pode_bater)


# Quem foi socado contra a parede avisa, e o host confirma o dano extra.

func solicitar_batida(quem: Jogador) -> void:
	if quem.bot:
		_processar_batida(quem)
	else:
		pedir_batida.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func pedir_batida() -> void:
	_processar_batida(_remetente())


func _processar_batida(quem: Jogador) -> void:
	if quem == null or quem.morto or not _batidas.has(quem.id()):
		return
	var b: Dictionary = _batidas[quem.id()]
	_batidas.erase(quem.id())
	if _relogio > b.ate:
		return
	var ponto := quem.global_position + Vector3.UP
	_mostrar_batida.rpc(ponto)
	aplicar_dano(b.autor, quem, b.dano, ponto, true, "%s na parede" % b.arma)


@rpc("authority", "call_local", "reliable")
func _mostrar_batida(ponto: Vector3) -> void:
	Efeitos.clarao(self, ponto, 1.8, Color("ffd9a0"))
	Sons.no_mapa(self, "baque", ponto)
	Efeitos.impacto(self, ponto)
	tremer_perto(ponto, 10.0)


@rpc("authority", "call_local", "reliable")
func arrastar_eu(destino: Vector3) -> void:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.arrastar(destino)


@rpc("authority", "call_local", "reliable")
func _empurrar(impulso: Vector3, pode_bater: bool) -> void:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.empurrar(impulso, pode_bater)


## Treme a tela de quem estiver perto do ponto.
func tremer_perto(ponto: Vector3, alcance: float) -> void:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.tremer(clampf(1.0 - eu.global_position.distance_to(ponto) / alcance, 0.0, 1.0))


func aliados(a: Jogador, b: Jogador) -> bool:
	return a.time != 0 and a.time == b.time


## Tudo que pode levar dano de `quem`: adversários e alvos de treino.
func _adversarios(quem: Jogador) -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for j: Jogador in jogadores.get_children():
		if j != quem and not j.morto and not aliados(j, quem):
			lista.append(j)
	for a: Node3D in get_tree().get_nodes_in_group("alvos"):
		if not a.foi_derrotado():
			lista.append(a)
	for c in construcoes():
		if not c.do_lado_de(quem) and not c.foi_derrotado():
			lista.append(c)
	for m in bando.minis():
		if not m.do_lado_de(quem) and not m.foi_derrotado():
			lista.append(m)
	return lista


## Muros, geradores e mini-Lázaros: coisas que um herói põe no mapa.
static func montado(alvo: Node3D) -> bool:
	return alvo is Construcao or alvo is MiniLazaro


func adversarios_perto(quem: Jogador, alcance: float) -> Array[Node3D]:
	return _adversarios(quem).filter(func(a: Node3D) -> bool: return a.global_position.distance_to(quem.global_position) <= alcance)


## Quem um golpe atinge, conforme a forma dele, do melhor alvo ao pior.
func alvos_do_golpe(quem: Jogador, olho: Vector3, direcao: Vector3, golpe: Dictionary) -> Array[Dictionary]:
	var forma: String = golpe.get("forma", "frente")
	var alcance: float = golpe.alcance
	var atingidos: Array[Dictionary] = []
	for alvo in _adversarios(quem):
		# Ponto do corpo do alvo mais próximo da altura dos olhos.
		var ponto := alvo.global_position
		var alto: float = alvo.heroi.altura_corpo if alvo is Jogador else MiniLazaro.ALTURA if alvo is MiniLazaro else 1.6
		ponto.y = clampf(olho.y - 0.2, ponto.y + 0.3, ponto.y + alto)
		var ate := ponto - olho
		if forma == "linha":
			# Mira de longe: vale a altura em que a linha passa pelo alvo.
			ponto.y = clampf(olho.y + direcao.y * ate.length(), alvo.global_position.y + 0.3, alvo.global_position.y + alto)
			ate = ponto - olho
		if alvo is Construcao:
			ponto = alvo.ponto_perto(olho + direcao * minf(alcance, olho.distance_to(alvo.ponto_perto(olho))))
			ate = ponto - olho
		var longe := ate.length()
		if longe > alcance + 0.4:
			continue
		var nota := 0.0
		match forma:
			"area":
				nota = longe
			"linha":
				var avanco := ate.dot(direcao)
				if avanco < 0.0 or (ate - direcao * avanco).length() > golpe.largura:
					continue
				nota = avanco
			_:
				# Precisa estar à frente; colado no alvo, a mira pode errar mais.
				var frente := direcao.dot(ate.normalized())
				if frente < 0.55 and longe > 0.9 or frente < 0.0:
					continue
				nota = -frente
		if not linha_livre(olho, ponto, alvo):
			continue
		atingidos.append({"alvo": alvo, "ponto": ponto, "nota": nota})
	atingidos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.nota < b.nota)
	return atingidos


func tem_alvo_a_frente(quem: Jogador, alcance: float) -> bool:
	var golpe := {"alcance": alcance}
	return not alvos_do_golpe(quem, quem.camera.global_position, -quem.global_basis.z, golpe).is_empty()


## Efeito visual de uma habilidade, em todos os PCs.
@rpc("authority", "call_local", "reliable")
func _mostrar_habilidade(id: int, tipo: String, fim: Vector3, alcance: float) -> void:
	var quem := jogadores.get_node_or_null(str(id)) as Jogador
	if quem == null:
		return
	quem.heroi.mostrar_efeito(self, tipo, fim, alcance)
	Sons.golpe(self, quem.tipo, tipo, quem.global_position)


# ------------------------------------------- proteção (Rebite e Pebe)

func construcoes() -> Array[Construcao]:
	var lista: Array[Construcao] = []
	for c: Construcao in get_tree().get_nodes_in_group("construcoes"):
		if not c.is_queued_for_deletion():
			lista.append(c)
	return lista


## Só no host: a parte de um golpe que ajuda aliados ou levanta construções.
func _ajudar_com_golpe(quem: Jogador, golpe: Dictionary) -> void:
	var aliado: Jogador = null
	if golpe.has("aliado"):
		aliado = jogadores.get_node_or_null(str(golpe.aliado)) as Jogador
		if aliado and (aliado == quem or aliado.morto or not aliados(aliado, quem) \
				or aliado.global_position.distance_to(quem.global_position) > golpe.alcance + 2.0):
			aliado = null
	if golpe.has("reparar"):
		quem.heroi.reparar(golpe.reparar)
	if golpe.has("voltar") or golpe.has("adiantar") or golpe.has("disfarce"):
		for j: Jogador in jogadores.get_children():
			if j.morto or (j != quem and not aliados(quem, j)):
				continue
			if j.global_position.distance_to(quem.global_position) > golpe.alcance:
				continue
			if golpe.has("voltar") and (not golpe.has("aliado") or j == (aliado if aliado else quem)):
				quem.heroi.reverter(j)
			if golpe.has("adiantar"):
				j.heroi.espera_1 = maxf(0, j.heroi.espera_1 - golpe.adiantar)
				j.heroi.espera_2 = maxf(0, j.heroi.espera_2 - golpe.adiantar)
				j.heroi.espera_melee = maxf(0, j.heroi.espera_melee - golpe.adiantar)
			if golpe.has("disfarce"):
				j.ocultar(golpe.disfarce)
	if golpe.has("casca"):
		var alvo := aliado if aliado else quem
		alvo.dar_escudo(golpe.casca.escudo, golpe.casca.tempo)
		_cascas[alvo.id()] = {"autor": quem.id(), "ate": _relogio + roundi(golpe.casca.tempo * 1000.0)}
		_mostrar_casca.rpc(alvo.id(), true)
	if golpe.has("elo") and aliado:
		_elos[aliado.id()] = {"guarda": quem.id(), "ate": _relogio + roundi(golpe.elo * 1000.0)}
		_mostrar_elo.rpc(quem.id(), aliado.id(), golpe.elo)
	if golpe.has("constroi"):
		for c in construcoes():
			if c.dono == quem.id() and c.tipo == golpe.constroi.tipo:
				c.restante = 0.0  # só um por vez
		var frente := quem.global_position - quem.global_basis.z * 1.3
		if not linha_livre(quem.global_position + Vector3.UP, frente + Vector3.UP):
			frente = quem.global_position
		_construir(quem, golpe.constroi, frente, quem.rotation.y)
	if golpe.has("arena"):
		var n := 9
		for i in n:
			var ang := i * TAU / n
			var pos := quem.global_position + Vector3(sin(ang), 0, cos(ang)) * float(golpe.arena)
			_construir(quem, {"tipo": "muro", "vida": 200, "tempo": golpe.tempo_escudo, "raio": 0.0, "cor": golpe.cor}, pos, ang)
	if golpe.has("chuva"):
		_chuvas[quem.id()] = {"restam": golpe.chuva.quantos, "proximo": _relogio + 700, "dados": golpe.chuva}
	if golpe.has("refaz"):
		_obras[quem.id()] = _relogio + roundi(golpe.refaz * 1000.0)
	poderes.apoiar(quem, golpe, aliado)


# ---------------------------------------------------- o gnomo do Pebe

## Só no host: o gnomo escolhe onde cai cada meteoro. O último é gigante.
func _chover_meteoros() -> void:
	for id: int in _chuvas.keys():
		var autor := jogadores.get_node_or_null(str(id)) as Jogador
		var c: Dictionary = _chuvas[id]
		if autor == null or autor.morto or autor.forma != 0:
			_chuvas.erase(id)
			continue
		if _relogio < c.proximo:
			continue
		c.restam -= 1
		c.proximo = _relogio + 550
		var gigante: bool = c.restam <= 0
		if gigante:
			_chuvas.erase(id)
		var raio: float = c.dados.raio_queda * (2.0 if gigante else 1.0)
		var ponto := _onde_cai(autor, c.dados.raio, raio if gigante else 0.0)
		var espera := 1.1 if gigante else 0.65
		_meteoros.append({
			"autor": id, "ponto": ponto, "quando": _relogio + roundi(espera * 1000.0), "raio": raio,
			"dano": c.dados.dano * (2 if gigante else 1), "gigante": gigante})
		_mostrar_meteoro.rpc(id, ponto, raio, espera)
	for m: Dictionary in _meteoros.duplicate():
		if _relogio >= m.quando:
			_meteoros.erase(m)
			_cair_meteoro(m)


## Em cima de um adversário à vista do golem. Com `juntos` maior que 0, prefere onde há mais deles.
func _onde_cai(autor: Jogador, raio: float, juntos: float) -> Vector3:
	var centro := autor.global_position
	var alvos := _adversarios(autor).filter(func(a: Node3D) -> bool:
		return not montado(a) and a.global_position.distance_to(centro) < raio)
	var ponto := centro + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).limit_length(1.0) * raio * 0.8
	if not alvos.is_empty():
		alvos.shuffle()
		var perto := func(a: Node3D) -> int:
			return alvos.filter(func(b: Node3D) -> bool: return a.global_position.distance_to(b.global_position) < juntos).size()
		var melhor: Node3D = alvos[0]
		for a: Node3D in alvos:
			if perto.call(a) > perto.call(melhor):
				melhor = a
		ponto = melhor.global_position
	var chao := primeiro_bloco(ponto + Vector3.UP * 0.5, ponto + Vector3.DOWN * 12.0)
	return chao.position if not chao.is_empty() else ponto


func _cair_meteoro(m: Dictionary) -> void:
	var autor := jogadores.get_node_or_null(str(m.autor)) as Jogador
	if autor == null:
		return
	var golpe := {"forma": "area", "alcance": m.raio, "empurrao": 6.0 if m.gigante else 0.0, "subida": 6.0 if m.gigante else 2.5}
	for a in alvos_do_golpe(autor, m.ponto + Vector3.UP * 1.2, Vector3.FORWARD, golpe):
		var nome := "meteoro gigante do gnomo" if m.gigante else "meteoro do gnomo"
		if aplicar_dano(m.autor, a.alvo, m.dano, a.ponto, m.gigante, nome) and a.alvo is Jogador and not a.alvo.morto:
			var para: Vector3 = a.alvo.global_position - m.ponto
			mover_atingido(autor, a.alvo, golpe.merged({"forma": "frente"}, true), para if para.length() > 0.1 else Vector3.FORWARD)
	if m.gigante:
		# O meteoro final derruba o anel de pedra.
		for c in construcoes():
			if c.dono == m.autor and c.tipo == "muro":
				c.restante = 0.0


@rpc("authority", "call_local", "reliable")
func _mostrar_meteoro(id: int, ponto: Vector3, raio: float, tempo: float) -> void:
	var autor := jogadores.get_node_or_null(str(id)) as Jogador
	if autor:
		var ombro := autor.to_global(Pebe.OMBRO_DO_GNOMO)
		Efeitos.raio(self, ombro, ombro + Vector3.UP * 7.0, Pebe.RUNA)
	Efeitos.meteoro(self, ponto, raio, tempo)
	await get_tree().create_timer(tempo, false).timeout
	if is_inside_tree():
		Sons.no_mapa(self, "explosao", ponto)


## Só no host: o golem novo fica pronto se o gnomo sobreviver à construção.
func _vencer_obras() -> void:
	for id: int in _obras.keys():
		var dono := jogadores.get_node_or_null(str(id)) as Jogador
		if dono == null or dono.morto or dono.forma != 1:
			_obras.erase(id)
			continue
		if _relogio < _obras[id]:
			continue
		_obras.erase(id)
		dono.forma = 0
		dono.vida = (dono.heroi as Pebe).vida_refeito
		dono.protecao = 0.5
		var golpe := {"forma": "area", "alcance": 3.5, "empurrao": 12.0, "subida": 4.0}
		for a in alvos_do_golpe(dono, dono.global_position + Vector3.UP * 1.2, Vector3.FORWARD, golpe):
			if aplicar_dano(id, a.alvo, 30, a.ponto, false, "golem novo") and a.alvo is Jogador and not a.alvo.morto:
				mover_atingido(dono, a.alvo, golpe, Vector3.FORWARD)


func _construir(quem: Jogador, dados: Dictionary, pos: Vector3, giro: float) -> void:
	_contador_construcoes += 1
	var tudo := dados.duplicate()
	tudo.merge({"nome": "Construcao%d" % _contador_construcoes, "dono": quem.id(), "time": quem.time, "pos": pos, "giro": giro})
	_criar_construcao.rpc(tudo)


@rpc("authority", "call_local", "reliable")
func _criar_construcao(dados: Dictionary) -> void:
	add_child(Construcao.criar(dados))
	if dados.tipo == "muro":
		Efeitos.pedras(self, dados.pos + Vector3.UP * 0.3, 2.2, 8)
		tremer_perto(dados.pos, 10.0)


@rpc("authority", "call_local", "reliable")
func _ferir_construcao(nome: String, vida: int) -> void:
	var c := get_node_or_null(nome) as Construcao
	if c:
		c.mostrar_dano(vida)


@rpc("authority", "call_local", "reliable")
func _desfazer_construcao(nome: String) -> void:
	var c := get_node_or_null(nome) as Construcao
	if c:
		Sons.no_mapa(self, "quebra", c.global_position)
		c.desmontar(self)


func _vencer_construcoes(delta: float) -> void:
	for c in construcoes():
		c.restante -= delta
		if c.restante <= 0.0 or c.foi_derrotado():
			_desfazer_construcao.rpc(c.name)


func solicitar_muro(quem: Jogador, pos: Vector3, giro: float) -> void:
	if quem.bot:
		_processar_muro(quem, pos, giro)
	else:
		pedir_muro.rpc_id(1, pos, giro)


@rpc("any_peer", "call_local", "reliable")
func pedir_muro(pos: Vector3, giro: float) -> void:
	_processar_muro(_remetente(), pos, giro)


func _processar_muro(quem: Jogador, pos: Vector3, giro: float) -> void:
	if quem == null or quem.morto or not quem.heroi is Pebe or not pos.is_finite() or not is_finite(giro):
		return
	var h: Pebe = quem.heroi
	var chave := "%d/erguer" % quem.id()
	if pos.distance_to(quem.global_position) > h.muro_alcance + 5.0 or _relogio - int(_ultimo_golpe.get(chave, -100000)) < h.recarga_2 * 800.0:
		return
	_ultimo_golpe[chave] = _relogio
	_construir(quem, {"tipo": "muro", "vida": h.muro_vida, "tempo": h.muro_tempo, "raio": 0.0, "cor": Pebe.RUNA}, pos, giro)


## Só no host: campos do Rebite e o elo com ele diminuem o dano de `alvo`.
func _amortecer(alvo: Jogador, dano: int, quem: Jogador, arma: String) -> int:
	if poderes.aparou(alvo, quem, arma):
		return 0
	var no_campo := false
	for j: Jogador in jogadores.get_children():
		if j.heroi is Rebite and j.rede_ultimate and not j.morto and (j == alvo or aliados(j, alvo)) \
				and j.global_position.distance_to(alvo.global_position) <= j.heroi.fortaleza_raio:
			no_campo = true
			dano = ceili(dano / 2.0)
			if quem and not arma in RESPOSTAS:
				var ponto := quem.global_position + Vector3.UP
				mostrar_raio(alvo.global_position + Vector3.UP, ponto, Color("a8ecff"))
				aplicar_dano(j.id(), quem, j.heroi.fortaleza_devolve, ponto, false, DEVOLVIDO)
			break
	if not no_campo:
		for c in construcoes():
			if c.raio > 0.0 and c.do_lado_de(alvo) and not c.foi_derrotado() and c.global_position.distance_to(alvo.global_position) <= c.raio:
				var parte := mini(floori(dano / 2.0), c.vida)
				c.receber_dano(parte)
				_ferir_construcao.rpc(c.name, c.vida)
				dano -= parte
				break
	if _elos.has(alvo.id()):
		var guarda := jogadores.get_node_or_null(str(_elos[alvo.id()].guarda)) as Jogador
		if guarda == null or guarda.morto or _relogio > _elos[alvo.id()].ate:
			_elos.erase(alvo.id())
		else:
			# O elo nunca derrota o Rebite.
			var parte := clampi(floori(dano / 2.0), 0, guarda.vida + guarda.escudo - 1)
			dano -= guarda.receber_dano(parte) if parte > 0 else 0
	return dano


@rpc("authority", "call_local", "reliable")
func _mostrar_elo(guarda: int, aliado: int, tempo: float) -> void:
	var elo := Elo.new()
	elo.guarda = jogadores.get_node_or_null(str(guarda)) as Jogador
	elo.aliado = jogadores.get_node_or_null(str(aliado)) as Jogador
	elo.restante = tempo
	add_child(elo)


@rpc("authority", "call_local", "reliable")
func _mostrar_casca(id: int, ligada: bool) -> void:
	var quem := jogadores.get_node_or_null(str(id)) as Jogador
	if quem == null:
		return
	if quem.tipo == "vespa":
		if not ligada:
			var pele := preload("res://scripts/herois/efeitos_lendas.gd").new()
			var base := quem.global_position + Vector3.UP * 0.15
			pele.iniciar(quem.heroi.cor_ultimate, base)
			pele.selo(base, 4, "vespa")
			pele.finalizar(self, 0.32, 3.0, 0.35)
		return
	if quem.has_node("CascaPedra"):
		quem.get_node("CascaPedra").free()
	if ligada:
		var casca := CascaPedra.new()
		casca.name = "CascaPedra"
		quem.add_child(casca)
	else:
		Efeitos.pedras(self, quem.global_position + Vector3.UP * 0.9, 4.0, 18)
		Efeitos.onda_no_chao(self, quem.global_position, 4.0, Pebe.RUNA)


## A casca estoura quando o escudo quebra ou o tempo acaba.
func _vencer_cascas() -> void:
	for id: int in _cascas.keys():
		var dono := jogadores.get_node_or_null(str(id)) as Jogador
		var casca: Dictionary = _cascas[id]
		if dono and not dono.morto and dono.escudo > 0 and _relogio < casca.ate:
			continue
		_cascas.erase(id)
		if dono == null:
			continue
		_mostrar_casca.rpc(id, false)
		var autor := jogadores.get_node_or_null(str(casca.autor)) as Jogador
		if autor == null or (not autor.heroi is Pebe and autor.tipo != "vespa"):
			continue
		var golpe := {"forma": "area", "alcance": 4.0 if autor.tipo == "vespa" else autor.heroi.estilhaco_raio}
		for a in alvos_do_golpe(dono, dono.global_position + Vector3.UP * 1.2, Vector3.FORWARD, golpe):
			if aplicar_dano(autor.id(), a.alvo, 40 if autor.tipo == "vespa" else autor.heroi.estilhaco_dano, a.ponto, false, "estilhaços") and a.alvo is Jogador:
				a.alvo.deixar_lento(0.3, 1.5)


# ---------------------------------------------- marcas elétricas (Esfaki Ador)

func marcas_de(autor: Jogador, alvo: Node3D) -> int:
	var m: Dictionary = _marcas.get("%s|%d" % [get_path_to(alvo), autor.id()], {})
	return m.get("n", 0)


func _definir_marcas(autor: Jogador, alvo: Node3D, n: int) -> void:
	n = mini(n, MARCAS_MAXIMAS)
	if n > 0 and alvo.foi_derrotado():
		n = 0
	var caminho_alvo := get_path_to(alvo)
	var chave := "%s|%d" % [caminho_alvo, autor.id()]
	if n > 0:
		_marcas[chave] = {"n": n, "ate": _relogio + DURACAO_MARCAS, "alvo": caminho_alvo}
	else:
		_marcas.erase(chave)
	_mostrar_marcas.rpc(caminho_alvo, n)


func _vencer_marcas() -> void:
	for chave: String in _marcas.keys():
		var alvo := get_node_or_null(_marcas[chave].alvo) as Node3D
		if alvo == null or alvo.foi_derrotado() or _relogio > _marcas[chave].ate:
			var onde: NodePath = _marcas[chave].alvo
			_marcas.erase(chave)
			if alvo:
				_mostrar_marcas.rpc(onde, 0)


@rpc("authority", "call_local", "reliable")
func _mostrar_marcas(caminho_alvo: NodePath, n: int) -> void:
	var alvo := get_node_or_null(caminho_alvo) as Node3D
	if alvo:
		MarcasEletricas.mostrar(alvo, n)


@rpc("authority", "call_local", "reliable")
func _detonou(marcas: int) -> void:
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.heroi.ao_detonar(marcas)


## O choque pula para o adversário mais próximo de quem foi atingido.
func _saltar_corrente(quem: Jogador, de: Node3D, dano: int, cor: Color) -> void:
	var saida := de.global_position + Vector3.UP
	var melhor: Node3D = null
	var menor := 6.0
	for a in _adversarios(quem):
		var d := a.global_position.distance_to(de.global_position)
		if a != de and d < menor and linha_livre(saida, a.global_position + Vector3.UP):
			menor = d
			melhor = a
	if melhor:
		var chegada := melhor.global_position + Vector3.UP
		mostrar_raio(saida, chegada, cor)
		aplicar_dano(quem.id(), melhor, dano, chegada, false, "choque em cadeia")


## Só no host: raio visto em todos os PCs.
func mostrar_raio(de: Vector3, ate: Vector3, cor: Color) -> void:
	_mostrar_raio.rpc(de, ate, cor)


@rpc("authority", "call_local", "reliable")
func _mostrar_raio(de: Vector3, ate: Vector3, cor: Color) -> void:
	Efeitos.raio(self, de, ate, cor)
	Sons.no_mapa(self, "choque", ate, -5.0)


@rpc("authority", "call_local", "reliable")
func _mostrar_impacto(ponto: Vector3) -> void:
	Sons.no_mapa(self, "impacto", ponto)
	Efeitos.impacto(self, ponto)
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu and eu.global_position.distance_to(ponto) < 4.0:
		eu.tremer(0.45)


@rpc("authority", "call_local", "reliable")
func _confirmar_acerto(dano: int, ponto: Vector3, critico: bool, derrotou: bool) -> void:
	hud.marcar_acerto(critico, derrotou)
	Sons.na_tela(self, "abate" if derrotou else "critico" if critico else "acerto", -4.0)
	var eu := jogadores.get_node_or_null(str(multiplayer.get_unique_id())) as Jogador
	if eu:
		eu.heroi.ao_causar_dano(dano)
	Efeitos.numero_de_dano(self, ponto, dano, critico)


# -------------------------------------------------------------- granada

func solicitar_granada(quem: Jogador, origem: Vector3, direcao: Vector3) -> void:
	if quem.bot:
		_processar_granada(quem, origem, direcao)
	else:
		pedir_granada.rpc_id(1, origem, direcao)


@rpc("any_peer", "call_local", "reliable")
func pedir_granada(origem: Vector3, direcao: Vector3) -> void:
	_processar_granada(_remetente(), origem, direcao)


func _processar_granada(quem: Jogador, origem: Vector3, direcao: Vector3) -> void:
	if quem == null or quem.morto or not quem.heroi is Faisca or not origem.is_finite() or not direcao.is_finite():
		return
	if origem.distance_to(quem.global_position) > 6.0:
		return
	var id := quem.id()
	var agora := _relogio
	if agora - int(_ultima_granada.get(id, -100000)) < quem.heroi.recarga_2 * 900.0:
		return
	_ultima_granada[id] = agora
	_contador_granadas += 1
	_criar_granada.rpc("Granada%d" % _contador_granadas, id, origem, direcao.normalized() * Granada.VELOCIDADE)


@rpc("authority", "call_local", "reliable")
func _criar_granada(nome: String, dono: int, origem: Vector3, velocidade: Vector3) -> void:
	var g: Granada = (load(CENA_GRANADA) as PackedScene).instantiate()
	g.name = nome
	g.dono = dono
	g.velocidade = velocidade
	g.position = origem
	add_child(g)
	Sons.no_mapa(self, "bomba", origem)


func granada_de(id: int) -> Granada:
	for g in get_children():
		if g is Granada and g.dono == id and not g.is_queued_for_deletion():
			return g
	return null


# Esfaki Ador detona a própria bomba de longe.

func solicitar_detonar(quem: Jogador) -> void:
	if quem.bot:
		_processar_detonar(quem)
	else:
		pedir_detonar.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func pedir_detonar() -> void:
	_processar_detonar(_remetente())


func _processar_detonar(quem: Jogador) -> void:
	if quem == null or quem.morto or not quem.heroi is Faisca or quem.dancando:
		return
	var g := granada_de(quem.id())
	if g == null or g.explodiu:
		return
	g.explodiu = true
	explodir_granada(g)


## Só no host: dá dano em quem estiver no raio e não estiver atrás de parede.
func explodir_granada(g: Granada) -> void:
	var centro := g.global_position
	var espaco := get_world_3d().direct_space_state
	var esfera := SphereShape3D.new()
	esfera.radius = Granada.RAIO
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = esfera
	consulta.transform.origin = centro
	for r in espaco.intersect_shape(consulta, 64):
		var alvo := r.collider as Node3D
		if alvo == null or not alvo.has_method("receber_dano") or alvo.name == str(g.dono):
			continue
		var meio: Vector3 = alvo.ponto_perto(centro) if alvo is Construcao else alvo.global_position + Vector3.UP * (0.35 if alvo is MiniLazaro else 0.95)
		var linha := PhysicsRayQueryParameters3D.create(centro, meio)
		var barreira := espaco.intersect_ray(linha)
		if not barreira.is_empty() and barreira.collider != alvo and (barreira.collider is Construcao or not barreira.collider.has_method("receber_dano")):
			continue
		var perto := 1.0 - clampf((centro.distance_to(meio) - 1.0) / (Granada.RAIO - 1.0), 0.0, 1.0)
		var dano := roundi(lerpf(Granada.DANO_BORDA, Granada.DANO_CENTRO, perto))
		var quem := jogadores.get_node_or_null(str(g.dono)) as Jogador
		if aplicar_dano(g.dono, alvo, dano, meio + Vector3.UP * 0.5, false, "bomba de choque") and quem and not montado(alvo):
			_definir_marcas(quem, alvo, marcas_de(quem, alvo) + Granada.MARCAS)
	_mostrar_explosao.rpc(g.name, centro)


@rpc("authority", "call_local", "reliable")
func _mostrar_explosao(nome: String, centro: Vector3) -> void:
	var g := get_node_or_null(nome)
	if g:
		g.queue_free()
	Efeitos.explosao_eletrica(self, centro, Granada.RAIO)
	Sons.no_mapa(self, "explosao", centro)
	tremer_perto(centro, 16.0)


func _ip_local() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
	return "127.0.0.1"
