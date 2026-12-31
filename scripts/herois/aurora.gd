extends "res://scripts/herois/conjurador.gd"

var nota := 0


func configurar() -> void:
	golpes.basico = ataque(22,20,0.5,{"todos":true})
	golpes.lanca = secundario({"todos":true,"largura":0.86,"rompe":true})
	golpes.pacto = protecao(20,{"tempo":3,"embalo":1.25},{"tempo":2,"embalo":1.3})
	golpes.pacto.cura_aliado = 65
	golpes.algemas = ataque(8,6,recarga_2,{"forma":"area","danca":1.2})
	golpes.escarlate = ataque(0,11,10,{"limpa":true,"cura_area":65,"apoio":{"raio":11,"tempo":6,"furia":1.27}})


func reiniciar() -> void:
	super()
	nota = 0


func iniciar_basico() -> String:
	nota = (nota + 1) % 3
	return "basico:coro" if nota == 0 else "basico"


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	var g := super(tipo,em_ultimate)
	if tipo == "basico:coro":
		g.cura_area = 22
		g.raio_cura = 7
	return g


func aviso() -> String:
	return "NOTA  %d / 3" % (nota + 1)
