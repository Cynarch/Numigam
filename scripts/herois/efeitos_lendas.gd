extends RefCounted
## Uma única superfície por disparo. Bordas translúcidas, fio claro e pontas finas.
var malha := ImmediateMesh.new()
var tom: Color
var centro: Vector3
static var material: StandardMaterial3D


func iniciar(cor: Color, origem: Vector3) -> void:
	if not material:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tom = cor
	centro = origem
	malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)


func vertice(p: Vector3, cor: Color) -> void:
	malha.surface_set_color(cor)
	malha.surface_add_vertex(p - centro)


func faixa(a: Vector3, b: Vector3, u: Vector3, v: Vector3) -> void:
	var fio := tom.lightened(0.66)
	var borda := Color(tom, 0.11)
	for lado in [-1.0, 1.0]:
		var x: Vector3 = u * lado
		var y: Vector3 = v * lado
		vertice(a, fio)
		vertice(b, fio)
		vertice(b + y, borda)
		vertice(b + y, borda)
		vertice(a + x, borda)
		vertice(a, fio)


func finalizar(jogo: Node3D, tempo: float, expansao := 1.0, giro := 0.0, origem: Node3D = null, fim := Vector3.ZERO) -> void:
	malha.surface_end()
	var n := MeshInstance3D.new()
	n.mesh = malha
	var brilho := material.duplicate() as StandardMaterial3D
	n.material_override = brilho
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jogo.add_child(n)
	n.global_position = centro
	n.scale = Vector3.ONE / expansao
	var anim := n.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if origem and centro.distance_squared_to(fim) > 0.001:
		var inicial := fim - centro
		# O pulso acompanha a mão sem refazer a malha a cada quadro.
		var acompanhar := func(_t: float) -> void:
			if not is_instance_valid(origem) or not origem.is_inside_tree():
				n.visible = false
				return
			var atual := fim - origem.global_position
			if atual.length_squared() < 0.001:
				n.visible = false
				return
			var rotacao := Quaternion(inicial.normalized(), atual.normalized())
			n.global_transform = Transform3D(Basis(rotacao).scaled(Vector3.ONE * atual.length() / inicial.length()), origem.global_position)
		anim.tween_method(acompanhar, 0.0, 1.0, tempo)
	else:
		anim.tween_property(n, "scale", Vector3.ONE, tempo * 0.68)
		anim.tween_property(n, "rotation:y", giro, tempo)
	anim.tween_property(brilho, "albedo_color:a", 0.0, tempo * 0.79).set_delay(tempo * 0.21).set_ease(Tween.EASE_IN)
	anim.chain().tween_callback(n.queue_free)


func fio_curvo(a: Vector3, b: Vector3, eixo: Vector3, curva: Vector3, largura: float, ondas := 1) -> void:
	var anterior := a
	var ponta := Vector3.ZERO
	for i in range(1, 25):
		var t := i / 24.0
		var ponto := a.lerp(b, t) + curva * sin(t * ondas * PI)
		var lateral := eixo * largura * sin(t * PI)
		faixa(anterior, ponto, ponta, lateral)
		anterior = ponto
		ponta = lateral


func selo(p: Vector3, raio: float, id: String) -> void:
	var n := 12 if id == "tempo" else 8
	for i in n:
		var ang := TAU * i / n
		var a := Vector3.RIGHT.rotated(Vector3.UP, ang)
		var b := a.rotated(Vector3.UP, TAU / n)
		var meio := a.slerp(b, 0.5)
		var topo := p + meio * raio
		if id in ["mare", "raiz"]:
			topo += Vector3.UP * (0.8 if i % 2 else 1.35)
		var base := 0.68 if id in ["mirra","onix","vespa"] else 0.97
		faixa(p + a * raio * base, topo, a * 0.19, meio * 0.04)
		faixa(topo, p + b * raio * base, meio * 0.04, b * 0.19)
		if id == "tempo":
			faixa(topo, topo - meio * raio * (0.28 if i % 3 == 0 else 0.12), a.cross(Vector3.UP) * 0.1, Vector3.ZERO)


func lancar(jogo: Jogo, j: Jogador, tipo: String, g: Dictionary, mao: Vector3, pe: Vector3, fim: Vector3, cor: Color) -> void:
	if g.has("zona") or g.has("arena") or g.has("queda") or g.has("gravidade_zero") or g.has("esfera") or g.has("constroi"):
		return
	var id := j.tipo
	var alvo := pe + Vector3.UP * 0.12
	var especial := tipo.begins_with("lanca")
	if g.forma == "area" or g.dano == 0 or tipo == "basico:coro":
		iniciar(Color("66ffbc") if tipo == "basico:coro" else cor, alvo)
		var raio := 1.45 if g.has("aliado") or g.has("so_eu") else minf(g.get("raio_cura", g.alcance), 11)
		selo(alvo, raio, id)
		finalizar(jogo, 0.54, 1.55, -0.41 if id == "tempo" else 0.16)
		if tipo != "basico:coro":
			return
		malha = ImmediateMesh.new()
	if g.forma == "frente":
		var piv := j.global_position + Vector3.UP * 1.18
		iniciar(cor, piv)
		for k in (3 if id == "raiz" else 1):
			var ultimo := piv
			var espessura := Vector3.ZERO
			for i in 25:
				var t := i / 24.0
				var dir := -j.global_basis.z.rotated(Vector3.UP, lerpf(-1.12, 1.12, t))
				var altura := k * 0.16 - 0.72 * t
				if id == "onix":
					altura = 0.5 - sin(PI * t) * 0.95
				var ponto := piv + dir * minf(2.55, g.alcance) + Vector3.UP * altura
				var fio := (dir + Vector3.UP * 0.4) * sin(PI * t) * (0.09 if id == "raiz" else 0.32)
				if i:
					faixa(ultimo, ponto, espessura, fio)
				ultimo = ponto
				espessura = fio
		finalizar(jogo, 0.24, 1.28, 0.41)
		return
	var parede := jogo.primeiro_bloco(j.camera.global_position, fim)
	if not parede.is_empty():
		fim = parede.position
	var lado := j.global_basis.x
	var cima := Vector3.UP
	if id == "mirra":
		cor = [Color("ff426a"), Color("70cfff"), Color("ffc553")][tipo.get_slice(":", 1).to_int() % 3]
	iniciar(cor, mao)
	match id:
		"boreal":
			for s in [-1, 1]:
				fio_curvo(mao, fim, cima, lado * s * 0.12, 0.052)
		"mare":
			fio_curvo(mao, fim, cima, lado * 0.08, 0.068, 2)
			for k in 6:
				var p := mao.lerp(fim, (k + 1) / 7.0)
				var espinho := p + cima * 0.21 + lado * (0.14 if k % 2 else -0.14)
				faixa(p, espinho, j.global_basis.z * 0.17, Vector3.ZERO)
		"aurora":
			for s in [-1, 1]:
				fio_curvo(mao, fim, cima, lado * s * 0.18, 0.052, 4)
		"tempo":
			fio_curvo(mao, fim, lado, Vector3.ZERO, 0.053)
			for i in 12:
				var u := lado.rotated(j.global_basis.z, TAU * i / 12.0)
				faixa(fim + u * 0.16, fim + u * 0.28, cima.cross(lado).cross(u) * 0.038, Vector3.ZERO)
		"mirra":
			fio_curvo(mao, fim, cima, lado * 0.11, 0.044, 2)
			for i in range(1, 5):
				var meio := mao.lerp(fim, i / 5.0)
				var eixo := (lado + cima * 0.65) * 0.13
				faixa(meio - eixo, meio, Vector3.ZERO, cima * 0.23)
				faixa(meio, meio + eixo, cima * 0.23, Vector3.ZERO)
		"nimbo", "forja":
			faixa(mao, fim, cima * (0.11 if especial else 0.044), cima * 0.011)
			faixa(mao, fim, lado * 0.05, lado * 0.013)
		"brasa":
			if especial:
				fio_curvo(mao, fim, cima, cima * -0.16, 0.052)
				for s in [-1, 1]:
					faixa(fim, fim + lado * s * 0.21 + j.global_basis.z * 0.35, cima * 0.09, Vector3.ZERO)
				finalizar(jogo, 0.28)
				return
			fio_curvo(fim - lado * 1.25, fim + lado * 1.25, cima, -j.global_basis.z * 0.36, 0.36)
			fio_curvo(mao, fim, lado, cima * -0.28, 0.17)
		_:
			fio_curvo(mao, fim, lado + cima, cima * 0.08, 0.11)
	finalizar(jogo, 0.13 if id in ["nimbo", "forja"] else 0.25, 1.0 if id == "nimbo" else 1.12)
