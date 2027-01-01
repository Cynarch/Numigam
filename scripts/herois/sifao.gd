extends MultiMeshInstance3D
## O sangue se desprende no impacto. Só o destino acompanha a palma.
const LIMITE := 72
class Gota:
	var origem: Vector3
	var arco: Vector3
	var tempo: float
	var duracao: float
	var faixa: float
	var raio: float

var gotas: Array[Gota] = []
var palma: Node3D
var volume := 0.0
var indice := 0
var sorte := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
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
	multimesh.instance_count = LIMITE + 3
	multimesh.visible_instance_count = 0


func extrair(ponto: Vector3) -> void:
	set_process(true)
	for i in mini(4 if gotas.size() > 22 else 6, LIMITE - gotas.size()):
		var g := Gota.new()
		g.origem = ponto + Vector3(sorte.randf_range(-0.14, 0.14), sorte.randf_range(-0.23, 0.09), 0)
		g.arco = Vector3(sorte.randf_range(-0.42, 0.42), sorte.randf_range(-0.18, 0.45), sorte.randf_range(-0.32, 0.32))
		g.tempo = -0.031 * i
		g.duracao = sorte.randf_range(0.4, 0.54)
		g.faixa = sorte.randf_range(-1.8, 1.8)
		g.raio = sorte.randf_range(0.46, 1.0)
		gotas.append(g)


func _por(p: Vector3, eixos: Basis, tamanho: Vector3) -> void:
	multimesh.set_instance_transform(indice, Transform3D(eixos.scaled_local(tamanho), p))
	indice += 1


func _process(delta: float) -> void:
	indice = 0
	volume = move_toward(volume, 0.0, delta * 0.83)
	var base := palma.global_basis
	var centro := palma.global_position
	for i in range(gotas.size() - 1, -1, -1):
		var g := gotas[i]
		var antes := g.tempo
		g.tempo += delta
		if g.tempo <= 0:
			continue
		if g.tempo < g.duracao:
			var t := g.tempo / g.duracao
			var destino := centro + base * Vector3(g.faixa, -0.25, -1.92)
			var curso := destino - g.origem
			var p := destino - curso * pow(1.0 - t, 2.3) + g.arco * sin(PI * t)
			var dir := curso * (2.3 * pow(1.0 - t, 1.3)) + g.arco * PI * cos(PI * t)
			var d := g.raio * (0.010 + 0.009 * p.distance_to(destino)) * smoothstep(0, 0.09, t)
			var eixo := Basis(Quaternion(Vector3.BACK, dir.normalized())) if dir.length_squared() > 0.00001 else Basis.IDENTITY
			_por(p, eixo, Vector3(d, d, d * (1.25 + 2.7 * sin(PI * t))))
		else:
			var u := (g.tempo - g.duracao) / 0.36
			if antes < g.duracao:
				volume = minf(1.0, volume + 0.072 * g.raio)
			if u >= 1:
				gotas.remove_at(i)
				continue
			var x := g.faixa * (1.0 - u)
			var p := centro + base * Vector3(x, -0.17 + 0.14 * sin(PI * u) - 0.07 * x*x, -1.92 + u * 2.75)
			_por(p, base * Basis(Vector3.UP, -g.faixa * 0.31), Vector3(0.56, 0.36, 1.16) * g.raio * (1.0 - u*u))
	if volume > 0:
		# Lâmina irregular que se recolhe para dentro da pele ao terminar o canal.
		for lado in [-1.0, 0.0, 1.0]:
			var p := centro + base * Vector3(lado * 0.64 * volume, 0.11 - volume * 0.21, 0.42 + lado * 0.26)
			_por(p, base, Vector3(1.61, 0.43, 2.32 - absf(lado) * 0.8) * sqrt(volume))
	multimesh.visible_instance_count = indice
	if gotas.is_empty() and volume <= 0:
		set_process(false)
