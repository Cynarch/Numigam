extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	passos_leves = true
	golpes.basico = ataque(32,4.2,0.35,{"largura":0.86,"costas":1.65,"emboscada":46})
	golpes.lanca = secundario({"lentidao":0.45,"tempo_lentidao":2.0})
	golpes.pacto = ataque(0,1,recarga_1,{"casca":{"escudo":48,"tempo":2.4}})
	golpes.algemas = ataque(0,1,recarga_2,{"atravessa":true,"impulso_local":Vector3(26,0,0.23),"oculta":1.8,"momento":0.06})
	golpes.escarlate = ataque(0,8,10,{"disfarce":3.0})


func apos_acerto(chave: String, _alvo: Node3D) -> void:
	if chave == "lanca":
		jogador.dar_estado(&"embalo",1.45,2)
