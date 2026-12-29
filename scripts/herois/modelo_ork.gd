class_name ModeloOrk
extends ModeloHeroi
## Animação do modelo antigo, o Colosso (cenas/herois/ork.tscn, fora do jogo): braço mecânico pesado, soco, pisão e caldeira.

@onready var braco_e: Node3D = $Tronco/Bracos/BracoE
@onready var braco_d: Node3D = $Tronco/Bracos/BracoD

var _lado := 1.0


func golpear(tipo: String, duracao: float) -> void:
	super(tipo, duracao)
	_lado = -_lado


func _giro_do_golpe() -> float:
	if _soco <= 0.0 or _golpe_atual not in ["basico", "disparo"] and not _golpe_atual.begins_with("soco:"):
		return 0.0
	var lado := _lado if _golpe_atual == "basico" else 1.0
	return lerpf(-0.6, 0.7, smoothstep(0.15, 0.45, 1.0 - _soco)) * sin(_soco * PI) * lado


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	# Braços balançam com os passos; a mira mexe pouco neles.
	bracos.rotation.x = mira * 0.4 - tronco.rotation.x
	var balanco := sin(_passo) * 0.55 * _forca
	braco_e.rotation = Vector3(-balanco - 0.1, 0, 0)
	braco_d.rotation = Vector3(balanco * 0.4, 0, 0)
	if _soco <= 0.0:
		return
	var t := 1.0 - _soco
	var peso := sin(_soco * PI)
	if _golpe_atual == "disparo" or _golpe_atual.begins_with("soco:"):
		braco_d.rotation.x = 1.45 * (1.0 - smoothstep(0.75, 1.0, t))
		tronco.rotation.x -= 0.35 * (1.0 - smoothstep(0.75, 1.0, t))
		return
	match _golpe_atual:
		"basico":
			var braco := braco_d if _lado > 0.0 else braco_e
			braco.rotation.x = lerpf(-0.7, 1.15, smoothstep(0.15, 0.4, t)) * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.65, 1.0, t))
		"carregar":
			braco_d.rotation.x = -1.1 * smoothstep(0.0, 0.3, t)
			tronco.rotation.y = -0.6 * smoothstep(0.0, 0.3, t)
			tronco.rotation.x -= 0.2 * smoothstep(0.0, 0.3, t)
		"f":
			# Ergue os dois braços e soca o chão, agachando.
			var sobe := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.3, 0.45, t))
			var baixo := smoothstep(0.35, 0.45, t) * (1.0 - smoothstep(0.7, 1.0, t))
			braco_d.rotation.x = 2.6 * sobe + 0.5 * baixo
			braco_e.rotation.x = 2.6 * sobe + 0.5 * baixo
			tronco.rotation.x -= 0.8 * baixo
			tronco.position.y -= 0.25 * baixo
		"vapor":
			braco_d.rotation.z = 0.9 * peso
			braco_e.rotation.z = -0.9 * peso
			tronco.rotation.x += 0.25 * peso
		"caldeira":
			var encolhe := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.65, 0.78, t))
			var abre := smoothstep(0.7, 0.8, t) * (1.0 - smoothstep(0.85, 1.0, t))
			tronco.rotation.x += -0.6 * encolhe + 0.4 * abre
			tronco.position.x = sin(_tempo * 70.0) * 0.03 * encolhe
			braco_d.rotation.z = 1.4 * abre
			braco_e.rotation.z = -1.4 * abre
