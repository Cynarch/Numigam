extends "res://scripts/herois/conjurador.gd"

var carta := 0
const NAIPES := ["Rubi", "Lua", "Estrela"]


func configurar() -> void:
	golpes.basico = ataque(27,18,0.48)
	golpes.lanca = secundario({"dano":54,"largura":0.78})
	golpes.pacto = ataque(19,5,recarga_1,{"forma":"area","cega":0.7,"empurrao":12})
	golpes.algemas = ataque(0,1,recarga_2,{"atravessa":true,"impulso_local":Vector3(22,0,0.24),"oculta":1.6,"momento":0.06})
	golpes.escarlate = ataque(0,15,10,{"escudo":58,"tempo_escudo":6,"so_eu":true})


func reiniciar() -> void:
	super()
	carta = 0


func iniciar_basico() -> String:
	var atual := carta
	carta = (carta + 1) % 3
	return "basico:%d" % atual


func _usar_melee() -> void:
	jogador.golpear("lanca:%d" % carta)


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	var g := super(tipo,em_ultimate)
	if tipo.begins_with("basico") or tipo.begins_with("lanca"):
		var n := tipo.get_slice(":",1).to_int()
		if n == 0 or em_ultimate:
			g.dano += 14
		if n == 1 or em_ultimate:
			g.merge({"lentidao":0.55,"tempo_lentidao":1.3})
		if n == 2 or em_ultimate:
			g.merge({"corrente":26,"cor":cor_ultimate})
	return g


func aviso() -> String:
	return "TRINCA" if jogador.rede_ultimate else NAIPES[carta]
