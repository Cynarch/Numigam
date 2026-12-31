extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	firmeza = 0.3
	golpes.basico = ataque(39,3.6,0.52,{"forma":"frente","todos":true,"cura":6,"momento":0.36})
	golpes.lanca = secundario({"todos":true,"lentidao":1.0,"tempo_lentidao":1.0})
	golpes.pacto = ataque(0,6,recarga_1,{"cura_area":54})
	golpes.algemas = ataque(28,5,recarga_2,{"forma":"area","puxa":true,"impulso_local":Vector3(17,5,0.34),"momento":0.72})
	golpes.escarlate = ataque(57,7,10,{"forma":"area","subida":7,"escudo":100,"so_eu":true,"tempo_escudo":6})


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	var g := super(tipo,em_ultimate)
	if em_ultimate and tipo == "basico":
		g.merge({"alcance":5.5,"cura":17,"dano":54},true)
	if em_ultimate and tipo.begins_with("pacto"):
		g.merge({"escudo":75,"so_eu":true,"tempo_escudo":3})
	return g


func fator_velocidade(ult: bool) -> float:
	return velocidade * (1.28 if ult else 1.0)
