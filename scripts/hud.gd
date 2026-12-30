class_name HUD
extends CanvasLayer
## Mira, munição, vida, habilidades, avisos de abate, placar e menu de pausa.

@onready var acerto: Control = %Acerto

var pausado := false
var _tween_acerto: Tween
var _tween_dano: Tween
var _tween_faixa: Tween
var _renasce_em := 0.0
var _estilo_borda: StyleBoxFlat
var _causa_morte := ""
var _troca_aliados := 0.0
var _troca_placar := 0.0
var _clarao: ColorRect
var _metronomo: Metronomo


var _passiva: IconeHabilidade
var placas := preload("res://scripts/placas.gd").new()
var _fps := Label.new()
var _inicio_amostra: int
var _quadros := 0
var _amostras_lentas := 0
var _amostras_rapidas := 0
var _escala_original: float
var _qualidade_reduzida := 0


func _preparar_fps() -> void:
	_fps.name = "FPS"
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps.add_theme_font_size_override("font_size", 18)
	_fps.add_theme_color_override("font_color", Color.WHITE)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 5)
	add_child(_fps)
	_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps.offset_left = -150
	_fps.offset_right = -20
	_fps.offset_top = 10
	_fps.offset_bottom = 40
	%Avisos.offset_top = 46
	_escala_original = get_viewport().scaling_3d_scale
	_inicio_amostra = Time.get_ticks_msec()


func _atualizar_fps() -> void:
	_quadros += 1
	var agora := Time.get_ticks_msec()
	var tempo := agora - _inicio_amostra
	if tempo < 500:
		return
	var fps := 1000.0 * _quadros / tempo
	_fps.text = "%d FPS" % roundi(fps)
	_quadros = 0
	_inicio_amostra = agora
	# Só reduz o cenário 3D após queda sustentada. A mira e o HUD ficam nítidos.
	if get_tree().paused or not DisplayServer.window_is_focused():
		_amostras_lentas = 0
		_amostras_rapidas = 0
		return
	# O intervalo entre trocas evita reconstruir os buffers a cada oscilação.
	_amostras_lentas = _amostras_lentas + 1 if fps < 48 else 0
	_amostras_rapidas = _amostras_rapidas + 1 if fps > 58 else 0
	if _amostras_lentas >= 3 and _qualidade_reduzida < 2:
		_ajustar_custo(_qualidade_reduzida + 1)
	elif _amostras_rapidas >= 24 and _qualidade_reduzida > 0:
		_ajustar_custo(_qualidade_reduzida - 1)


func _ajustar_custo(nivel: int) -> void:
	_amostras_lentas = 0
	_amostras_rapidas = 0
	_qualidade_reduzida = nivel
	var escala: float = [_escala_original, 0.8, 0.62][nivel]
	get_viewport().scaling_3d_scale = minf(_escala_original, escala)
	var mapa := get_parent().get_node_or_null("Mapa/Luzes")
	if mapa:
		for luz in mapa.get_children():
			if luz is OmniLight3D and (luz.name.begins_with("Tochas") or luz.name.begins_with("Vitral")):
				luz.visible = nivel == 0
	if ModeloHeroi.economizar_passes != (nivel > 0):
		ModeloHeroi.economizar_passes = nivel > 0
		get_tree().call_group("modelos_ativos", "_vestir")


func _exit_tree() -> void:
	ModeloHeroi.economizar_passes = false
	get_viewport().scaling_3d_scale = _escala_original


func _ready() -> void:
	add_child(placas)
	move_child(placas, 0)
	_preparar_fps()
	_fps.add_theme_font_override("font", preload("res://fontes/BarlowCondensed-SemiBold.ttf"))
	acerto.modulate.a = 0.0
	%Pausa.visible = false
	_estilo_borda = %BordaUltimate.get_theme_stylebox("panel").duplicate()
	%BordaUltimate.add_theme_stylebox_override("panel", _estilo_borda)
	%Placar.visible = false
	%Morte.visible = false
	%Dano.modulate.a = 0.0
	%Resumo.visible = Sessao.modo != Sessao.Modo.TREINO
	%Sensibilidade.value = Sessao.sensibilidade
	_mudar_sensibilidade(Sessao.sensibilidade)
	%Sensibilidade.value_changed.connect(_mudar_sensibilidade)
	%Volume.value = Sessao.volume
	_mudar_volume(Sessao.volume)
	%Volume.value_changed.connect(_mudar_volume)
	%BotaoContinuar.pressed.connect(_pausar.bind(false))
	%BotaoMenu.pressed.connect(func() -> void: (get_parent() as Jogo).sair())


func _process(delta: float) -> void:
	_atualizar_fps()
	_troca_aliados -= delta
	if _troca_aliados <= 0.0:
		_troca_aliados = 0.15
		_mostrar_aliados()
	_mostrar_chefe()
	%Placar.visible = Input.is_action_pressed("placar") and not pausado
	if %Placar.visible:
		_troca_placar -= delta
		if _troca_placar <= 0.0:
			_troca_placar = 0.2
			_montar_placar()
	else:
		_troca_placar = 0.0
	if %Morte.visible and not get_tree().paused:
		_renasce_em = maxf(_renasce_em - delta, 0.0)
		%TextoMorte.text = "%s\nRenascendo em %d..." % [_causa_morte, ceili(_renasce_em)]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausar"):
		_pausar(not pausado)
	elif evento.is_action_pressed("tela_cheia"):
		var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _pausar(valor: bool) -> void:
	pausado = valor
	if Sessao.modo == Sessao.Modo.BOT:
		get_tree().paused = valor  # sozinho, dá para parar o jogo de verdade
	%Pausa.visible = valor
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if valor else Input.MOUSE_MODE_CAPTURED
	if not valor:
		Sessao.salvar()


func _mudar_sensibilidade(valor: float) -> void:
	Sessao.sensibilidade = valor
	%TextoSensibilidade.text = "Sensibilidade do mouse: %.2f" % valor


func _mudar_volume(valor: float) -> void:
	Sessao.volume = valor
	Sons.ajustar_volume(valor)
	%TextoVolume.text = "Volume: %d%%" % roundi(valor * 100.0)


## Tela branca que some aos poucos.
func cegar(tempo: float) -> void:
	if _clarao == null:
		_clarao = ColorRect.new()
		_clarao.set_anchors_preset(Control.PRESET_FULL_RECT)
		_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clarao)
		move_child(_clarao, 0)
	_clarao.color = Color(1, 1, 0.94, 1)
	var t := _clarao.create_tween()
	t.tween_interval(tempo * 0.6)
	t.tween_property(_clarao, "color:a", 0.0, tempo * 0.6)


func definir_status(texto: String) -> void:
	%Status.text = texto.to_upper()


func definir_municao(atual: int, total: int) -> void:
	%Municao.text = "%d / %d" % [atual, total]


func mostrar_recarga() -> void:
	%Municao.text = "Recarregando"


func marcar_acerto(critico: bool, derrotou := false) -> void:
	if _tween_acerto:
		_tween_acerto.kill()
	acerto.modulate = Color("ff5a4d") if critico else Color.WHITE
	_tween_acerto = create_tween()
	acerto.scale = Vector2.ONE * (1.7 if derrotou else 1.0)
	_tween_acerto.tween_property(acerto, "modulate:a", 0.0, 0.5 if derrotou else 0.25)


# -------------------------------------------------------- vida e placar

func definir_vida(atual: int, total: int, escudo: int, perdeu: bool) -> void:
	%Vitalidade.atualizar(atual, total, escudo)
	if perdeu:
		if _tween_dano:
			_tween_dano.kill()
		%Dano.modulate.a = 1.0
		_tween_dano = create_tween()
		_tween_dano.tween_property(%Dano, "modulate:a", 0.0, 0.45)


func definir_placar_times(p: Array[int]) -> void:
	var jogo := get_parent() as Jogo
	%PlacarTimes.visible = not jogo.contra_chefe and jogo.objetivo == null  # contra o chefe, o alto da tela é da vida dele
	%PontosAzul.text = "Azul  %d" % p[Jogo.AZUL]
	%PontosLaranja.text = "%d  Laranja" % p[Jogo.LARANJA]


## Vida do Lázaro no alto da tela, no modo PVE.
func _mostrar_chefe() -> void:
	var jogo := get_parent() as Jogo
	var lazaro := jogo.chefe() if jogo.contra_chefe else null
	%Chefe.visible = lazaro != null
	if lazaro:
		%VidaChefe.max_value = lazaro.heroi.vida_maxima
		%VidaChefe.value = lazaro.vida
		%TextoChefe.text = "Lázaro   %d / %d" % [lazaro.vida, lazaro.heroi.vida_maxima]
		%AvisoChefe.text = "Se cair, ele levanta uma vez" if lazaro.rede_carregada else "Última chance dele"


## Aviso grande no meio da tela, que some sozinho.
func mostrar_faixa(titulo: String, texto: String, cor: Color, tempo: float) -> void:
	%TituloFaixa.text = titulo
	%TituloFaixa.add_theme_color_override("font_color", cor)
	%TextoFaixa.text = texto
	%Faixa.modulate.a = 1.0
	%Faixa.visible = true
	if _tween_faixa:
		_tween_faixa.kill()
	_tween_faixa = create_tween()
	_tween_faixa.tween_interval(maxf(tempo - 0.6, 0.1))
	_tween_faixa.tween_property(%Faixa, "modulate:a", 0.0, 0.6)
	_tween_faixa.tween_callback(%Faixa.hide)


## Vida de cada aliado, no canto da tela.
func _mostrar_aliados() -> void:
	var jogo := get_parent() as Jogo
	var meu := jogo.meu_time()
	var lista := jogo.do_time(meu).filter(func(j: Jogador) -> bool: return not j.local()) if meu != 0 else []
	while %Aliados.get_child_count() > lista.size():
		%Aliados.get_child(-1).free()
	while %Aliados.get_child_count() < lista.size():
		%Aliados.add_child(%ModeloAliado.duplicate(Node.DUPLICATE_SCRIPTS))
		%Aliados.get_child(-1).visible = true
	for i in lista.size():
		var j: Jogador = lista[i]
		var linha: Control = %Aliados.get_child(i)
		linha.modulate.a = 0.45 if j.morto else 1.0
		linha.identificar(j.tipo, j.nome_exibido())
		linha.atualizar(j.vida, j.heroi.vida_maxima, j.escudo)


func anunciar_abate(autor: String, vitima: String, arma: String, time_autor := 0) -> void:
	var linha := Label.new()
	linha.add_theme_color_override("font_color", Jogo.CORES_TIMES[time_autor])
	linha.text = "%s    /    %s    /    %s" % [autor, arma.to_upper(), vitima]
	linha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_theme_font_size_override("font_size", 17)
	linha.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	linha.add_theme_constant_override("outline_size", 3)
	linha.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha.add_theme_stylebox_override("normal", %Status.get_theme_stylebox("normal"))
	%Avisos.add_child(linha)
	if %Avisos.get_child_count() > 5:
		%Avisos.get_child(0).queue_free()
	var t := linha.create_tween()
	t.tween_interval(4.5)
	t.tween_property(linha, "modulate:a", 0.0, 0.5)
	t.tween_callback(linha.queue_free)


func mostrar_morte(autor: String, arma: String, espera: float) -> void:
	_causa_morte = "%s derrotou você (%s)" % [autor, arma]
	_renasce_em = espera
	%Morte.visible = true


func esconder_morte() -> void:
	%Morte.visible = false


func _montar_placar() -> void:
	var tabela: GridContainer = %Tabela
	for antigo in tabela.get_children():
		antigo.free()
	var lista := (get_parent() as Jogo).jogadores.get_children()
	lista.sort_custom(func(a: Jogador, b: Jogador) -> bool:
		if a.time != b.time:
			return a.time < b.time
		return a.abates > b.abates or (a.abates == b.abates and a.mortes < b.mortes))
	for titulo: String in ["Jogador", "Abates", "Mortes"]:
		_celula(tabela, titulo, Color("8b97a5"))
	for j: Jogador in lista:
		var cor := Color("ffc93c") if j.local() else Jogo.CORES_TIMES[j.time]
		_celula(tabela, j.nome_exibido(), cor)
		_celula(tabela, str(j.abates), cor)
		_celula(tabela, str(j.mortes), cor)


func _celula(tabela: GridContainer, texto: String, cor: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size.x = 260 if tabela.get_child_count() % 3 == 0 else 100
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if tabela.get_child_count() % 3 == 0 else HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", cor)
	tabela.add_child(l)


## Ajusta a tela ao herói escolhido.
func configurar_heroi(h: Heroi) -> void:
	%Vitalidade.identificar(h.jogador.tipo, h.nome)
	if not _passiva:
		_passiva = IconeHabilidade.new()
		_passiva.simbolo = IconeHabilidade.Simbolo.CLARAO
		_passiva.cor = Color("ffcb5f")
		_passiva.tecla = "PASSIVA"
		_passiva.size = Vector2(72, 88)
		_passiva.position = Vector2(345, 0)
		_passiva.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%Vitalidade.add_child(_passiva)
	_passiva.visible = h is Alwin
	var icones: Array[IconeHabilidade] = [%IconeMelee, %Icone1, %Icone2, %IconeUltimate]
	for i in icones.size():
		icones[i].simbolo = h.simbolos[i]
		icones[i].tecla = [h.nome_tecla(h.tecla_melee), h.nome_tecla(h.tecla_1), h.nome_tecla(h.tecla_2), h.tecla_ultimate][i]
		icones[i].queue_redraw()
	%Municao.visible = h.usa_arma
	%Recurso.visible = h.recurso >= 0.0
	%TextoRecurso.text = h.nome_recurso
	if h is Jekel and _metronomo == null:
		_metronomo = Metronomo.new()
		_metronomo.set_anchors_preset(Control.PRESET_FULL_RECT)
		_metronomo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_metronomo)
		move_child(_metronomo, 0)
	if _metronomo:
		_metronomo.heroi = h as Jekel


## Atualiza os ícones das habilidades e a borda da ultimate.
func atualizar_heroi(h: Heroi) -> void:
	%Icone1.atualizar(1.0 - h.espera_1 / h.recarga_1, _segundos(h.espera_1))
	%Icone2.atualizar(1.0 - h.espera_2 / h.recarga_2, _segundos(h.espera_2))
	%IconeMelee.atualizar(1.0 - h.espera_melee / h.melee_recarga, _segundos(h.espera_melee) if h.melee_recarga > 2.0 else "")
	%Icone1.bloquear(not h.tem_recurso(0))
	%IconeMelee.bloquear(not h.tem_recurso(1))
	%Icone2.bloquear(not h.tem_recurso(2))
	%Recurso.value = h.recurso
	var aviso := "\n".join([h.aviso(), _estados(h.jogador)].filter(func(t: String) -> bool: return t != ""))
	placas.aliado_mirado = h.aliado_mirado
	%AliadoMirado.visible = aviso != ""
	%AliadoMirado.text = aviso
	%Forca.visible = h.carregando
	%Forca.value = minf(h.forca, 1.0)
	%Forca.self_modulate = Color("ffd23c") if h.forca >= 1.0 else Color.WHITE
	%Resumo.text = "ABATES   %d      /      MORTES   %d" % [h.jogador.abates, h.jogador.mortes]
	if h is Alwin:
		var solar: bool = h.sol > 0
		_passiva.tecla = "SOL" if solar else "PASSIVA"
		_passiva.atualizar(1.0 - h.espera_sol / h.recarga_sol, _segundos(h.sol if solar else h.espera_sol), solar)
		var simbolo := IconeHabilidade.Simbolo.CLARAO if solar else IconeHabilidade.Simbolo.ESFERA
		if %IconeUltimate.simbolo != simbolo or %IconeUltimate.cor != (Alwin.LUZ if solar else Alwin.SANGUE):
			%IconeUltimate.simbolo = simbolo
			%IconeMelee.simbolo = IconeHabilidade.Simbolo.GRANADA if solar else IconeHabilidade.Simbolo.CURA
			%IconeUltimate.cor = Alwin.LUZ if solar else Alwin.SANGUE
			%IconeMelee.queue_redraw()
			%IconeUltimate.queue_redraw()
		%IconeUltimate.atualizar(h.energia if h.esfera else h.carga / 100.0, "%d%%" % roundi(h.energia * 100) if h.esfera else ("" if h.carga >= 100 else "%d%%" % floori(h.carga)), h.esfera)
		%BordaUltimate.visible = solar or h.esfera or h.jogador.escudo > 0
		_estilo_borda.border_color = Color(Alwin.SANGUE if h.esfera else Alwin.LUZ, 0.6)
		return
	if h.ultimate_restante > 0.0:
		%IconeUltimate.atualizar(h.ultimate_restante / h.duracao_ultimate, _segundos(h.ultimate_restante), true)
	else:
		%IconeUltimate.atualizar(h.carga / 100.0, "" if h.carga >= 100.0 else "%d%%" % floori(h.carga))
	%BordaUltimate.visible = h.ultimate_restante > 0.0 or h.jogador.escudo > 0
	_estilo_borda.border_color = Color(1.0, 0.8, 0.25, 0.6) if h.jogador.escudo > 0 else Color(h.cor_ultimate, 0.55)


## O que os outros fizeram com você: música, maldição, gravidade.
func _estados(j: Jogador) -> String:
	var lista: Array[String] = []
	if j.oculto:
		lista.append("Invisível")
	if j.dancando:
		lista.append("Dançando!")
	if j.gravidade < 0.0:
		lista.append("Flutuando!")
	elif j.gravidade < 1.0:
		lista.append("Leve: pule mais alto")
	if j.amaldicoado:
		lista.append("Amaldiçoado")
	if j.embalo > 1.0:
		lista.append("Velocidade +%d%%" % roundi((j.embalo - 1.0) * 100.0))
	if j.furia > 1.0:
		lista.append("Dano +%d%%" % roundi((j.furia - 1.0) * 100.0))
	return "   ".join(lista)


func _segundos(valor: float) -> String:
	return "" if valor <= 0.0 else str(ceili(valor))
