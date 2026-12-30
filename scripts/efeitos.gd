class_name Efeitos
extends RefCounted
## Efeitos visuais simples criados por código.


static var _bolinhas: Dictionary[Color, SphereMesh] = {}


static func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	return m


## Material que brilha por conta própria.
static func brilho(cor: Color) -> StandardMaterial3D:
	return _material(cor)


static func tiro(pai: Node3D, inicio: Vector3, fim: Vector3, acertou: bool, eletrico := false) -> void:
	_bolinha(pai, inicio, 0.07, Color("a8ecff") if eletrico else Color("ffe9a8"), 0.05)
	if acertou:
		_bolinha(pai, fim, 0.06, Color("ffb347"), 0.18)
	var distancia := inicio.distance_to(fim)
	if distancia < 1.0:
		return
	var traco := MeshInstance3D.new()
	var malha := BoxMesh.new()
	var grossura := 0.035 if eletrico else 0.02
	malha.size = Vector3(grossura, grossura, distancia)
	var mat := _material(Color(0.4, 0.85, 1.0, 0.9) if eletrico else Color(1.0, 0.85, 0.5, 0.7))
	malha.material = mat
	traco.mesh = malha
	traco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(traco)
	var direcao := (fim - inicio) / distancia
	var cima := Vector3.RIGHT if absf(direcao.y) > 0.99 else Vector3.UP
	traco.look_at_from_position((inicio + fim) / 2.0, fim, cima)
	var t := traco.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.08)
	t.tween_callback(traco.queue_free)


static func _bolinha(pai: Node3D, pos: Vector3, raio: float, cor: Color, duracao: float) -> void:
	var b := MeshInstance3D.new()
	# Cor e geometria são compartilhadas. Só a escala muda por instância.
	if not _bolinhas.has(cor):
		var malha := SphereMesh.new()
		malha.radius = 1.0
		malha.height = 2.0
		malha.radial_segments = 8
		malha.rings = 4
		malha.material = _material(cor)
		_bolinhas[cor] = malha
	b.mesh = _bolinhas[cor]
	b.scale = Vector3.ONE * raio
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(b)
	b.global_position = pos
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector3.ONE * (raio * 0.05), duracao)
	t.tween_callback(b.queue_free)


static func numero_de_dano(pai: Node3D, pos: Vector3, dano: int, critico: bool, cor := Color.WHITE) -> void:
	var n := Label3D.new()
	n.text = str(dano) if cor == Color.WHITE else "+%d" % dano
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	n.fixed_size = true
	n.pixel_size = 0.0011
	n.font_size = 44 if critico else 32
	n.outline_size = 10
	n.modulate = Color("ff5a4d") if critico else cor
	pai.add_child(n)
	n.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0.25, randf_range(-0.25, 0.25))
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "position:y", n.position.y + 0.8, 0.6)
	t.tween_property(n, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	t.tween_property(n, "outline_modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(n.queue_free)


static func faisca(pai: Node3D, pos: Vector3, raio := 0.09) -> void:
	_bolinha(pai, pos, raio, Color("7fe3ff"), 0.35)


## Faíscas do golpe corpo a corpo.
static func impacto(pai: Node3D, pos: Vector3) -> void:
	_bolinha(pai, pos, 0.2, Color("d6f7ff"), 0.12)
	for i in 10:
		var b := pos + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.15, 0.5)
		_bolinha(pai, b, randf_range(0.02, 0.05), Color("7fe3ff") if i % 2 else Color("ffd166"), randf_range(0.15, 0.35))


static func explosao_eletrica(pai: Node3D, centro: Vector3, raio: float) -> void:
	var raiz := Node3D.new()
	pai.add_child(raiz)
	raiz.global_position = centro

	var luz := OmniLight3D.new()
	luz.light_color = Color("6fd8ff")
	luz.light_energy = 5.0
	luz.omni_range = raio * 2.0
	raiz.add_child(luz)

	var onda := MeshInstance3D.new()
	var malha := SphereMesh.new()
	malha.radial_segments = 24
	malha.rings = 12
	malha.radius = raio
	malha.height = raio * 2.0
	var mat := _material(Color(0.35, 0.8, 1.0, 0.35))
	malha.material = mat
	onda.mesh = malha
	onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	onda.scale = Vector3.ONE * 0.15
	raiz.add_child(onda)

	# Raios em zigue-zague saindo do centro.
	var raios := MeshInstance3D.new()
	var linhas := ImmediateMesh.new()
	var mat_raio := _material(Color("d6f7ff"))
	mat_raio.cull_mode = BaseMaterial3D.CULL_DISABLED
	linhas.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat_raio)
	for i in 16:
		var direcao := Vector3(randf_range(-1, 1), randf_range(-0.2, 1), randf_range(-1, 1)).normalized()
		var p := Vector3.ZERO
		for s in 6:
			var q := direcao * raio * 0.95 * (s + 1) / 6.0
			q += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.28
			var l := Vector3(0, 0.035 * (1.0 - s / 7.0), 0)
			for v: Vector3 in [p - l, p + l, q + l, p - l, q + l, q - l]:
				linhas.surface_add_vertex(v)
			p = q
	linhas.surface_end()
	raios.mesh = linhas
	raios.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(raios)

	var t := raiz.create_tween().set_parallel()
	t.tween_property(onda, "scale", Vector3.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	t.tween_property(mat_raio, "albedo_color:a", 0.0, 0.35)
	t.tween_property(luz, "light_energy", 0.0, 0.45)
	t.chain().tween_callback(raiz.queue_free)


## Raio em zigue-zague entre dois pontos.
static func raio(pai: Node3D, de: Vector3, ate: Vector3, cor := Color("a8ecff"), grossura := 0.025, desvio := 0.2) -> void:
	var peca := MeshInstance3D.new()
	var malha := ImmediateMesh.new()
	var mat := _material(cor)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	var p := Vector3.ZERO
	for s in 7:
		var q := (ate - de) * (s + 1) / 7.0
		if s < 6:
			q += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * desvio
		for l: Vector3 in [Vector3(0, grossura, 0), Vector3(grossura, 0, 0)]:
			for v: Vector3 in [p - l, p + l, q + l, p - l, q + l, q - l]:
				malha.surface_add_vertex(v)
		p = q
	malha.surface_end()
	peca.mesh = malha
	peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(peca)
	peca.global_position = de
	var t := peca.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	t.tween_callback(peca.queue_free)


## Anel que se abre no chão até o alcance da habilidade.
static func onda_no_chao(pai: Node3D, centro: Vector3, alcance: float, cor: Color) -> void:
	var anel := MeshInstance3D.new()
	var rosca := TorusMesh.new()
	rosca.inner_radius = 0.9
	rosca.outer_radius = 1.0
	rosca.rings = 48
	rosca.ring_segments = 6
	var mat := _material(Color(cor, 0.9))
	rosca.material = mat
	anel.mesh = rosca
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(anel)
	anel.global_position = centro + Vector3.UP * 0.1
	anel.scale = Vector3(0.4, 1.0, 0.4)
	var t := anel.create_tween().set_parallel()
	t.tween_property(anel, "scale", Vector3(alcance, 2.0, alcance), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(anel.queue_free)


## Nuvens que se abrem a partir do centro e somem subindo.
static func vapor(pai: Node3D, centro: Vector3, alcance: float, quantas: int) -> void:
	for i in quantas:
		var nuvem := MeshInstance3D.new()
		var malha := SphereMesh.new()
		malha.radius = randf_range(0.25, 0.5)
		malha.height = malha.radius * 2.0
		malha.radial_segments = 18
		malha.rings = 9
		var mat := _material(Color(0.93, 0.93, 0.9, 0.4))
		malha.material = mat
		nuvem.mesh = malha
		nuvem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(nuvem)
		var ang := i * TAU / quantas + randf() * 0.4
		var para := Vector3(cos(ang), 0, sin(ang))
		nuvem.global_position = centro + para * 0.6 + Vector3.UP * randf_range(0.0, 0.6)
		nuvem.scale = Vector3.ONE * 0.5
		var dura := randf_range(0.6, 1.1)
		var t := nuvem.create_tween().set_parallel()
		t.tween_property(nuvem, "global_position", centro + para * alcance * randf_range(0.5, 1.0) + Vector3.UP * randf_range(0.4, 1.8), dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(nuvem, "scale", Vector3.ONE * 1.6, dura)
		t.tween_property(mat, "albedo_color:a", 0.0, dura)
		t.chain().tween_callback(nuvem.queue_free)


## Bola de luz que cresce e some.
static func clarao(pai: Node3D, centro: Vector3, alcance: float, cor: Color) -> void:
	var bola := MeshInstance3D.new()
	var malha := SphereMesh.new()
	malha.radial_segments = 24
	malha.rings = 12
	var mat := _material(Color(cor, 0.5))
	malha.material = mat
	malha.radius = 1.0
	malha.height = 2.0
	bola.mesh = malha
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(bola)
	bola.global_position = centro
	bola.scale = Vector3.ONE * 0.3
	var t := bola.create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector3.ONE * alcance, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	t.chain().tween_callback(bola.queue_free)


## Lascas de pedra que voam e caem.
static func pedras(pai: Node3D, centro: Vector3, alcance: float, quantas: int, cor := Color("7d8288")) -> void:
	for i in quantas:
		var p := MeshInstance3D.new()
		var malha := BoxMesh.new()
		malha.size = Vector3(randf_range(0.12, 0.3), randf_range(0.12, 0.3), randf_range(0.12, 0.3))
		var m := StandardMaterial3D.new()
		m.albedo_color = cor.darkened(randf_range(0.0, 0.3))
		m.roughness = 0.9
		malha.material = m
		p.mesh = malha
		pai.add_child(p)
		p.global_position = centro
		var ang := randf() * TAU
		var fim := centro + Vector3(cos(ang), 0, sin(ang)) * alcance * randf_range(0.5, 1.0)
		var dura := randf_range(0.4, 0.65)
		var t := p.create_tween().set_parallel()
		t.tween_property(p, "global_position:x", fim.x, dura)
		t.tween_property(p, "global_position:z", fim.z, dura)
		t.tween_property(p, "rotation", Vector3(randf(), randf(), randf()) * 9.0, dura)
		t.tween_property(p, "global_position:y", centro.y + randf_range(0.5, 1.2), dura * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(p, "global_position:y", centro.y - 1.2, dura * 0.6).set_delay(dura * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.chain().tween_property(p, "scale", Vector3.ONE * 0.05, 0.15)
		t.chain().tween_callback(p.queue_free)


## Pedras que se soltam do chão e sobem girando.
static func pedras_flutuando(pai: Node3D, centro: Vector3, raio_max: float, quantas: int, cor: Color) -> void:
	for i in quantas:
		var p := _rocha(pai, Vector3.ONE * randf_range(0.1, 0.28), Color("8a8f94") if i % 3 else cor)
		var ang := randf() * TAU
		p.global_position = centro + Vector3(cos(ang), 0, sin(ang)) * sqrt(randf()) * raio_max
		var dura := randf_range(1.6, 2.3)
		var t := p.create_tween().set_parallel()
		t.tween_property(p, "position:y", p.position.y + randf_range(1.5, 4.0), dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(p, "rotation", Vector3(randf(), randf(), randf()) * 6.0, dura)
		t.chain().tween_property(p, "position:y", p.position.y - 0.4, 0.2)
		t.chain().tween_callback(p.queue_free)


## Resolve os símbolos e a fonte alternativa antes do primeiro combate.
static func preparar_notas(pai: Node) -> void:
	var amostra := Label3D.new()
	amostra.text = "♪♫"
	amostra.font_size = 96
	amostra.outline_size = 14
	amostra.visible = false
	pai.add_child(amostra)
	pai.get_tree().process_frame.connect(amostra.queue_free, CONNECT_ONE_SHOT)


## Notas musicais que sobem em volta de um ponto.
static func notas(pai: Node3D, centro: Vector3, raio_max: float, quantas: int, cor: Color) -> void:
	for i in quantas:
		var n := Label3D.new()
		n.text = ["\u266a", "\u266b"][i % 2]
		n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		n.font_size = 96
		n.pixel_size = 0.006
		n.outline_size = 14
		n.modulate = cor.lightened(randf_range(0.0, 0.4))
		pai.add_child(n)
		var ang := i * TAU / quantas + randf() * 0.6
		n.global_position = centro + Vector3(cos(ang), randf_range(0.2, 0.8), sin(ang)) * Vector3(0.6, 1, 0.6)
		var dura := randf_range(0.6, 0.9)
		var t := n.create_tween().set_parallel()
		t.tween_property(n, "global_position", centro + Vector3(cos(ang) * raio_max, randf_range(1.4, 2.6), sin(ang) * raio_max), dura).set_ease(Tween.EASE_OUT)
		t.tween_property(n, "modulate:a", 0.0, dura).set_ease(Tween.EASE_IN)
		t.tween_property(n, "outline_modulate:a", 0.0, dura).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(n.queue_free)


## Pontas de pedra que brotam em sequência ao longo de uma linha no chão.
static func rachadura(pai: Node3D, de: Vector3, direcao: Vector3, alcance: float) -> void:
	var frente := Vector3(direcao.x, 0, direcao.z).normalized()
	var n := roundi(alcance / 0.8)
	for i in n:
		var p := MeshInstance3D.new()
		var malha := CylinderMesh.new()
		malha.top_radius = 0.03
		malha.bottom_radius = randf_range(0.28, 0.42)
		malha.height = randf_range(0.9, 1.5)
		malha.radial_segments = 6
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("6f757c").lightened(randf_range(0.0, 0.2))
		m.roughness = 0.9
		malha.material = m
		p.mesh = malha
		pai.add_child(p)
		var lado := frente.cross(Vector3.UP) * randf_range(-0.45, 0.45)
		var chao := de + frente * (0.9 + i * 0.8) + lado
		p.global_position = chao - Vector3.UP * malha.height
		p.rotation = Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
		var t := p.create_tween()
		t.tween_interval(i * 0.018)
		t.tween_property(p, "global_position:y", chao.y + malha.height * 0.35, 0.08)
		t.tween_interval(0.35)
		t.tween_property(p, "global_position:y", chao.y - malha.height, 0.3)
		t.tween_callback(p.queue_free)


static func _rocha(pai: Node3D, tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.darkened(randf_range(0.0, 0.25))
	m.roughness = 0.9
	malha.material = m
	p.mesh = malha
	pai.add_child(p)
	return p


## Pedra atirada pelo gnomo.
static func pedrada(pai: Node3D, de: Vector3, ate: Vector3) -> void:
	var p := _rocha(pai, Vector3(0.17, 0.15, 0.18), Color("9aa0a5"))
	p.global_position = de
	var dura := maxf(de.distance_to(ate) / 55.0, 0.04)
	var t := p.create_tween().set_parallel()
	t.tween_property(p, "global_position", ate, dura)
	t.tween_property(p, "rotation", Vector3(9, 7, 5), dura)
	t.chain().tween_callback(func() -> void:
		pedras(pai, ate, 0.8, 5)
		p.queue_free())


## Círculo no chão que avisa onde algo vai cair daqui a `tempo` segundos.
static func aviso_no_chao(pai: Node3D, ponto: Vector3, raio: float, tempo: float, cor: Color) -> void:
	var aviso := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = raio
	disco.bottom_radius = raio
	disco.height = 0.03
	var mat := _material(Color(cor, 0.12))
	disco.material = mat
	aviso.mesh = disco
	aviso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(aviso)
	aviso.global_position = ponto + Vector3.UP * 0.06
	var borda := MeshInstance3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = raio - 0.09
	anel.outer_radius = raio
	anel.material = _material(Color(cor, 0.95))
	borda.mesh = anel
	borda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aviso.add_child(borda)
	var t := aviso.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.45, tempo)
	t.tween_callback(aviso.queue_free)


## Meia-lua plana, com a frente em -Z.
static func _meia_lua(alcance: float, abertura: float, cor: Color) -> MeshInstance3D:
	var malha := ImmediateMesh.new()
	var mat := _material(cor)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
	for i in 17:
		var k := i / 16.0
		var ang := lerpf(-abertura, abertura, k)
		var para := Vector3(sin(ang), 0, -cos(ang))
		malha.surface_add_vertex(para * alcance)
		malha.surface_add_vertex(para * alcance * (1.0 - 0.32 * sin(k * PI)))
	malha.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Rastro de um corte de espada à frente.
static func corte(pai: Node3D, centro: Vector3, giro: float, alcance: float, cor: Color, da_direita: bool) -> void:
	var lua := _meia_lua(alcance * 0.85, 1.25, Color(cor, 0.75))
	pai.add_child(lua)
	var s := 1.0 if da_direita else -1.0
	lua.global_position = centro
	lua.rotation = Vector3(0, giro - 0.5 * s, 0.3 * s)
	var t := lua.create_tween().set_parallel()
	t.tween_property(lua, "rotation:y", giro + 0.4 * s, 0.14)
	t.tween_property((lua.mesh as ImmediateMesh).surface_get_material(0), "albedo_color:a", 0.0, 0.2)
	t.chain().tween_callback(lua.queue_free)


## Meia-lua que avança em linha reta.
static func onda_cortante(pai: Node3D, de: Vector3, giro: float, alcance: float, cor: Color, atraso := 0.0) -> void:
	var lua := _meia_lua(1.5, 1.0, Color(cor, 0.85))
	pai.add_child(lua)
	lua.global_position = de
	lua.rotation.y = giro
	lua.visible = atraso <= 0.0
	var fim := de + Vector3(-sin(giro), 0, -cos(giro)) * maxf(alcance - 1.5, 0.5)
	var dura := maxf(alcance / 34.0, 0.18)
	var t := lua.create_tween()
	t.tween_interval(maxf(atraso, 0.001))
	t.tween_callback(lua.show)
	t.tween_property(lua, "global_position", fim, dura)
	t.parallel().tween_property((lua.mesh as ImmediateMesh).surface_get_material(0), "albedo_color:a", 0.0, dura).set_ease(Tween.EASE_IN)
	t.tween_callback(lua.queue_free)


## Círculo de aviso no chão e, depois de `tempo`, um meteoro de cristal.
static func meteoro(pai: Node3D, ponto: Vector3, raio: float, tempo: float) -> void:
	var cor := Color("5dffb0")
	var raiz := Node3D.new()
	pai.add_child(raiz)
	raiz.global_position = ponto
	aviso_no_chao(pai, ponto, raio, tempo, cor)
	var pedra := Node3D.new()
	raiz.add_child(pedra)
	for i in 4:
		var r := _rocha(pedra, Vector3.ONE * raio * randf_range(0.5, 0.75), Color("7d8288"))
		r.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * raio * 0.2
		r.rotation = Vector3(randf(), randf(), randf()) * TAU
	for i in 5:
		var c := MeshInstance3D.new()
		var ponta := CylinderMesh.new()
		ponta.top_radius = 0.0
		ponta.bottom_radius = raio * 0.13
		ponta.height = raio * 0.75
		ponta.radial_segments = 6
		ponta.material = _material(cor)
		c.mesh = ponta
		var para := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		c.quaternion = Quaternion(Vector3.UP, para)
		c.position = para * raio * 0.45
		pedra.add_child(c)
	pedra.position = Vector3(4.0, 17.0, 3.0)
	var t := raiz.create_tween().set_parallel()
	t.tween_property(pedra, "position", Vector3.UP * raio * 0.2, tempo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(pedra, "rotation", Vector3(5, 3, 4), tempo)
	t.chain().tween_callback(func() -> void:
		pedras(pai, ponto + Vector3.UP * 0.4, raio * 1.4, roundi(raio * 5.0))
		clarao(pai, ponto + Vector3.UP * 0.3, raio, cor)
		onda_no_chao(pai, ponto, raio, cor)
		if pai is Jogo:
			(pai as Jogo).tremer_perto(ponto, raio * 5.0)
		raiz.queue_free())


## Pedras que saem do chão e se juntam no formato de um golem.
static func montar_golem(pai: Node3D, centro: Vector3, tempo: float) -> void:
	onda_no_chao(pai, centro, 3.5, Color("5dffb0"))
	for i in 26:
		var p := _rocha(pai, Vector3(randf_range(0.2, 0.42), randf_range(0.2, 0.36), randf_range(0.2, 0.42)), Color("8a8f94"))
		var ang := randf() * TAU
		p.global_position = centro + Vector3(cos(ang), -0.1, sin(ang)) * Vector3(1, 0, 1) * randf_range(2.0, 4.0) - Vector3.UP * 0.4
		var alto := 0.2 + 1.7 * i / 25.0
		var ang_fim := i * 2.4
		var fim := centro + Vector3(cos(ang_fim) * 0.62, alto, sin(ang_fim) * 0.62)
		var espera := tempo * 0.65 * i / 25.0
		var t := p.create_tween()
		t.tween_interval(espera)
		t.tween_property(p, "global_position:y", centro.y + 0.6 + alto, tempo * 0.12).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "global_position", fim, tempo * 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(maxf(tempo * 0.68 - espera, 0.0))
		t.tween_callback(p.queue_free)


## Rebites disparados em leque curto.
static func rebites(pai: Node3D, de: Vector3, ate: Vector3) -> void:
	for i in 4:
		var desvio := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.45
		tiro(pai, de, ate + desvio, true)
