class_name BaseDoTime
extends Node3D
## Onde um time nasce. Coloque uma de cada lado no mapa, com a frente (-Z) virada para o campo.
## No modo carga, o ataque nasce na base A e a defesa na B, e os times trocam na segunda rodada.

@export_enum("A (Azul):1", "B (Laranja):2") var lado := 1


func pontos() -> Array[Node]:
	return find_children("*", "Marker3D", true, false)
