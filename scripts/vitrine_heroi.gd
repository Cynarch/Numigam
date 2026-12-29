extends Node3D
## Gira o herói escolhido na tela do menu.

var _modelo: ModeloHeroi


func mostrar(heroi: String, cor: Color) -> void:
	var giro := PI - 0.5
	if _modelo:
		giro = _modelo.rotation.y
		_modelo.queue_free()
	_modelo = (load(Sessao.HEROIS[heroi].modelo) as PackedScene).instantiate()
	_modelo.rotation.y = giro
	add_child(_modelo)
	pintar(cor)


## Mostra o herói e o aro do palco na cor do time.
func pintar(cor: Color) -> void:
	$Aro.mesh.material.albedo_color = cor
	if _modelo:
		_modelo.pintar(cor)


func _process(delta: float) -> void:
	if _modelo:
		_modelo.rotate_y(delta * 0.6)
		_modelo.animar(Vector3.ZERO, true, 0.0, false, delta)
