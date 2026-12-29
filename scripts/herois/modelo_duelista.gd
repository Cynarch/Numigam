class_name ModeloDuelista
extends ModeloPesado
## Animação de quem tem algo na mão direita: espadas (Arc, Mergold, Gel), cajado (Taehl) e martelo (Jekel).
## Também serve ao Sillus, que só usa as mãos.

@export var espada_so_na_ultimate := false

@onready var espada: Node3D = $Tronco/Bracos/BracoD/Espada
@onready var capa: Node3D = $Tronco/Capa  # capa ou casaco, preso no alto
@onready var cauda: Node3D = get_node_or_null("Tronco/Cauda")


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	espada.visible = em_ultimate or not espada_so_na_ultimate
	var vento := clampf(-velocidade.z * 0.09, -0.1, 1.0) + absf(sin(_tempo * 1.6)) * 0.05
	capa.rotation.x = lerpf(capa.rotation.x, -tronco.rotation.x + vento, 1.0 - exp(-8.0 * delta))
	if cauda:
		cauda.rotation = Vector3(vento * 0.5, sin(_tempo * 2.4) * 0.35, 0)
	if _soco <= 0.0:
		return
	var t := 1.0 - _soco
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.7, 1.0, t))
	match _golpe_atual:
		"corte", "onda", "terceiro":
			var arco := lerpf(-1.1, 1.1, smoothstep(0.1, 0.45, t)) * _lado
			braco_d.rotation = Vector3(1.5, arco, 0) * ativo
			tronco.rotation.y = arco * 0.5 * ativo
		"compasso":
			var gira := lerpf(-1.0, 1.0, smoothstep(0.12, 0.45, t)) * _lado
			braco_d.rotation = Vector3(1.3, gira * 0.9, 0) * ativo
			tronco.rotation.y = gira * 0.45 * ativo
		"solo", "julgamento", "sagrado":
			var desce := smoothstep(0.12, 0.3, t)
			braco_d.rotation.x = lerpf(2.8, 0.7, desce) * ativo
			braco_e.rotation.x = lerpf(2.6, 0.6, desce) * ativo
			tronco.rotation.x -= 0.5 * desce * ativo
		"virada", "refrao", "show":
			# Toca o martelo como uma guitarra.
			braco_d.rotation = Vector3(1.1, 0.9, 0) * ativo
			braco_e.rotation = Vector3(0.9 + sin(t * 45.0) * 0.25, -0.5, 0) * ativo
			tronco.rotation.x += 0.25 * ativo
		"cura", "juramento", "pacto":
			braco_e.rotation.x = 1.6 * ativo
		"maldicao", "lanca":
			braco_d.rotation.x = 1.5 * ativo
		"ritual", "atracao", "campo", "zero", "algemas", "escarlate":
			braco_d.rotation.x = 2.4 * ativo
			braco_e.rotation.x = 2.4 * ativo
		"espada":
			var sobe := smoothstep(0.45, 0.65, t)
			braco_d.rotation.x = lerpf(0.5, 2.9, sobe) * ativo
			braco_e.rotation.x = lerpf(0.5, 2.6, sobe) * ativo
			tronco.rotation.x -= 0.7 * (1.0 - sobe) * ativo
		"investida":
			braco_e.rotation = Vector3(1.4, -0.7, 0) * ativo
			tronco.rotation.x -= 0.4 * ativo
		"esfera":
			braco_d.rotation.x = 1.5 * ativo
			braco_e.rotation.x = 1.5 * ativo
		"contra":
			braco_d.rotation = Vector3(1.6, 0.9, 0) * ativo
			braco_e.rotation.x = 1.1 * ativo
		"sombra":
			braco_d.rotation.x = lerpf(2.8, 0.9, smoothstep(0.4, 0.6, t)) * ativo
		"refracao", "clarao":
			braco_e.rotation.x = 2.2 * ativo
		"circuito":
			braco_d.rotation = Vector3(1.5, sin(_tempo * 24.0), 0) * ativo
