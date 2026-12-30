extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	passos_leves = true
	golpes.basico = ataque(32, 17, 0.52, {"emboscada": 22})
	golpes.lanca = secundario({"largura": 0.65, "corrente": 30, "cor": cor_ultimate})
	golpes.pacto = ataque(17, 5.2, recarga_1, {"forma": "area", "cega": 0.65, "empurrao": 8.0})
	golpes.algemas = ataque(0, 1.4, recarga_2, {"atravessa": true,
		"impulso_local": Vector3(23, 0, 0.23), "oculta": 1.8, "momento": 0.05})
	golpes.escarlate = ataque(78, 8.5, 10.0, {"forma": "area", "cega": 1.0,
		"apoio": {"raio": 8.5, "tempo": 4.0, "embalo": 1.27}})
