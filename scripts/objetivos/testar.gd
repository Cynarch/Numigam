extends Node
## Abre uma partida com bots na pista de teste (F6). Não faz parte do menu.

@export var objetivo := "ponto"
@export var formato := 3


func _ready() -> void:
	Sessao.carregar()
	Sessao.modo = Sessao.Modo.BOT
	Sessao.chefe = false
	Sessao.formato = formato
	Sessao.mapa = "res://cenas/objetivos/pista_de_teste.tscn"
	Sessao.objetivo = objetivo
	get_tree().change_scene_to_file.call_deferred("res://cenas/jogo.tscn")
