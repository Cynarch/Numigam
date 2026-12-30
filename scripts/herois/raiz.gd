extends "res://scripts/herois/conjurador.gd"


func configurar() -> void:
	firmeza = 0.3
	golpes.basico = ataque(31, 7.5, 0.65, {"largura": 0.86, "cura": 6})
	golpes.lanca = secundario({"todos": true, "lentidao": 1.0, "tempo_lentidao": 1.0})
	golpes.pacto = ataque(0, 6.0, recarga_1, {"escudo": 47, "tempo_escudo": 4.0})
	golpes.algemas = ataque(19, 6.5, recarga_2, {"forma": "area", "puxa": true})
	golpes.escarlate = ataque(35, 7.5, 10.0, {"forma": "area", "zona": {
		"tipo": "sagrado", "nos_pes": true, "raio": 7.5, "tempo": duracao_ultimate,
		"escudo": 82, "ritmo": 5, "lentidao": 0.32, "cor": cor_ultimate}})
