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
var volume := 0.0
var indice := 0
var sorte := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	caminhos.resize(4)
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
	multimesh.instance_count = LIMITE * 6 + 3
	multimesh.visible_instance_count = 0


func extrair(ponto: Vector3) -> void:
	set_process(true)
	for i in mini(2 if gotas.size() > 22 else 5, LIMITE - gotas.size()):
		var g := Gota.new()
		g.origem = ponto + Vector3(sorte.randf_range(-0.14, 0.14), sorte.randf_range(-0.23, 0.09), 0)
		g.arco = Vector3(sorte.randf_range(-0.42, 0.42), sorte.randf_range(-0.18, 0.45), sorte.randf_range(-0.32, 0.32))
		g.tempo = -0.036 * i
		g.duracao = sorte.randf_range(0.4, 0.54)
		g.dedo = sorte.randi_range(0, 3)
		g.raio = sorte.randf_range(0.46, 1.0)
		gotas.append(g)


func _por(p: Vector3, eixos: Basis, tamanho: Vector3) -> void:
	multimesh.set_instance_transform(indice, Transform3D(eixos.scaled_local(tamanho), p))
	indice += 1


# No espaço das falanges, +Y aponta para a ponta e -Z para a polpa.
func _mapear_dedos() -> void:
	var ossos: Skeleton3D = luva.ossos
	for dedo in 4:
		var pontos := PackedVector3Array()
		var fino := 0.86 if dedo == 3 else 1.0
		for junta in [2, 1, 0]:
			var osso := ossos.global_transform * ossos.get_bone_global_pose(luva.falanges[dedo * 3 + junta])
			if junta == 2:
				pontos.append(osso * Vector3(0, 1.48, -0.62) if dedo != 3 else osso * Vector3(0, 1.18, -0.53))
			pontos.append(osso * Vector3(0, 0, -(0.76 + (2 - junta) * 0.19) * fino))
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
			var u := (g.tempo - g.duracao) / 0.66
			if antes < g.duracao + 0.56 and g.tempo >= g.duracao + 0.56:
				volume = minf(1.0, volume + 0.11 * g.raio)
			if u >= 1.35:
				gotas.remove_at(i)
				continue
			var p := _pele(pontos, u)
			var d := base.x.length() * 0.57 * g.raio
			if u < 1.0:
				_por(p, Basis.IDENTITY, Vector3.ONE * d * (1.0 - smoothstep(0.87, 1.0, u)))
			for k in 5:
				var q := _pele(pontos, u - (k+1)*0.07)
				_trecho(q, p, d * (0.98 - k * 0.145))
				p = q
	if volume > 0:
		for lado in [-1.0, 0.0, 1.0]:
			var p := centro + base * Vector3(lado * 0.64 * volume, 0.04 - volume * 0.21, 0.42 + lado * 0.26)
			_por(p, base, Vector3(1.61, 0.43, 2.32 - absf(lado) * 0.8) * sqrt(volume))
	multimesh.visible_instance_count = indice
	if gotas.is_empty() and volume <= 0:
		set_process(false)
