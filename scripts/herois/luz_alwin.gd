extends RefCounted
## Peças persistentes pertencem ao jogador e são reutilizadas durante o canal.
var _elos: Array[MeshInstance3D] = []
var _bola: MeshInstance3D
var _alvo: MeshInstance3D
var _sol: MeshInstance3D
const Sifao := preload("res://scripts/herois/sifao.gd")
var _sifao: Sifao


func _peca(pai: Node3D, malha: Mesh, cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.material_override = Efeitos.brilho(cor)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m


func _bola_de(pai: Node3D, cor: Color, diametro: float) -> MeshInstance3D:
	var malha := SphereMesh.new()
	malha.radial_segments = 16
	malha.rings = 8
	var bola := _peca(pai, malha, cor)
	bola.scale = Vector3.ONE * diametro
	return bola


func _anel(pai: Node3D, cor: Color, raio: float) -> MeshInstance3D:
	var aro := TorusMesh.new()
	aro.inner_radius = raio * 0.955
	aro.outer_radius = raio
	aro.rings = 40
	aro.ring_segments = 6
	return _peca(pai, aro, cor)


func _mao(j: Jogador) -> Vector3:
	if j.local() and j.arma.visible:
		return j.mao_d.get_node("Luva").emissao.global_position
	return j.camera.to_global(Vector3(0.22, -0.21, -0.55))


func elos(j: Jogador, aliados: Array[Jogador], cor: Color, selecionando: bool) -> void:
	while _elos.size() < aliados.size():
		_elos.append(_peca(j, BoxMesh.new(), cor))
	while _elos.size() > aliados.size():
		_elos.pop_back().queue_free()
	for i in aliados.size():
		var de: Vector3 = j.mao_e.get_node("Luva").emissao.global_position if j.local() else j.global_position + Vector3.UP
		var ate := aliados[i].global_position + Vector3.UP
		var fio := _elos[i]
		fio.material_override.albedo_color = Color(cor, 0.55 if selecionando else 0.92)
		var d := ate - de
		var espessura := 0.012 if selecionando else 0.028
		var eixo := Vector3.RIGHT if absf(d.normalized().y) > 0.98 else Vector3.UP
		if d.length_squared() > 0.001:
			fio.global_transform = Transform3D(Basis.looking_at(d, eixo).scaled_local(Vector3(espessura, espessura, d.length())), de.lerp(ate, 0.5))


func limpar_elos() -> void:
	for fio in _elos:
		if is_instance_valid(fio):
			fio.queue_free()
	_elos.clear()


func fluxo(j: Jogador, destino: Vector3, cor: Color, cura: bool, feixe := false) -> void:
	var mao := _mao(j)
	if cura and j.local() and j.arma.visible:
		mao = j.mao_e.get_node("Luva").emissao.global_position
	var jogo := j._jogo
	var fluxo_fx := preload("res://scripts/herois/efeitos_lendas.gd").new()
	fluxo_fx.iniciar(cor, mao)
	var curva := Vector3.ZERO if feixe else Vector3.UP * (0.28 if cura else -0.19)
	fluxo_fx.fio_curvo(mao, destino, Vector3.UP, curva, 0.092 if feixe else 0.058)
	fluxo_fx.fio_curvo(mao, destino, j.global_basis.x, curva, 0.043)
	var emissor: Node3D
	if j.local() and j.arma.visible:
		emissor = (j.mao_e if cura else j.mao_d).get_node("Luva").emissao
	fluxo_fx.finalizar(jogo, 0.23 if feixe else (0.46 if cura else 0.24), 1.0, 0.0, emissor, destino)


func orbe(j: Jogador, carga: float, cor: Color, eclipse := false) -> void:
	if not is_instance_valid(_bola):
		_bola = _bola_de(j.arma if j.arma and j.arma.get_parent() != j.camera else j.camera, cor, 0.1)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://materiais/eclipse.gdshader")
		mat.set_shader_parameter("tinta", cor)
		_bola.material_override = mat
		_bola.position = Vector3(0.23, -0.21, -0.68)
		_anel(_bola, Color("ffdfac"), 0.63).rotation.z = 0.6
		_bola_de(_bola, Color(cor, 0.22), 1.35)
	if eclipse:
		_bola.position = Vector3(0, 0, -0.68)
	else:
		_bola.global_position = _mao(j)
	_bola.scale = Vector3.ONE * lerpf(0.025 if eclipse else 0.065, 0.21, carga)
	_bola.rotation.y = Time.get_ticks_msec() * 0.004


func mirar(j: Jogador, ponto: Vector3, raio: float) -> void:
	if not j.local():
		return
	if not is_instance_valid(_alvo):
		_alvo = _anel(j, Color("ff496b99"), raio)
		_alvo.top_level = true
		var mira := _anel(_alvo, Color("ffe7b9"), 0.34)
		mira.rotation.x = PI * 0.5
		mira.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_alvo.mesh.inner_radius = raio * 0.991
		_bola_de(_alvo, Color(1, 0.05, 0.16, 0.07), raio * 2)
		_bola_de(_alvo, Color("ffeccd"), 0.105)
	_alvo.global_position = ponto


func limpar_orbe() -> void:
	for m in [_bola, _alvo]:
		if is_instance_valid(m):
			m.queue_free()
	_bola = null
	_alvo = null


func projetil(j: Jogador, fim: Vector3, tempo: float, cor: Color, lanca: bool) -> void:
	var m: MeshInstance3D
	if lanca:
		var ponta := CylinderMesh.new()
		ponta.radial_segments = 5
		ponta.top_radius = 0
		ponta.bottom_radius = 0.14
		ponta.height = 1.55
		m = _peca(j._jogo, ponta, cor)
		var cristal := _peca(m, ponta, Color("d1fcffb0") if cor.r > cor.g * 2 else Color("fff8c7af"))
		cristal.scale = Vector3(1.35, 1.18, 1.35)
		cristal.rotation.y = 0.6
	else:
		m = _bola_de(j._jogo, Color.WHITE, 0.24)
		_bola_de(m, Color(cor, 0.65), 1.65)
	m.global_position = _mao(j)
	if lanca:
		m.quaternion = Quaternion(Vector3.UP, (fim - m.global_position).normalized())
	Sons.no_mapa(j._jogo, "corte_forte" if lanca else "garra", j.global_position)
	var t := m.create_tween()
	t.tween_property(m, "global_position", fim, tempo)
	t.tween_callback(m.queue_free)


func estouro(jogo: Jogo, ponto: Vector3, raio: float, cor: Color) -> void:
	Efeitos.clarao(jogo, ponto, minf(raio * 0.35, 1.4), cor)
	Efeitos.onda_no_chao(jogo, ponto, raio, cor)
	jogo.tremer_perto(ponto, raio)
	Sons.no_mapa(jogo, "sombria", ponto)
	for i in 1:
		var arco := _anel(jogo, Color(cor, 0.78), raio)
		arco.global_position = ponto
		arco.rotation = Vector3(PI * 0.5, i * PI / 3, 0)
		arco.scale = Vector3.ONE * 0.08
		var t := arco.create_tween()
		t.tween_property(arco, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(arco.queue_free)


func transformar(j: Jogador, cor: Color) -> void:
	j.modelo.visible = false
	j.arma.visible = false
	if j.local():
		_sol = MeshInstance3D.new()
		j.camera.add_child(_sol)
		for lado in [-1, 1]:
			var foco := _bola_de(_sol, Color("fff9da"), 0.075)
			foco.position = Vector3(0.34 * lado, -0.28, -0.56)
			_bola_de(foco, Color(cor, 0.25), 1.7)
			_anel(foco, cor, 0.86).rotation.x = 0.65
			_anel(foco, Color.WHITE, 0.73).rotation.z = lado * 0.9
			foco.create_tween().set_loops().tween_property(foco, "rotation:y", TAU * lado, 2).as_relative()
		return
	_sol = _bola_de(j, Color("fffbd9"), 1.1)
	_sol.position = Vector3.UP * 1.2
	_bola_de(_sol, Color(cor, 0.38), 1.3)
	for i in 3:
		_anel(_sol, cor, 0.74).rotation = Vector3(PI * 0.4, i * PI / 3, 0)
	_sol.create_tween().set_loops().tween_property(_sol, "rotation:y", TAU, 3).as_relative()


func restaurar(j: Jogador) -> void:
	limpar_orbe()
	if is_instance_valid(_sol):
		_sol.queue_free()
	j._atualizar_visibilidade()


func sugar(j: Jogador, ponto: Vector3) -> void:
	if not is_instance_valid(_sifao):
		_sifao = Sifao.new()
		_sifao.palma = j.mao_d.get_node("Luva").emissao
		_sifao.luva = j.mao_d.get_node("Luva")
		j.add_child(_sifao)
	_sifao.extrair(ponto)
