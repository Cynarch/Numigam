class_name ModeloPebe
extends ModeloPesado
## O golem com o gnomo sentado no ombro.

@onready var gnomo: ModeloGnomo = $Tronco/Gnomo


func animar(velocidade: Vector3, no_chao: bool, mira: float, em_ultimate: bool, delta: float) -> void:
	super(velocidade, no_chao, mira, em_ultimate, delta)
	gnomo.sentar(em_ultimate, mira, delta)
