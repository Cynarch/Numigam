extends "res://scripts/herois/conjurador.gd"

var cortes := 0
var janela := 0.0


func configurar() -> void:
	golpes.basico = ataque(43, 3.7, 0.56, {"forma":"frente", "todos":true, "momento":0.43})
	golpes.lanca = secundario({"largura":0.8, "puxa":true})
	golpes.pacto = ataque(0, 1, recarga_1, {"apara":{"tempo":1.15, "dano":38, "tontura":0.2}})
	golpes.algemas = ataque(35, 3.8, recarga_2, {"forma":"area", "empurrao":13, "momento":0.58, "impulso_local":Vector3(23,0,0.27)})
	golpes.escarlate = ataque(0, 9, 10, {"escudo":65, "so_eu":true, "tempo_escudo":6})


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	janela -= delta
	if janela <= 0:
		cortes = 0
	super(delta, atacando)


func reiniciar() -> void:
	super()
	cortes = 0


func iniciar_basico() -> String:
	cortes = (cortes + 1) % 3
	janela = 1.3
	return "basico:onda" if cortes == 0 or jogador.rede_ultimate else "basico"


func dados_golpe(tipo: String, em_ultimate: bool) -> Dictionary:
	var g := super(tipo, em_ultimate)
	if tipo == "basico:onda":
		g.merge({"forma":"linha", "largura":1.2, "dano":61, "alcance":13, "cura":15 if em_ultimate else 0}, true)
	return g


func ajustar_dano_sofrido(dano: int) -> int:
	return roundi(dano * 0.88) if jogador.vida * 3 < vida_maxima else dano
