class_name ModeloPesado
extends ModeloHeroi
## Animação dos tanks de dois braços fortes (Rebite e Pebe).

@export var curvado := 0.12          # quanto o tronco pende para a frente
@export var ataque_de_lado := false  # true = varre com a arma da mão direita

@onready var braco_e: Node3D = $Tronco/Bracos/BracoE
@onready var braco_d: Node3D = $Tronco/Bracos/BracoD

var _lado := 1.0


func golpear(tipo: String, duracao: float) -> void:
	super(tipo.get_slice(":", 0), duracao)
	_lado = -_lado


func _giro_do_golpe() -> float:
	if _soco <= 0.0 or _golpe_atual != "basico":
		return 0.0
	return lerpf(-0.7, 0.8, smoothstep(0.12, 0.45, 1.0 - _soco)) * sin(_soco * PI) * _lado


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	tronco.rotation.x -= curvado
	cabeca.rotation.x = mira * 0.7 - tronco.rotation.x
	bracos.rotation.x = mira * 0.4 - tronco.rotation.x
	var balanco := sin(_passo) * 0.5 * _forca
	braco_e.rotation = Vector3(-balanco, 0, 0)
	braco_d.rotation = Vector3(balanco * (0.4 if ataque_de_lado else 1.0), 0, 0)
	if _soco <= 0.0:
		return
	var t := 1.0 - _soco
	var ativo := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.7, 1.0, t))
	match _golpe_atual:
		"basico":
			if ataque_de_lado:
				var corte := lerpf(-1.0, 1.0, smoothstep(0.12, 0.45, t)) * _lado
				braco_d.rotation = braco_d.rotation.lerp(Vector3(1.2, corte * 0.9, 0), ativo)
			else:
				var braco := braco_d if _lado > 0.0 else braco_e
				braco.rotation.x = lerpf(-0.7, 1.25, smoothstep(0.12, 0.38, t)) * ativo
		"marretada", "pouso", "montanha", "f", "fortaleza":
			# Ergue os dois braços e bate no chão.
			var sobe := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.3, 0.42, t))
			var baixo := smoothstep(0.32, 0.42, t) * (1.0 - smoothstep(0.7, 1.0, t))
			if _golpe_atual == "f" and ataque_de_lado:
				braco_e.rotation.x = 1.4 * ativo
				return
			braco_d.rotation.x = 2.7 * sobe + 0.6 * baixo
			braco_e.rotation.x = 2.7 * sobe + 0.6 * baixo
			tronco.rotation.x -= 0.65 * baixo
			tronco.position.y -= 0.2 * baixo
		"salto":
			braco_d.rotation.x = 2.6 * ativo
			braco_e.rotation.x = 1.6 * ativo
		"gerador":
			braco_e.rotation.x = 0.9 * ativo
			tronco.rotation.x -= 0.5 * ativo
		"casca":
			braco_e.rotation.x = 1.7 * ativo
		"muro":
			braco_e.rotation = Vector3(2.3, 0, -0.3) * ativo
			braco_d.rotation = Vector3(2.3, 0, 0.3) * ativo
