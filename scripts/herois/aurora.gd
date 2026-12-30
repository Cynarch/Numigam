extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	carga_por_segundo *= 1.3
	golpes.basico = ataque(23, 21, 0.49)
	golpes.lanca = secundario({"cega": 0.7})
	golpes.pacto = protecao(20, {"escudo": 90, "tempo": 3.8}, {"escudo": 58, "tempo": 3.8})
	golpes.algemas = ataque(0, 8.0, recarga_2, {"apoio": {"raio": 8.0, "tempo": 3.0, "furia": 1.17}})
	golpes.escarlate = ataque(0, 11, 10.0, {"escudo": 80, "tempo_escudo": 6.0,
		"limpa": true, "apoio": {"raio": 11.0, "tempo": 6.0, "furia": 1.27}})
