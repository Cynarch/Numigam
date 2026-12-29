class_name ModeloGnomo
extends ModeloPesado
## O gnomo do Pebe: anda sozinho ou vai sentado no ombro do golem.

@onready var cajado: Node3D = $Tronco/Bracos/BracoD/Cajado

var _base_y := 0.0


func _ready() -> void:
	super()
	_base_y = position.y


## Sentado, balançando as pernas. Na ultimate, fica em pé no ombro agitando o cajado.
func sentar(agitado: bool, mira: float, delta: float) -> void:
	_tempo += delta
	var peso := 1.0 - exp(-10.0 * delta)
	var pulo := absf(sin(_tempo * 9.0)) if agitado else 0.0
	for perna: Node3D in [perna_e, perna_d]:
		var s := -1.0 if perna == perna_e else 1.0
		perna.rotation.x = lerpf(perna.rotation.x, 0.1 * s if agitado else 1.35, peso)
		(perna.get_node("Joelho") as Node3D).rotation.x = lerpf(
			(perna.get_node("Joelho") as Node3D).rotation.x, 0.0 if agitado else -1.0 + 0.3 * sin(_tempo * 3.0 + s), peso)
	position.y = lerpf(position.y, _base_y + (0.24 + 0.12 * pulo if agitado else 0.0), peso * 2.0 if agitado else peso)
	tronco.rotation = Vector3(0, sin(_tempo * 6.0) * 0.35 if agitado else 0.0, sin(_tempo * 1.7) * 0.05)
	cabeca.rotation = Vector3(mira * 0.5, 0.0 if agitado else sin(_tempo * 0.7) * 0.4, 0)
	braco_d.rotation.x = lerpf(braco_d.rotation.x, 2.5 + 0.5 * sin(_tempo * 14.0) if agitado else 0.75, peso)
	cajado.rotation.x = -0.9 * braco_d.rotation.x if agitado else -0.6  # sempre com o cristal para cima
	braco_e.rotation.x = lerpf(braco_e.rotation.x, 2.6 - 0.5 * sin(_tempo * 14.0) if agitado else 0.5, peso)


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	cajado.rotation.x = -0.1
	if _soco <= 0.0:
		return
	var t := 1.0 - _soco
	var ativo := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.8, 1.0, t))
	match _golpe_atual:
		"f":
			braco_e.rotation.x = lerpf(3.0, 0.9, smoothstep(0.25, 0.5, t)) * ativo
		"construir":
			braco_e.rotation.x = (2.7 + 0.3 * sin(_tempo * 20.0)) * ativo
			braco_d.rotation.x = (2.7 - 0.3 * sin(_tempo * 20.0)) * ativo
			cajado.rotation.x = -0.9 * braco_d.rotation.x
			tronco.position.y += absf(sin(_tempo * 10.0)) * 0.08 * ativo
