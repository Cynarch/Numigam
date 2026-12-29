class_name Metronomo
extends Control
## Anel que fecha sobre a mira a cada batida da música do Jekel Fusion.

const ALVO := 26.0
var heroi: Jekel


func _process(_delta: float) -> void:
	visible = heroi != null and is_instance_valid(heroi) and not heroi.jogador.morto
	if visible:
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var cor := Jekel.CORES[heroi.musica]
	var brilho := heroi.acertou_batida
	draw_arc(c, ALVO, 0, TAU, 48, Color(cor, 0.35 + 0.65 * brilho), 2.5 + 4.0 * brilho, true)
	draw_arc(c, ALVO + 44.0 * (1.0 - heroi.fase()), 0, TAU, 48, Color(cor, heroi.fase() * 0.9), 3.0, true)
	for i in 4:
		var p := c + Vector2(-24.0 + i * 16.0, ALVO + 26.0)
		if i < heroi.combo:
			draw_circle(p, 5.0, cor)
		else:
			draw_arc(p, 4.5, 0, TAU, 16, Color(1, 1, 1, 0.5), 1.5, true)
