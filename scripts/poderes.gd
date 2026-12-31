class_name Poderes
extends Node
## Poderes que continuam agindo depois do golpe: queda de raio, esfera, contra-golpe, circuito e sombra.
## Um golpe os liga pelas chaves "queda", "esfera", "apara", "circuito", "sombra", "zona" e "gravidade_zero"
## de Heroi.dados_golpe. Aqui também ficam as curas e os reforços dos suportes.
## Como no Jogo, o host decide tudo e os outros PCs só mostram.

const ALCANCE_DO_CONTRA_GOLPE := 9.0

@onready var jogo: Jogo = get_parent()

var _quedas: Array[Dictionary] = []   # {autor, ponto, quando, dados}
var _esferas: Array[Dictionary] = []  # {autor, de, para, nasceu, proximo, dados}
var _aparando := {}                   # id -> {ate, dano, tontura}
var _circuitos := {}                  # id -> {restam, proximo, origem, giro, onde, ultimo, cortes, dados}


var _zonas: Array[Dictionary] = []    # {autor, ponto, ate, proximo, dados}
var _suspensoes: Array[Dictionary] = []  # {autor, ponto, sobe, desce, presos, dados}


func ao_golpear(quem: Jogador, golpe: Dictionary, olho: Vector3, direcao: Vector3) -> void:
	if golpe.has("queda"):
		var ponto := _ponto_mirado(quem, golpe, olho, direcao)
		_quedas.append({
			"autor": quem.id(), "ponto": ponto, "dados": golpe.queda,
			"quando": jogo.agora() + roundi(golpe.queda.espera * 1000.0)})
		_mostrar_aviso.rpc(ponto, golpe.queda.raio, golpe.queda.espera, golpe.queda.cor)
	if golpe.has("esfera"):
		var de := olho + direcao * 0.8 - Vector3.UP * 0.25
		var para: Vector3 = de + direcao * float(golpe.esfera.velocidade * golpe.esfera.tempo)
		var parede := jogo.primeiro_bloco(olho, para)
		if not parede.is_empty():
			para = parede.position + parede.normal * 0.5
		_esferas.append({
			"autor": quem.id(), "de": de, "para": para, "nasceu": jogo.agora(),
			"proximo": jogo.agora() + 200, "dados": golpe.esfera})
		_criar_esfera.rpc(de, para, golpe.esfera)
	if golpe.has("apara"):
		_aparando[quem.id()] = {
			"ate": jogo.agora() + roundi(golpe.apara.tempo * 1000.0), "dano": golpe.apara.dano, "tontura": golpe.apara.tontura}
	if golpe.has("circuito"):
		_circuitos[quem.id()] = {
			"restam": golpe.circuito.golpes, "proximo": jogo.agora(), "origem": quem.global_position, "giro": quem.rotation.y,
			"onde": quem.global_position, "ultimo": null, "cortes": {}, "dados": golpe.circuito}
	if golpe.has("sombra"):
		_atacar_das_sombras(quem, golpe.sombra)
	if golpe.has("zona"):
		var onde := quem.global_position if golpe.zona.nos_pes else _ponto_mirado(quem, golpe, olho, direcao)
		_zonas.append({
			"autor": quem.id(), "ponto": onde, "proximo": 0, "dados": golpe.zona,
			"ate": jogo.agora() + roundi(golpe.zona.tempo * 1000.0)})
		_mostrar_zona.rpc(onde, golpe.zona)
	if golpe.has("gravidade_zero"):
		var g: Dictionary = golpe.gravidade_zero
		var centro := _ponto_mirado(quem, golpe, olho, direcao)
		var sobe := jogo.agora() + roundi(g.espera * 1000.0)
		_suspensoes.append({
			"autor": quem.id(), "ponto": centro, "sobe": sobe, "desce": sobe + roundi(g.tempo * 1000.0),
			"presos": [], "dados": g})
		_mostrar_aviso.rpc(centro, g.raio, g.espera, g.cor)


## Só no host. O contra-golpe anula o que vem da frente e devolve a quem está perto.
func aparou(alvo: Jogador, quem: Jogador, arma: String) -> bool:
	var a: Dictionary = _aparando.get(alvo.id(), {})
	if a.is_empty() or jogo.agora() > a.ate or quem == null or arma in Jogo.RESPOSTAS:
		return false
	var ate := quem.global_position - alvo.global_position
	ate.y = 0.0
	if ate.length() > 0.8 and (-alvo.global_basis.z).dot(ate.normalized()) < 0.0:
		return false
	if alvo.tipo in ["boreal", "brasa"]:
		_aparando.erase(alvo.id())
	_mostrar_apara.rpc(alvo.id())
	if ate.length() < ALCANCE_DO_CONTRA_GOLPE:
		_devolver.call_deferred(alvo, quem, a)
	return true


func _devolver(de: Jogador, para: Jogador, a: Dictionary) -> void:
	if not is_instance_valid(de) or not is_instance_valid(para) or not para.is_inside_tree() or para.morto:
		return
	var ponto := para.global_position + Vector3.UP
	jogo.mostrar_raio(de.global_position + Vector3.UP, ponto, Mergold.SOM)
	if jogo.aplicar_dano(de.id(), para, a.dano, ponto, true, "contra-golpe"):
		para.deixar_lento(1.0, a.tontura)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	var agora := jogo.agora()
	for q: Dictionary in _quedas.duplicate():
		if agora >= q.quando:
			_quedas.erase(q)
			_cair(q)
	for e: Dictionary in _esferas.duplicate():
		_andar_esfera(e, agora)
	for id: int in _circuitos.keys():
		_seguir_circuito(id, agora)
	for z: Dictionary in _zonas.duplicate():
		_manter_zona(z, agora)
	for g: Dictionary in _suspensoes.duplicate():
		_suspender(g, agora)


func _autor(id: int) -> Jogador:
	return jogo.jogadores.get_node_or_null(str(id)) as Jogador


# ------------------------------------------------------- queda de raio

## Nos pés do adversário mirado ou onde a mira toca o chão.
func _ponto_mirado(quem: Jogador, golpe: Dictionary, olho: Vector3, direcao: Vector3) -> Vector3:
	var alvos := jogo.alvos_do_golpe(quem, olho, direcao, {"forma": "linha", "largura": 0.9, "alcance": golpe.alcance})
	var ponto := olho + direcao * float(golpe.alcance)
	if not alvos.is_empty():
		ponto = alvos[0].alvo.global_position + Vector3.UP * 0.3
	else:
		var parede := jogo.primeiro_bloco(olho, ponto)
		if not parede.is_empty():
			ponto = parede.position + parede.normal * 0.4
	var chao := jogo.primeiro_bloco(ponto, ponto + Vector3.DOWN * 20.0)
	return chao.position if not chao.is_empty() else ponto


func _cair(q: Dictionary) -> void:
	var autor := _autor(q.autor)
	_mostrar_queda.rpc(q.ponto, q.dados.raio, q.dados.cor, autor != null and autor.tipo == "nimbo")
	if autor == null:
		return
	for a in jogo.alvos_do_golpe(autor, q.ponto + Vector3.UP * 1.2, Vector3.FORWARD, {"forma": "area", "alcance": q.dados.raio}):
		if jogo.aplicar_dano(q.autor, a.alvo, q.dados.dano, a.ponto, true, q.dados.arma) and a.alvo is Jogador:
			a.alvo.deixar_lento(q.dados.lentidao, q.dados.tempo_lentidao)


@rpc("authority", "call_local", "reliable")
func _mostrar_aviso(ponto: Vector3, raio: float, tempo: float, cor: Color) -> void:
	Efeitos.aviso_no_chao(jogo, ponto, raio, tempo, cor)


@rpc("authority", "call_local", "reliable")
func _mostrar_queda(ponto: Vector3, raio: float, cor: Color, orbital: bool) -> void:
	if orbital:
		var impacto := preload("res://scripts/herois/efeitos_lendas.gd").new()
		var base := ponto + Vector3.UP * 0.09
		impacto.iniciar(cor, base)
		impacto.selo(base, raio, "nimbo")
		for i in 6:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0)
			impacto.faixa(base, base + Vector3.UP * 22, dir * 0.85, dir * 0.24)
		impacto.finalizar(jogo, 0.48, 1.12)
		Sons.no_mapa(jogo, "raio_forte", ponto, 2.0)
		return
	for i in 4:
		var topo := ponto + Vector3(randf_range(-2.0, 2.0), 16.0, randf_range(-2.0, 2.0))
		Efeitos.raio(jogo, topo, ponto + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), cor.lightened(0.15 * i), 0.09, 0.9)
	Efeitos.clarao(jogo, ponto + Vector3.UP * 0.4, raio, cor)
	Efeitos.onda_no_chao(jogo, ponto, raio, cor)
	jogo.tremer_perto(ponto, 12.0)
	Sons.no_mapa(jogo, "raio_forte", ponto, 2.0)


# -------------------------------------------------- esfera de tempestade

func _andar_esfera(e: Dictionary, agora: int) -> void:
	var idade: float = (agora - e.nasceu) / 1000.0
	var autor := _autor(e.autor)
	if autor == null or idade > e.dados.tempo:
		_esferas.erase(e)
		return
	if agora < e.proximo:
		return
	e.proximo = agora + roundi(e.dados.ritmo * 1000.0)
	var centro := EsferaRaio.lugar(e.de, e.para, e.dados.velocidade, idade)
	var alvos := jogo.alvos_do_golpe(autor, centro, Vector3.FORWARD, {"forma": "area", "alcance": e.dados.raio})
	for a in alvos.slice(0, 3):
		jogo.mostrar_raio(centro, a.ponto, e.dados.cor)
		if jogo.aplicar_dano(e.autor, a.alvo, e.dados.dano, a.ponto, false, e.dados.arma) and a.alvo is Jogador:
			a.alvo.deixar_lento(0.25, 0.6)


@rpc("authority", "call_local", "reliable")
func _criar_esfera(de: Vector3, para: Vector3, dados: Dictionary) -> void:
	var e := EsferaRaio.new()
	e.de = de
	e.para = para
	e.velocidade = dados.velocidade
	e.tempo = dados.tempo
	e.cor = dados.cor
	jogo.add_child(e)


# ------------------------------------------------------- contra-golpe

@rpc("authority", "call_local", "reliable")
func _mostrar_apara(id: int) -> void:
	var quem := _autor(id)
	if quem:
		var frente := quem.global_position + Vector3.UP * 1.2 - quem.global_basis.z * 0.7
		Efeitos.clarao(jogo, frente, 0.9, Mergold.SOM)
		Sons.no_mapa(jogo, "apara", frente)
		Efeitos.impacto(jogo, frente)


# ------------------------------------------------------- circuito

## Salta de adversário em adversário, corta cada um e volta para onde começou.
func _seguir_circuito(id: int, agora: int) -> void:
	var c: Dictionary = _circuitos[id]
	if agora < c.proximo:
		return
	var quem := _autor(id)
	if quem == null or quem.morto:
		_circuitos.erase(id)
		return
	c.proximo = agora + roundi(c.dados.ritmo * 1000.0)
	var a := _proximo_do_circuito(quem, c)
	if c.restam <= 0 or a.is_empty():
		_circuitos.erase(id)
		quem.protecao = maxf(quem.protecao, 0.3)
		saltar(quem, c.onde, c.origem, c.giro, Mergold.SOM)
		return
	c.restam -= 1
	var alvo: Node3D = a.alvo
	var vai: Vector3 = alvo.global_position - c.onde
	vai.y = 0.0
	vai = vai.normalized() if vai.length() > 0.1 else -quem.global_basis.z
	var destino := alvo.global_position + vai * 1.5
	if not jogo.linha_livre(alvo.global_position + Vector3.UP, destino + Vector3.UP, alvo):
		destino = alvo.global_position - vai * 1.3
	var olhar := alvo.global_position - destino  # sempre de frente para quem cortou
	quem.protecao = c.dados.ritmo + 0.15  # não pode ser atingido no meio do circuito
	saltar(quem, c.onde, destino + Vector3.UP * 0.05, atan2(-olhar.x, -olhar.z), Mergold.SOM)
	var dano: int = c.dados.repetido if c.ultimo == alvo else c.dados.dano
	c.onde = destino
	c.ultimo = alvo
	c.cortes[alvo] = c.cortes.get(alvo, 0) + 1
	jogo.aplicar_dano(id, alvo, dano, a.ponto, true, c.dados.arma)


## Prefere jogadores, depois quem levou menos cortes e, por fim, quem está mais perto.
func _proximo_do_circuito(quem: Jogador, c: Dictionary) -> Dictionary:
	var alvos := jogo.alvos_do_golpe(quem, c.onde + Vector3.UP * 1.4, Vector3.FORWARD, {"forma": "area", "alcance": c.dados.alcance})
	alvos = alvos.filter(func(a: Dictionary) -> bool:
		return not Jogo.montado(a.alvo) and a.alvo.global_position.distance_to(c.origem) < c.dados.alcance * 1.4)
	var melhor := {}
	var menor := INF
	for i in alvos.size():
		var alvo: Node3D = alvos[i].alvo
		var nota: float = (0.0 if alvo is Jogador else 1000.0) + c.cortes.get(alvo, 0) * 100.0 + (50.0 if alvo == c.ultimo else 0.0) + i
		if nota < menor:
			menor = nota
			melhor = alvos[i]
	return melhor


func saltar(quem: Jogador, de: Vector3, para: Vector3, giro: float, cor: Color) -> void:
	if quem.bot:
		quem.voltar_ao_mapa(para, giro)
	else:
		_ir_para.rpc_id(quem.id(), para, giro)
	_mostrar_salto.rpc(de, para, cor)


@rpc("authority", "call_local", "reliable")
func _ir_para(pos: Vector3, giro: float) -> void:
	var eu := _autor(multiplayer.get_unique_id())
	if eu:
		eu.voltar_ao_mapa(pos, giro)


@rpc("authority", "call_local", "reliable")
func _mostrar_salto(de: Vector3, para: Vector3, cor: Color) -> void:
	for alto: float in [0.6, 1.1, 1.6]:
		Efeitos.raio(jogo, de + Vector3.UP * alto, para + Vector3.UP * alto, cor, 0.05)
	Efeitos.onda_no_chao(jogo, para, 2.2, cor)
	Sons.no_mapa(jogo, "corte_forte", para)


# ------------------------------------------------------- sombra (Gel Azemn)

## Surge atrás do alvo e golpeia. Derrotar devolve parte da carga.
func _atacar_das_sombras(quem: Jogador, dados: Dictionary) -> void:
	var alvo := _autor(dados.alvo)
	if alvo == null or alvo == quem or alvo.morto or jogo.aliados(alvo, quem) \
			or alvo.global_position.distance_to(quem.global_position) > dados.alcance + 3.0:
		return
	var costas := alvo.global_basis.z
	var destino := alvo.global_position + costas * 1.4
	if not jogo.linha_livre(alvo.global_position + Vector3.UP, destino + costas * 0.4 + Vector3.UP, alvo):
		destino = alvo.global_position - costas * 1.4
	var olhar := alvo.global_position - destino
	saltar(quem, quem.global_position, destino + Vector3.UP * 0.05, atan2(-olhar.x, -olhar.z), Gel.LUZ)
	var dano: int = dados.execucao if alvo.vida < alvo.heroi.vida_maxima * 0.5 else dados.dano
	jogo.aplicar_dano(quem.id(), alvo, dano, alvo.global_position + Vector3.UP * 1.2, true, dados.arma)
	if alvo.morto:
		if quem.bot:
			quem.heroi.ganhar_carga(dados.carga)
		else:
			_devolver_carga.rpc_id(quem.id(), dados.carga)
	quem.ocultar(dados.oculta)


@rpc("authority", "call_local", "reliable")
func _devolver_carga(quanto: float) -> void:
	var eu := _autor(multiplayer.get_unique_id())
	if eu:
		eu.heroi.ganhar_carga(quanto)


# ------------------------------------------------------- volta do Lázaro

## Só no host: ele acabou de voltar da morte. Explode em volta e some.
func ressuscitar(quem: Jogador, dados: Dictionary) -> void:
	if not is_instance_valid(quem) or not quem.is_inside_tree():
		return
	var onde := quem.global_position
	_mostrar_volta.rpc(quem.id(), onde, dados.raio, dados.cor)
	var golpe := {"forma": "area", "alcance": dados.raio, "empurrao": dados.empurrao, "subida": dados.subida}
	for a in jogo.alvos_do_golpe(quem, onde + Vector3.UP * 1.2, Vector3.FORWARD, golpe):
		if jogo.aplicar_dano(quem.id(), a.alvo, dados.dano, a.ponto, true, dados.arma) and a.alvo is Jogador and not a.alvo.morto:
			jogo.mover_atingido(quem, a.alvo, golpe, Vector3.FORWARD)
	quem.ocultar(dados.oculta)


@rpc("authority", "call_local", "reliable")
func _mostrar_volta(id: int, onde: Vector3, raio: float, cor: Color) -> void:
	var quem := _autor(id)
	if quem == null:
		return
	jogo.hud.anunciar_abate(quem.nome_exibido(), "a morte", "levanta-te", quem.time)
	quem.corpo.golpear("voltar", 0.8)
	if quem.is_multiplayer_authority():
		quem.heroi.carga = 0.0
		quem.rede_carregada = false
	Efeitos.clarao(jogo, onde + Vector3.UP, raio, cor)
	Efeitos.onda_no_chao(jogo, onde, raio, cor)
	Efeitos.onda_no_chao(jogo, onde, raio * 0.6, Color.WHITE)
	for i in 6:
		var ang := i * TAU / 6.0
		Efeitos.raio(jogo, onde + Vector3.UP * 7.0, onde + Vector3(cos(ang), 0.05, sin(ang)) * raio * 0.5, cor, 0.05)
	Sons.no_mapa(jogo, "explosao", onde, 1.0, 1.15)
	Sons.no_mapa(jogo, "renascer", onde, 4.0)
	jogo.tremer_perto(onde, 14.0)


# ------------------------------------------------------- suportes

## Só no host: a parte de um golpe que ajuda o time.
func apoiar(quem: Jogador, golpe: Dictionary, aliado: Jogador) -> void:
	if golpe.has("cura_aliado") and aliado and jogo.linha_livre(quem.camera.global_position, aliado.global_position + Vector3.UP):
		curar(quem, aliado, golpe.cura_aliado)
	if golpe.has("puxa_aliado") and aliado:
		var volta := quem.global_position - aliado.global_position
		var destino := quem.global_position - Vector3(volta.x, 0, volta.z).normalized() * 1.3 + Vector3.UP * 0.2
		aliado.dar_escudo(golpe.puxa_aliado, 3.0)
		if aliado.bot:
			aliado.arrastar(destino)
		else:
			jogo.arrastar_eu.rpc_id(aliado.id(), destino)
	if golpe.has("veu"):
		var coberto := aliado if aliado else quem
		coberto.ocultar(golpe.veu.oculta)
		coberto.dar_escudo(golpe.veu.escudo, golpe.veu.oculta + 1.0)
		_mostrar_veu.rpc(coberto.global_position)
	if golpe.has("fortalece"):
		_fortalecer(quem, aliado, golpe.fortalece)
	if not (golpe.has("cura_area") or golpe.has("apoio")):
		return
	for j: Jogador in jogo.jogadores.get_children():
		var raio: float = golpe.apoio.raio if golpe.has("apoio") else golpe.get("raio_cura", golpe.alcance)
		if j.morto or j != quem and not jogo.aliados(j, quem) or j.global_position.distance_to(quem.global_position) > raio:
			continue
		if golpe.has("cura_area"):
			curar(quem, j, golpe.cura_area)
		if golpe.get("limpa", false):
			j.lentidao = 0.0
			j.limpar_estados()
		if golpe.has("apoio"):
			for qual: StringName in [&"embalo", &"furia"]:
				if golpe.apoio.has(qual):
					j.dar_estado(qual, golpe.apoio[qual], golpe.apoio.tempo)


## Só no host. `custo` é a vida que quem usou doa: ela nunca o derrota. (Khirgakk e Alwin)
func _fortalecer(quem: Jogador, aliado: Jogador, dados: Dictionary) -> void:
	var d: Dictionary = dados.aliado if aliado else dados.eu
	var quem_recebe := aliado if aliado else quem
	if d.has("custo"):
		quem.vida = maxi(quem.vida - int(d.custo), mini(quem.vida, 1))
	if d.get("limpa", false):
		quem_recebe.lentidao = 0.0
		quem_recebe.limpar_prisoes()
	if d.has("escudo"):
		quem_recebe.dar_escudo(d.escudo, d.tempo)
	for qual: StringName in [&"embalo", &"furia"]:
		if d.has(qual):
			quem_recebe.dar_estado(qual, d[qual], d.tempo)


@rpc("authority", "call_local", "reliable")
func _mostrar_veu(ponto: Vector3) -> void:
	Efeitos.clarao(jogo, ponto + Vector3.UP, 1.3, Taehl.OCULTO)


## Só no host: devolve vida. Curar outra pessoa carrega a ultimate de quem curou.
func curar(quem: Jogador, alvo: Jogador, quanto: int) -> void:
	if alvo == null or alvo.morto:
		return
	var antes := alvo.vida
	alvo.curar(quanto)
	var ganho := alvo.vida - antes
	if ganho <= 0 or alvo == quem:
		return
	quem.heroi.ao_curar_aliado(ganho)
	if quem.bot:
		quem.heroi.ao_causar_dano(ganho)
	else:
		_confirmar_cura.rpc_id(quem.id(), ganho, alvo.global_position + Vector3.UP * 1.5)


@rpc("authority", "call_local", "reliable")
func _confirmar_cura(quanto: int, ponto: Vector3) -> void:
	var eu := _autor(multiplayer.get_unique_id())
	if eu:
		eu.heroi.ao_causar_dano(quanto)
	Efeitos.numero_de_dano(jogo, ponto, quanto, false, Color("7dff9a"))


# ------------------------------------------------------- zonas no chão

## Só no host: dentro do Ritual do Pryzma a vida do time não passa de 1 para baixo.
func no_ritual(j: Jogador) -> bool:
	return _zonas.any(func(z: Dictionary) -> bool: return z.dados.tipo == "ritual" and _na_zona(z, j) and _do_autor(z, j))


func _na_zona(z: Dictionary, j: Jogador) -> bool:
	var d: Vector3 = j.global_position - z.ponto
	return Vector2(d.x, d.z).length() < z.dados.raio and d.y > -1.5 and d.y < 6.0


func _do_autor(z: Dictionary, j: Jogador) -> bool:
	var autor := _autor(z.autor)
	return autor != null and (autor == j or jogo.aliados(autor, j))


func _manter_zona(z: Dictionary, agora: int) -> void:
	var autor := _autor(z.autor)
	if autor == null or agora > z.ate:
		_zonas.erase(z)
		return
	if agora < z.proximo:
		return
	z.proximo = agora + 250
	for j: Jogador in jogo.jogadores.get_children():
		if j.morto or not _na_zona(z, j):
			continue
		if _do_autor(z, j):
			if z.dados.tipo == "ritual":
				curar(autor, j, z.dados.cura)
			elif z.dados.tipo == "sagrado":
				if j.escudo <= z.dados.escudo:
					j.dar_escudo(mini(j.escudo + z.dados.ritmo, z.dados.escudo), 2.0)
			else:
				j.dar_estado(&"gravidade", z.dados.gravidade, 0.4)
		elif z.dados.has("lentidao"):
			j.deixar_lento(z.dados.lentidao, 0.4)


@rpc("authority", "call_local", "reliable")
func _mostrar_zona(ponto: Vector3, dados: Dictionary) -> void:
	var z := Zona.new()
	z.raio = dados.raio
	z.tempo = dados.tempo
	z.cor = dados.cor
	z.cristais = dados.tipo == "ritual"
	z.position = ponto
	jogo.add_child(z)


# ------------------------------------------------------- gravidade zero (Sillus)

## Todos os adversários da área sobem juntos e, no fim, despencam.
func _suspender(g: Dictionary, agora: int) -> void:
	var autor := _autor(g.autor)
	if autor == null:
		_suspensoes.erase(g)
		return
	if g.presos.is_empty():
		if agora < g.sobe:
			return
		_mostrar_subida.rpc(g.ponto, g.dados.raio, g.dados.cor)
		for a in jogo.alvos_do_golpe(autor, g.ponto + Vector3.UP * 1.2, Vector3.FORWARD, {"forma": "area", "alcance": g.dados.raio}):
			if jogo.aplicar_dano(g.autor, a.alvo, g.dados.dano, a.ponto, false, g.dados.arma) and a.alvo is Jogador and not a.alvo.morto:
				a.alvo.dar_estado(&"gravidade", -1.0, g.dados.tempo)
				g.presos.append(a.alvo)
		if g.presos.is_empty():
			_suspensoes.erase(g)
		return
	if agora < g.desce + 250:  # tempo de chegar ao chão
		return
	_suspensoes.erase(g)
	for j: Variant in g.presos:
		if is_instance_valid(j) and j.is_inside_tree() and not j.morto:
			_mostrar_baque.rpc(j.global_position, g.dados.cor)
			if jogo.aplicar_dano(g.autor, j, g.dados.queda, j.global_position + Vector3.UP, true, g.dados.arma):
				j.deixar_lento(0.5, 1.0)


@rpc("authority", "call_local", "reliable")
func _mostrar_subida(ponto: Vector3, raio: float, cor: Color) -> void:
	Efeitos.onda_no_chao(jogo, ponto, raio, cor)
	Efeitos.pedras_flutuando(jogo, ponto, raio, 18, cor)
	jogo.tremer_perto(ponto, 16.0)


@rpc("authority", "call_local", "reliable")
func _mostrar_baque(ponto: Vector3, cor: Color) -> void:
	Efeitos.pedras(jogo, ponto + Vector3.UP * 0.2, 2.2, 8)
	Efeitos.onda_no_chao(jogo, ponto, 2.4, cor)
	jogo.tremer_perto(ponto, 10.0)
	Sons.no_mapa(jogo, "baque", ponto, 2.0)
