class_name Construcao
extends StaticBody3D
## O que os heróis levantam no mapa: o muro do Pebe e o gerador do Rebite.
## Existe em todos os PCs, mas só o host mexe na vida e no tempo.

const altura_critico := 99.0  # construções não têm ponto fraco
const MURO := Vector3(6.0, 2.7, 0.8)
const GERADOR := Vector3(0.6, 1.0, 0.6)

var tipo := "muro"
var dono := 0
var time := 0
var vida_maxima := 200
var vida := 200
var restante := 5.0    # segundos até sumir sozinho
var raio := 0.0        # do campo de proteção; 0 = não tem
var cor := Color.WHITE

var _visual := Node3D.new()
var _tamanho := MURO
var _tremor := 0.0


static func criar(dados: Dictionary) -> Construcao:
	var c := Construcao.new()
	c.name = dados.nome
	for campo: String in ["tipo", "dono", "time", "raio", "cor"]:
		c.set(campo, dados[campo])
	c.vida_maxima = dados.vida
	c.vida = dados.vida
	c.restante = dados.tempo
	c.position = dados.pos
	c.rotation.y = dados.giro
	return c


func _ready() -> void:
	add_to_group("construcoes")
	_tamanho = MURO if bloqueia() else GERADOR
	add_child(_visual)
	if bloqueia():
		_abrir_espaco()
		_montar_muro()
	else:
		_montar_gerador()
	var caixa := BoxShape3D.new()
	caixa.size = _tamanho
	var colisao := CollisionShape3D.new()
	colisao.shape = caixa
	colisao.position.y = _tamanho.y / 2.0
	add_child(colisao)
	# Sobe do chão.
	_visual.position.y = -_tamanho.y
	create_tween().tween_property(_visual, "position:y", 0.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	_tremor = maxf(_tremor - delta * 4.0, 0.0)
	_visual.position.x = randf_range(-0.05, 0.05) * _tremor


## Muros param golpes e a visão; o gerador não.
func bloqueia() -> bool:
	return tipo == "muro"


## É de `quem` ou do time dele?
func do_lado_de(quem: Jogador) -> bool:
	return quem.id() == dono or time != 0 and time == quem.time


## Ponto da superfície mais perto de `de`.
func ponto_perto(de: Vector3) -> Vector3:
	var p := to_local(de)
	var m := _tamanho / 2.0
	return to_global(Vector3(clampf(p.x, -m.x, m.x), clampf(p.y, 0.3, _tamanho.y - 0.2), clampf(p.z, -m.z, m.z)))


## Executada só no host.
func receber_dano(dano: int) -> int:
	if foi_derrotado():
		return 0
	vida = maxi(vida - dano, 0)
	return dano


func foi_derrotado() -> bool:
	return vida <= 0


## Mostra o estrago em todos os PCs.
func mostrar_dano(nova_vida: int) -> void:
	vida = nova_vida
	_tremor = 1.0


func desmontar(pai: Node3D) -> void:
	if bloqueia():
		for i in 5:
			Efeitos.pedras(pai, to_global(Vector3((i - 2) * 1.2, 1.2, 0)), 1.6, 5)
	else:
		Efeitos.clarao(pai, global_position + Vector3.UP * 0.6, 1.6, cor)
	queue_free()


## Quem está no lugar do muro é posto para o lado mais próximo.
func _abrir_espaco() -> void:
	var jogo := get_parent() as Jogo
	for j: Jogador in jogo.jogadores.get_children():
		if not j.is_multiplayer_authority():
			continue
		var p := to_local(j.global_position)
		var folga := MURO.z / 2.0 + 0.6
		if absf(p.x) < MURO.x / 2.0 + 0.5 and absf(p.z) < folga and p.y > -1.5 and p.y < MURO.y:
			var lado := 1.0 if p.z >= 0.0 else -1.0
			j.move_and_collide(global_basis.z * (lado * folga - p.z))


func _montar_muro() -> void:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = hash(name)
	var pedra := _material(Color("7d8288"))
	var escura := _material(Color("5f656d"))
	var musgo := _material(Color("5f8f3e"))
	var runa := _material(cor, 1.4)
	var x := -MURO.x / 2.0
	var i := 0
	while x < MURO.x / 2.0 - 0.2:
		var larga := minf(sorteio.randf_range(0.8, 1.25), MURO.x / 2.0 - x)
		var alta := MURO.y * sorteio.randf_range(0.86, 1.08)
		var bloco := _caixa(Vector3(larga * 1.04, alta, MURO.z * sorteio.randf_range(0.85, 1.15)), pedra if i % 2 else escura, Vector3(x + larga / 2.0, alta / 2.0, 0))
		bloco.rotation = Vector3(sorteio.randf_range(-0.05, 0.05), 0, sorteio.randf_range(-0.05, 0.05))
		_caixa(Vector3(larga * 0.9, 0.12, MURO.z * 1.05), musgo, bloco.position + Vector3.UP * alta / 2.0)
		if i % 2 == 0:
			for s: float in [-1.0, 1.0]:
				var marca := _caixa(Vector3(0.09, 0.55, 0.05), runa, Vector3(x + larga / 2.0, alta * 0.58, s * MURO.z * 0.58))
				marca.rotation.z = 0.35
				_caixa(Vector3(0.09, 0.3, 0.05), runa, marca.position + Vector3(0.13, -0.05, 0)).rotation.z = -0.6
		x += larga
		i += 1


func _montar_gerador() -> void:
	var ferro := _material(Color("4d5560"))
	var latao := _material(Color("c08a3e"))
	var luz := _material(cor, 2.0)
	_cilindro(0.34, 0.42, 0.16, ferro, 0.08)
	_cilindro(0.16, 0.22, 0.5, latao, 0.4)
	for i in 3:
		_cilindro(0.24, 0.24, 0.05, ferro, 0.26 + i * 0.15)
	var bola := SphereMesh.new()
	bola.radius = 0.17
	bola.height = 0.34
	_peca(bola, luz, Vector3(0, 0.82, 0))
	for i in 3:
		var ang := i * TAU / 3.0
		_caixa(Vector3(0.08, 0.5, 0.08), latao, Vector3(cos(ang) * 0.3, 0.3, sin(ang) * 0.3))
	var campo := Cupula.new()
	campo.raio = raio
	campo.cor = cor
	add_child(campo)


func _material(tinta: Color, brilho := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tinta
	m.roughness = 0.85
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = tinta
		m.emission_energy_multiplier = brilho
	return m


func _peca(malha: PrimitiveMesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	malha.material = m
	p.mesh = malha
	p.position = pos
	_visual.add_child(p)
	return p


func _caixa(tamanho: Vector3, m: Material, pos: Vector3) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _peca(malha, m, pos)


func _cilindro(cima: float, baixo: float, alto: float, m: Material, y: float) -> void:
	var malha := CylinderMesh.new()
	malha.top_radius = cima
	malha.bottom_radius = baixo
	malha.height = alto
	malha.radial_segments = 16
	_peca(malha, m, Vector3(0, y, 0))
