class_name PainelObjetivo
extends Control
## Parte da tela que mostra o objetivo: barra no alto e um marcador na direção da zona.

const MARGEM := 70.0
const ALTO := 30.0  # espaço para a linha de abates e mortes

var objetivo: Objetivo


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, ALTO))
	var x := size.x * 0.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 282, 1), Vector2(x + 282, 1),
		Vector2(x + 259, 56), Vector2(x - 259, 56)]), Color("091328ce"))
	objetivo.desenhar(self)
	texto(Vector2(size.x / 2.0, 82), objetivo.situacao(), 20, Color("ffd23c") if objetivo.prorrogacao else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	_marcador()


func _marcador() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or objetivo.fase == Objetivo.Fase.FIM:
		return
	var alvo := objetivo.centro() + Vector3.UP * 3.2
	var longe := camera.global_position.distance_to(objetivo.centro())
	if longe < objetivo.raio:
		return
	var p := camera.unproject_position(alvo)
	if camera.is_position_behind(alvo):
		p = Vector2(size.x - p.x, size.y - MARGEM)
	p = p.clamp(Vector2(MARGEM, 160.0), size - Vector2(MARGEM, MARGEM * 2.0))
	var cor := objetivo.cor_atual()
	var losango := PackedVector2Array([p + Vector2(0, -13), p + Vector2(13, 0), p + Vector2(0, 13), p + Vector2(-13, 0)])
	draw_colored_polygon(losango, Color(cor, 0.85))
	losango.append(losango[0])
	draw_polyline(losango, Color(0, 0, 0, 0.7), 2.0, true)
	texto(p + Vector2(0, 32), "%d m" % roundi(longe), 16, Color.WHITE)


## Texto centralizado, com contorno.
func texto(onde: Vector2, frase: String, tamanho: int, cor: Color) -> void:
	var fonte := preload("res://fontes/BarlowCondensed-SemiBold.ttf")
	var largura := fonte.get_string_size(frase, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var p := onde - Vector2(largura / 2.0, 0)
	draw_string_outline(fonte, p, frase, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 4, Color(0, 0, 0, 0.75))
	draw_string(fonte, p, frase, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func barra(r: Rect2, parte: float, cor: Color, da_direita := false) -> void:
	draw_rect(r.grow(2), Color(0.05, 0.08, 0.12, 0.8))
	var largura := r.size.x * clampf(parte, 0.0, 1.0)
	draw_rect(Rect2(r.end.x - largura if da_direita else r.position.x, r.position.y, largura, r.size.y), cor)
