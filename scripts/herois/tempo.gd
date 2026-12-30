extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	espera_regenerar *= 5.0 / 6.0
	golpes.basico = ataque(21, 18, 0.46, {"lentidao": 0.16, "tempo_lentidao": 0.55})
	golpes.lanca = secundario({"flutua": 0.95})
	golpes.pacto = protecao(19, {"tempo": 4.0, "embalo": 1.3, "furia": 1.18},
		{"tempo": 4.0, "embalo": 1.18, "furia": 1.1})
	golpes.algemas = ataque(0, 17.0, recarga_2, {"zona": {"tipo": "leve", "nos_pes": false,
		"raio": 4.2, "tempo": 4.5, "gravidade": 0.54, "lentidao": 0.39, "cor": cor_ultimate}})
	golpes.escarlate = ataque(38, 8, 10.0, {"forma": "area", "lentidao": 1.0,
		"tempo_lentidao": 1.6, "apoio": {"raio": 8, "tempo": 5.0, "embalo": 1.35}})
