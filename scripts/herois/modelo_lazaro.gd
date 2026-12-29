class_name ModeloLazaro
extends ModeloEsqueleto
## Lázaro (modelos/lazaro.glb). O arquivo não tem animações: os movimentos comuns estão em modelo_esqueleto.gd
## e os golpes, aqui. Os mini-Lázaros usam este mesmo modelo, em tamanho menor.
## Se um .glb novo trouxer animações, dá para ligá-las como em modelo_sebastiao.gd.

@export var cor_do_tambor := Color("c8413b")

const TAMANHO_BAQUETA := 0.36

var _tambor: Node3D


func _ready() -> void:
	super()
	for lado: String in ["L", "R"]:
		var mao := BoneAttachment3D.new()
		mao.bone_name = "hand_" + lado
		_esqueleto.add_child(mao)
		var b := MeshInstance3D.new()
		b.mesh = malha_baqueta()
		b.transform = lugar_da_baqueta(lado)
		mao.add_child(b)
	_tambor = montar_tambor(cor_do_tambor)
	_tambor.position = Vector3(0, 0.88, -0.44)
	_tambor.visible = false
	add_child(_tambor)


func _posar_maos() -> void:
	fechar_maos(_esqueleto)


## Fecha os dedos em volta da baqueta. Também usada para recortar os braços da primeira pessoa.
static func fechar_maos(esqueleto: Skeleton3D) -> void:
	for lado: String in ["L", "R"]:
		var s := -1.0 if lado == "L" else 1.0
		for dedo in DEDOS:
			for parte in [1, 2]:
				esqueleto.set_bone_pose_rotation(esqueleto.find_bone("%s_%d_%s" % [dedo, parte, lado]),
					Quaternion(Vector3.BACK, s * (1.35 if parte == 1 else 1.5)))
		esqueleto.set_bone_pose_rotation(esqueleto.find_bone("thumb_1_" + lado), Quaternion(Vector3.BACK, s * 0.7))
		esqueleto.set_bone_pose_rotation(esqueleto.find_bone("thumb_2_" + lado), Quaternion(Vector3.UP, s * 0.8))


## Onde a baqueta fica em relação ao osso da mão.
static func lugar_da_baqueta(lado: String) -> Transform3D:
	var s := 1.0 if lado == "L" else -1.0
	return Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), Vector3(0.026 * s, -0.082, 0.12))


## Fina na ponta, com uma bolinha. O comprimento vai em Y.
static func malha_baqueta() -> ArrayMesh:
	var madeira := StandardMaterial3D.new()
	madeira.albedo_color = Color("d9a866")
	madeira.roughness = 0.6
	var cabo := CylinderMesh.new()
	cabo.top_radius = 0.0075
	cabo.bottom_radius = 0.012
	cabo.height = TAMANHO_BAQUETA
	cabo.radial_segments = 10
	cabo.rings = 1
	var bola := SphereMesh.new()
	bola.radius = 0.014
	bola.height = 0.032
	bola.radial_segments = 10
	bola.rings = 6
	var st := SurfaceTool.new()
	st.append_from(cabo, 0, Transform3D.IDENTITY)
	st.append_from(bola, 0, Transform3D(Basis.IDENTITY, Vector3(0, TAMANHO_BAQUETA / 2.0, 0)))
	st.set_material(madeira)
	return st.commit()


## O tambor, com a pele virada para cima e o meio na origem.
static func montar_tambor(cor: Color) -> Node3D:
	var t := Node3D.new()
	t.name = "Tambor"
	var peca := func(raio: float, alto: float, y: float, tinta: Color, metal: float) -> void:
		var m := StandardMaterial3D.new()
		m.albedo_color = tinta
		m.metallic = metal
		m.roughness = 0.45
		var c := CylinderMesh.new()
		c.top_radius = raio
		c.bottom_radius = raio
		c.height = alto
		c.radial_segments = 28
		c.material = m
		var p := MeshInstance3D.new()
		p.mesh = c
		p.position.y = y
		t.add_child(p)
	peca.call(0.23, 0.26, 0.0, cor, 0.0)
	peca.call(0.245, 0.03, 0.12, Color("d8b04a"), 0.6)
	peca.call(0.245, 0.03, -0.12, Color("d8b04a"), 0.6)
	peca.call(0.225, 0.012, 0.137, Color("f3ead6"), 0.0)
	return t


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	_tambor.visible = _soco > 0.0 and _golpe_atual == "tambor"


func _golpe_no_corpo(t: float) -> void:
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.7, 1.0, t))
	match _golpe_atual:
		"basico":
			# Uma baquetada de cima para baixo, alternando as mãos.
			var lado := "R" if _lado > 0.0 else "L"
			var desce := smoothstep(0.15, 0.4, t)
			_soltar_braco(lado, ativo)
			_braco(lado, lerpf(2.5, 0.9, desce) * ativo, 0.1 * ativo, lerpf(1.3, 0.25, desce) * ativo)
			_dobrar("hand_" + lado, -0.9 * desce * ativo)
			_girar("chest", Vector3(0.18 * desce, 0.45 * _lado * lerpf(-1.0, 1.0, desce), 0) * ativo)
		"tambor":
			# Rufa duas vezes de cada lado e termina com as duas mãos juntas.
			for lado: String in ["L", "R"]:
				var fase := 0.0 if lado == "L" else PI
				var alto := 0.5 + 0.5 * sin(t * 30.0 + fase) if t < 0.3 else 1.0 - smoothstep(0.34, 0.42, t)
				_soltar_braco(lado, ativo)
				_braco(lado, (0.35 + 0.9 * alto) * ativo, -0.12 * ativo, (1.25 + 0.4 * alto) * ativo)
				_dobrar("hand_" + lado, -1.15 * ativo)
			_girar("spine", Vector3(0.15 * ativo, 0, 0))
			_girar("neck", Vector3(0.25 * ativo, 0, 0))
		"sumir":
			# Encolhe e cruza os braços na frente do rosto.
			for lado: String in ["L", "R"]:
				_soltar_braco(lado, ativo)
				_braco(lado, 1.5 * ativo, -0.45 * ativo, 1.6 * ativo)
			_girar("spine", Vector3(0.35 * ativo, 0, 0))
			_agachar(0.6 * ativo)
		"bando":
			# Ergue os braços e chama a turma.
			var sobe := smoothstep(0.1, 0.4, t)
			for lado: String in ["L", "R"]:
				_soltar_braco(lado, ativo)
				_braco(lado, lerpf(0.4, 2.7, sobe) * ativo, 0.35 * ativo, lerpf(1.2, 0.2, sobe) * ativo)
			_girar("chest", Vector3(-0.25 * sobe * ativo, 0, 0))
			_agachar(0.5 * (1.0 - sobe) * ativo)
		"voltar":
			# Levanta do chão com os braços abertos.
			var abre := smoothstep(0.1, 0.45, t) * (1.0 - smoothstep(0.75, 1.0, t))
			for lado: String in ["L", "R"]:
				_soltar_braco(lado, ativo)
				_braco(lado, 0.4 * abre, 1.5 * abre, 0.2 * abre)
			_girar("chest", Vector3(-0.4 * abre, 0, 0))
			_girar("head", Vector3(-0.4 * abre, 0, 0))
			_agachar(1.0 - smoothstep(0.0, 0.4, t))
