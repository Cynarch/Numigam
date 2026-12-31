extends "res://scripts/herois/conjurador.gd"

func configurar() -> void:
	resistencia = 0.75
	golpes.basico = ataque(48,4.3,0.66,{"largura":0.95,"empurrao":4,"momento":0.38})
	golpes.lanca = secundario({"dano":0,"momento":0.08,"apara":{"tempo":1.6,"dano":25,"tontura":0.75}})
	golpes.pacto = protecao(18,{"limpa":true,"escudo":62,"tempo":5},{"escudo":55,"tempo":3})
	golpes.pacto.elo = 5.0
	golpes.algemas = ataque(29,4,recarga_2,{"forma":"area","empurrao":15,"momento":0.7,"impulso_local":Vector3(20,0,0.32)})
	golpes.escarlate = ataque(0,5.5,10,{"arena":5.5,"cor":cor_ultimate,"tempo_escudo":4.0,"escudo":85})


func _usar_habilidade_2() -> void:
	var j := jogador.aliado_na_mira(16)
	if j == null:
		super()
		return
	var d := j.global_position - jogador.global_position
	jogador.arrancar(d.limit_length(12.0) / 0.32,0.32)
	jogador.golpear("algemas")
