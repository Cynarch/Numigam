extends MultiMeshInstance3D
## O sangue se desprende no impacto. Só o destino acompanha a palma.
const LIMITE := 72
class Gota:
	var origem: Vector3
	var arco: Vector3
	var tempo: float
	var duracao: float
	var dedo: int
	var raio: float

var gotas: Array[Gota] = []
var palma: Node3D
var luva: Node3D
var caminhos: Array[PackedVector3Array] = []
var pele: MeshInstance3D
var filme := ShaderMaterial.new()
var frente := PackedFloat32Array([-1,-1,-1,-1,-1])
var cauda := PackedFloat32Array([-1,-1,-1,-1,-1])
var pressao := 0.0
var volume := 0.0
var indice := 0
var sorte := RandomNumberGenerator.new()


func _ready() -> void:
	pele = luva.find_child("Alwin*direita", true, false) as MeshInstance3D
	filme.shader = preload("res://materiais/sifao_pele.gdshader")
	top_level = true
	caminhos.resize(5)
	global_transform = Transform3D.IDENTITY
	process_priority = 50
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sangue := ShaderMaterial.new()
	sangue.shader = preload("res://materiais/sifao.gdshader")
	var esfera := SphereMesh.new()
	esfera.radial_segments = 10
	esfera.rings = 5
	esfera.material = sangue
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = esfera
	multimesh.instance_count = LIMITE * 4 + 3
	multimesh.visible_instance_count = 0


func extrair(ponto: Vector3) -> void:
	set_process(true)
	pele.material_overlay = filme
	var primeiro := sorte.randi_range(0, 4)
	for i in mini(2 if gotas.size() > 22 else 5, LIMITE - gotas.size()):
		var g := Gota.new()
		g.origem = ponto + Vector3(sorte.randf_range(-0.14, 0.14), sorte.randf_range(-0.23, 0.09), 0)
		g.arco = Vector3(sorte.randf_range(-0.42, 0.42), sorte.randf_range(-0.18, 0.45), sorte.randf_range(-0.32, 0.32))
		g.tempo = -0.036 * i
		g.duracao = sorte.randf_range(0.4, 0.54)
		g.dedo = (primeiro + i) % 5
		g.raio = sorte.randf_range(0.46, 1.0)
		gotas.append(g)


func _por(p: Vector3, eixos: Basis, tamanho: Vector3) -> void:
	multimesh.set_instance_transform(indice, Transform3D(eixos.scaled_local(tamanho), p))
	indice += 1


# No espaço das falanges, +Y aponta para a ponta e -Z para a polpa.
func _mapear_dedos() -> void:
	var ossos: Skeleton3D = luva.ossos
	for dedo in 5:
		var pontos := PackedVector3Array()
		var fino := 0.86 if dedo == 3 else 1.0
		for junta in [2, 1, 0]:
			var osso := ossos.global_transform * ossos.get_bone_global_pose(luva.falanges[dedo * 3 + junta])
			if junta == 2:
				pontos.append(osso * Vector3(0, 1.48, -0.62) if dedo != 3 else osso * Vector3(0, 1.18, -0.53))
			pontos.append(osso * Vector3(0, 0, -(0.76 + (2 - junta) * 0.19) * fino))
		if dedo == 4:
			pontos.append(palma.to_global(Vector3(-1.65,-0.54,1.9)))
			pontos.append(palma.to_global(Vector3(0,-0.12,0.55)))
			caminhos[dedo] = pontos
			continue
		var lateral := palma.to_local(pontos[3]).x * 0.62
		pontos.append(palma.to_global(Vector3(lateral, 0.10 - lateral*lateral*0.09, -0.68)))
		pontos.append(palma.to_global(Vector3(0, -0.12, 0.55)))
		caminhos[dedo] = pontos


func _trecho(a: Vector3, b: Vector3, largura: float) -> void:
	var eixo := b - a
	if largura <= 0 or eixo.length_squared() < 0.0000001:
		return
	var giro := Basis(Quaternion(Vector3.BACK, eixo.normalized()))
	_por((a+b)*0.5, giro, Vector3(largura, largura, eixo.length()*1.54))


func _voo(g: Gota, destino: Vector3, t: float) -> Vector3:
	return destino + (g.origem - destino) * pow(1.0 - t, 2.3) + g.arco * sin(PI * t)


func _pele(pontos: PackedVector3Array, u: float) -> Vector3:
	var k := minf(4.999, 5.0 * maxf(0, u))
	return pontos[int(k)].lerp(pontos[int(k)+1], k - floorf(k))


func _process(delta: float) -> void:
	indice = 0
	volume = move_toward(volume, 0.0, delta * 1.1)
	var base := palma.global_basis
	var centro := palma.global_position
	_mapear_dedos()
	var pulso := PackedFloat32Array([-1,-1,-1,-1,-1])
	var ultimo := PackedFloat32Array([2,2,2,2,2])
	for i in range(gotas.size() - 1, -1, -1):
		var g := gotas[i]
		var antes := g.tempo
		g.tempo += delta
		if g.tempo <= 0:
			continue
		var pontos := caminhos[g.dedo]
		if g.tempo < g.duracao:
			var t := g.tempo / g.duracao
			var p := _voo(g, pontos[0], t)
			var d := g.raio * (0.011 + 0.009 * p.distance_to(pontos[0])) * smoothstep(0, 0.09, t)
			var rumo := p - _voo(g, pontos[0], maxf(0.0, t-0.023))
			var giro := Basis(Quaternion(Vector3.BACK, rumo.normalized())) if rumo.length_squared() > 0.000001 else Basis.IDENTITY
			_por(p, giro, Vector3(d, d, d * (1.32 + 1.8 * sin(PI*t))))
			for k in 3:
				var q := _voo(g, pontos[0], maxf(0, t - 0.039 * (k+1)))
				_trecho(q, p, d * (0.74 - k * 0.19) * (1.0 - smoothstep(0.85, 1.0, t)))
				p = q
		else:
			# Primeiro adere à polpa. A sucção vence a tensão e puxa o filete.
			var idade := g.tempo - g.duracao
			var tempo := 1.04 - 0.21 * g.raio
			var t := clampf((idade - 0.09) / tempo, 0.0, 1.0)
			var u := t*t*(2.0-t)
			u -= 0.014 * sin(u * TAU * 5.0)
			if antes < g.duracao + tempo + 0.09 and idade >= tempo + 0.09:
				volume = minf(1.0, volume + 0.13 * g.raio)
			if t >= 1.0:
				gotas.remove_at(i)
				continue
			var dedo := g.dedo
			ultimo[dedo] = minf(ultimo[dedo], u)
			frente[dedo] = maxf(frente[dedo], u)
			pulso[dedo] = maxf(pulso[dedo], u)
			# Depois do contato, a película assume o relevo para fundir gotas vizinhas.
			if u >= 0.24:
				continue
			var p := _pele(pontos, u)
			var d := base.x.length() * (0.35 + 0.36*g.raio) * (1.0 - smoothstep(0.04, 0.24, u))
			var achatar := smoothstep(0.0, 0.09, idade)
			var rumo := _pele(pontos, u+0.035) - _pele(pontos, u-0.035)
			var giro := Basis.looking_at(-rumo.normalized(), -base.y.normalized())
			_por(p, giro, Vector3(1.04, 1.0-0.43*achatar, 1.0+0.75*achatar) * d)
	for dedo in 5:
		if frente[dedo] < 0:
			continue
		cauda[dedo] = move_toward(cauda[dedo], maxf(-0.16, ultimo[dedo]-0.41), delta*1.55)
		if ultimo[dedo] < 0.2:
			cauda[dedo] = -0.16
		if cauda[dedo] > 1.15:
			frente[dedo] = -1.0
			cauda[dedo] = -1.0
	filme.set_shader_parameter("frente", frente)
	filme.set_shader_parameter("cauda", cauda)
	filme.set_shader_parameter("pulso", pulso)
	filme.set_shader_parameter("palma", -base.y.normalized())
	filme.set_shader_parameter("volume", volume)
	var heroi: Alwin = get_parent().heroi
	var nivel := heroi.resfriamento / Alwin.RECUPERACAO
	if nivel <= 0.0 and heroi.canal > 0:
		nivel = volume
	pressao = move_toward(pressao, nivel, delta * (2.1 if nivel > pressao else 1.4))
	luva.inchaco = pressao
	filme.set_shader_parameter("pressao", pressao)
	if volume > 0:
		for lado in [-1.0, 0.0, 1.0]:
			var p := centro + base * Vector3(lado * 0.64 * volume, 0.04 - volume * 0.21, 0.42 + lado * 0.26)
			_por(p, base, Vector3(1.61, 0.43, 2.32 - absf(lado) * 0.8) * sqrt(volume))
	multimesh.visible_instance_count = indice
	if gotas.is_empty() and volume <= 0 and frente.count(-1.0) == 5 and pressao <= 0:
		pele.material_overlay = null
		set_process(false)
