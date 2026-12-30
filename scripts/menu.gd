extends Control
## Menu principal, em quatro telas: início, jogar (modo, formato e time), heróis e opções.

const DICA_HABILIDADES := "Passe o mouse em uma habilidade para ver o que ela faz."
const DICA_CHEFE := "Quatro heróis contra o Lázaro gigante, que chama mini-Lázaros sem parar. Se os quatro caírem juntos, é derrota."
const FUNCOES := {"tank": "TANK", "dps": "DPS", "suporte": "SUPORTE"}
const DICAS := {
	Sessao.Modo.TREINO: "Sem adversários. Bom para testar as habilidades nos alvos.",
	Sessao.Modo.BOT: "",
	Sessao.Modo.HOST: "Seus amigos entram pelo IP que aparece no canto da sua tela.",
	Sessao.Modo.CLIENTE: "O formato e o objetivo são de quem criou. O time só vale em 3 x 3 e 6 x 6.",
}
const DICAS_OBJETIVO := {
	"ponto": "Ponto: fiquem no centro da arena até somar 100%.",
	"carga": "Porto do Sol • Escolte o Cofre Solar até o portão. Depois, os times trocam de lado.",
}

## Onde o herói 3D aparece em cada tela (esquerda, topo, direita, base), de 0 a 1. Fora da lista, ele some.
const LUGAR_DO_HEROI := {
	"TelaHerois": Vector4(0.395, 0.11, 0.705, 0.93),
	"TelaOpcoes": Vector4(0.48, 0.06, 0.98, 0.97),
}

var _tela := ""
var _voltar_para := "TelaInicio"  # para onde a tela de heróis volta
var _animacao: Tween

@onready var campo_nome: LineEdit = %CampoNome
@onready var campo_ip: LineEdit = %CampoIP
@onready var aviso: Label = %Aviso
@onready var adversario: OptionButton = %Adversario
@onready var _modos := {
	Sessao.Modo.TREINO: %ModoTreino, Sessao.Modo.BOT: %ModoBots,
	Sessao.Modo.HOST: %ModoCriar, Sessao.Modo.CLIENTE: %ModoEntrar}
@onready var _pve := {Sessao.Modo.BOT: %PveBots, Sessao.Modo.HOST: %PveOnline}
@onready var _formatos := {1: %Formato1, 3: %Formato3, 6: %Formato6}
@onready var _objetivos := {"ponto": %ObjetivoPonto, "carga": %ObjetivoCarga}
@onready var _times := {0: %TimeQualquer, Jogo.AZUL: %TimeAzul, Jogo.LARANJA: %TimeLaranja}


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sessao.carregar()
	campo_nome.text = Sessao.nome
	campo_ip.text = Sessao.ip
	aviso.text = Sessao.aviso
	Sessao.aviso = ""
	for m: Sessao.Modo in _modos:
		_modos[m].pressed.connect(_escolher_modo.bind(m))
	%ModoChefe.pressed.connect(_escolher_chefe.bind(Sessao.Modo.BOT))
	for m: Sessao.Modo in _pve:
		_pve[m].pressed.connect(_escolher_chefe.bind(m))
	for f: int in _formatos:
		_formatos[f].pressed.connect(_escolher_formato.bind(f))
	for o: String in _objetivos:
		_objetivos[o].pressed.connect(_escolher_objetivo.bind(o))
	for t: int in _times:
		_times[t].pressed.connect(_escolher_time.bind(t))
	%BotaoJogar.pressed.connect(_jogar)
	campo_ip.text_submitted.connect(func(_t: String) -> void: _jogar())
	%BotaoSair.pressed.connect(_sair)
	%IrJogar.pressed.connect(_abrir.bind("TelaJogar"))
	%IrHerois.pressed.connect(_abrir.bind("TelaHerois"))
	%IrOpcoes.pressed.connect(_abrir.bind("TelaOpcoes"))
	%TrocarHeroi.pressed.connect(_abrir.bind("TelaHerois"))
	for b: Button in [%VoltarJogar, %VoltarHerois, %VoltarOpcoes, %ConfirmarHeroi]:
		b.pressed.connect(_voltar)
	for b: Button in %Opcoes.get_children():
		b.mouse_entered.connect(_destacar.bind(b))
		b.focus_entered.connect(_destacar.bind(b))
	_destacar(%IrJogar)
	%Volume.value = Sessao.volume
	Sons.ajustar_volume(Sessao.volume)
	%Volume.value_changed.connect(_mudar_volume)
	Sons.musica(self, "musica_menu", -5.0)

	# Um retrato por herói e uma opção de adversário para cada um.
	adversario.add_item("Aleatório")
	adversario.set_item_metadata(0, "")
	var grupo := ButtonGroup.new()
	for id: String in Sessao.HEROIS:
		%Herois.get_node("%s/Linha" % Sessao.HEROIS[id].funcao).add_child(_criar_cartao(id, grupo))
		adversario.add_item(Sessao.HEROIS[id].nome)
		adversario.set_item_metadata(adversario.item_count - 1, id)
		if id == Sessao.heroi_bot:
			adversario.select(adversario.item_count - 1)
	resized.connect(_ajustar_fundo)
	_ajustar_fundo()
	if Sessao.chefe:
		_escolher_chefe(Sessao.modo)
	else:
		_escolher_modo(Sessao.modo)
	_escolher_formato(Sessao.formato)
	_escolher_objetivo(Sessao.objetivo)
	_escolher_time(Sessao.time)
	_escolher_heroi(Sessao.heroi)
	# Se a partida acabou com um aviso (conexão perdida, por exemplo), abre onde ele aparece.
	_abrir("TelaJogar" if aviso.text != "" else "TelaInicio")
	for b: Button in find_children("*", "Button", true, false) + %Herois.find_children("*", "Button", true, false):
		if b.mouse_entered.is_connected(_passar):
			continue
		b.mouse_entered.connect(_passar)
		b.pressed.connect(func() -> void: Sons.na_tela(self, "clique", -6.0))


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausar") and _tela != "TelaInicio":
		_voltar()
		get_viewport().set_input_as_handled()


func _abrir(nome: String) -> void:
	if nome == "TelaHerois":
		_voltar_para = _tela
	_tela = nome
	for t: Control in [%TelaInicio, %TelaJogar, %TelaHerois, %TelaOpcoes]:
		t.visible = t.name == nome
	%Vitrine.visible = LUGAR_DO_HEROI.has(nome)
	if %Vitrine.visible:
		var r: Vector4 = LUGAR_DO_HEROI[nome]
		%Vitrine.anchor_left = r.x
		%Vitrine.anchor_top = r.y
		%Vitrine.anchor_right = r.z
		%Vitrine.anchor_bottom = r.w
		%Fundo.material.set_shader_parameter("foco", Vector2((r.x + r.z) / 2.0, 0.5))
	%Fundo.material.set_shader_parameter("escuro", 0.0 if nome == "TelaInicio" else 0.85)
	%Fundo.material.set_shader_parameter("luz_do_time", 0.0 if nome == "TelaInicio" else 0.16)
	# A tela nova entra deslizando da esquerda.
	if _animacao:
		_animacao.kill()
	var tela: Control = get_node("%" + nome)
	tela.modulate.a = 0.0
	tela.position.x = -40.0
	_animacao = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_animacao.tween_property(tela, "modulate:a", 1.0, 0.2)
	_animacao.tween_property(tela, "position:x", 0.0, 0.25)


func _voltar() -> void:
	_abrir(_voltar_para if _tela == "TelaHerois" else "TelaInicio")


func _sair() -> void:
	_guardar()
	get_tree().quit()


## A opção escolhida na tela inicial fica maior, branca e com uma brasa de cada lado.
func _destacar(escolhida: Button) -> void:
	for b: Button in %Opcoes.get_children():
		var sim := b == escolhida
		b.add_theme_font_size_override("font_size", 28 if sim else 21)
		if sim:
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_focus_color", Color.WHITE)
		else:
			b.remove_theme_color_override("font_color")
			b.remove_theme_color_override("font_focus_color")
		b.get_node("BrasaE").visible = sim
		b.get_node("BrasaD").visible = sim


func _passar() -> void:
	Sons.na_tela(self, "passar", -14.0)


func _mudar_volume(valor: float) -> void:
	Sessao.volume = valor
	Sons.ajustar_volume(valor)


func _ajustar_fundo() -> void:
	%Fundo.material.set_shader_parameter("proporcao", size.x / maxf(size.y, 1.0))


func _criar_cartao(id: String, grupo: ButtonGroup) -> Button:
	var cor: Color = Sessao.HEROIS[id].cor
	var b := Button.new()
	b.name = id
	b.toggle_mode = true
	b.button_group = grupo
	b.theme_type_variation = "Cartao"
	b.custom_minimum_size = Vector2(55, 88)
	b.tooltip_text = Sessao.HEROIS[id].nome
	for estado: String in ["pressed", "hover_pressed"]:
		var caixa := StyleBoxFlat.new()
		caixa.bg_color = Color(cor.darkened(0.55), 0.95)
		caixa.border_color = cor
		caixa.set_border_width_all(3)
		caixa.set_corner_radius_all(0)
		b.add_theme_stylebox_override(estado, caixa)
	b.pressed.connect(_escolher_heroi.bind(id))
	var foto := TextureRect.new()
	foto.texture = load("res://imagens/herois/%s.png" % id)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(foto)
	foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foto.offset_left = 4
	foto.offset_right = -4
	foto.offset_top = 4
	foto.offset_bottom = -23
	var nome := Label.new()
	nome.text = Sessao.HEROIS[id].nome.get_slice(" ", 0)
	nome.add_theme_font_size_override("font_size", 14 if nome.text.length() <= 8 else 12)
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nome)
	nome.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	nome.offset_top = -26
	nome.offset_bottom = -3
	return b


func _escolher_modo(modo: Sessao.Modo) -> void:
	Sessao.modo = modo
	Sessao.chefe = false
	_modos[modo].button_pressed = true
	aviso.visible = aviso.text != ""
	_liberar_lazaro()
	_mostrar_opcoes()


## Modo PVE, sozinho (BOT) ou online (HOST). Quem entra na partida de um amigo usa "Entrar online".
func _escolher_chefe(modo: Sessao.Modo) -> void:
	Sessao.modo = modo
	Sessao.chefe = true
	%ModoChefe.button_pressed = true
	_pve[modo].button_pressed = true
	aviso.visible = aviso.text != ""
	_liberar_lazaro()
	_mostrar_opcoes()


## Contra o chefe, ninguém joga de Lázaro.
func _liberar_lazaro() -> void:
	var cartao: Button = %Herois.get_node("%s/Linha/%s" % [Sessao.HEROIS[Jogo.CHEFE].funcao, Jogo.CHEFE])
	cartao.disabled = Sessao.chefe
	cartao.modulate = Color(0.45, 0.45, 0.45) if Sessao.chefe else Color.WHITE
	cartao.tooltip_text = "Lázaro é o chefe neste modo" if Sessao.chefe else Sessao.HEROIS[Jogo.CHEFE].nome
	if Sessao.chefe and Sessao.heroi == Jogo.CHEFE:
		_escolher_heroi("faisca")


func _escolher_formato(formato: int) -> void:
	Sessao.formato = formato
	_formatos[formato].button_pressed = true
	_mostrar_opcoes()


func _escolher_objetivo(objetivo: String) -> void:
	Sessao.objetivo = objetivo
	_objetivos[objetivo].button_pressed = true
	_mostrar_opcoes()


func _escolher_time(time: int) -> void:
	Sessao.time = time
	_times[time].button_pressed = true
	_mostrar_opcoes()


## Só aparece o que faz sentido no modo escolhido.
func _mostrar_opcoes() -> void:
	var cria := not Sessao.chefe and Sessao.modo in [Sessao.Modo.BOT, Sessao.Modo.HOST]
	%BlocoFormato.visible = cria
	%BlocoObjetivo.visible = cria and Sessao.formato > 1
	%BlocoIP.visible = Sessao.modo == Sessao.Modo.CLIENTE
	%BlocoPve.visible = Sessao.chefe
	%BlocoAdversario.visible = cria and Sessao.modo == Sessao.Modo.BOT and Sessao.formato == 1
	%BlocoTime.visible = _usa_time()
	%Dica.text = DICAS[Sessao.modo]
	if Sessao.chefe:
		%Dica.text = DICA_CHEFE + ("\n" + DICAS[Sessao.modo] if Sessao.modo == Sessao.Modo.HOST else "")
	elif cria and Sessao.formato == 1:
		%Dica.text = (%Dica.text + "  Em 3 x 3 e 6 x 6 você escolhe o objetivo e o time.").strip_edges()
	elif cria:
		%Dica.text = (%Dica.text + "  " + DICAS_OBJETIVO[Sessao.objetivo]).strip_edges()
	%Dica.visible = %Dica.text != ""
	var cor := _cor_do_time()
	%Fundo.material.set_shader_parameter("cor", cor)
	%Palco.pintar(cor)


func _usa_time() -> bool:
	return Sessao.modo == Sessao.Modo.CLIENTE or not Sessao.chefe and Sessao.modo != Sessao.Modo.TREINO and Sessao.formato > 1


func _cor_do_time() -> Color:
	return Jogo.CORES_TIMES[Sessao.time] if _usa_time() and Sessao.time != 0 else Jogo.CORES[0]


func _escolher_heroi(id: String) -> void:
	Sessao.heroi = id
	var dados: Dictionary = Sessao.HEROIS[id]
	(%Herois.get_node("%s/Linha/%s" % [dados.funcao, id]) as Button).button_pressed = true
	%Palco.mostrar(id, _cor_do_time())
	%NomeHeroi.text = dados.nome.to_upper()
	%NomeHeroi.add_theme_color_override("font_color", dados.cor)
	%FuncaoHeroi.text = dados.resumo
	%HeroiJogar.text = dados.nome
	%RetratoJogar.texture = load("res://imagens/herois/%s.png" % id)
	_mostrar_habilidades(id, dados.cor)


func _mostrar_habilidades(id: String, cor: Color) -> void:
	for velha in %ListaHabilidades.get_children():
		velha.free()
	_explicar("", DICA_HABILIDADES, Color("a9a294"))
	for h: Array in Habilidades.TEXTOS[id]:
		%ListaHabilidades.add_child(_criar_linha(h[0], h[1], h[2], cor))


## Uma habilidade: a tecla e o nome. Passar o mouse mostra a explicação embaixo da lista.
func _criar_linha(tecla: String, nome: String, explicacao: String, cor: Color) -> PanelContainer:
	var linha := PanelContainer.new()
	linha.name = tecla
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.0)
	normal.set_corner_radius_all(0)
	normal.set_content_margin_all(4)
	var realce: StyleBoxFlat = normal.duplicate()
	realce.bg_color = Color(cor, 0.22)
	linha.add_theme_stylebox_override("panel", normal)
	linha.mouse_entered.connect(func() -> void:
		linha.add_theme_stylebox_override("panel", realce)
		_explicar(nome, explicacao, cor)
		_passar())
	linha.mouse_exited.connect(func() -> void:
		linha.add_theme_stylebox_override("panel", normal)
		_explicar("", DICA_HABILIDADES, Color("a9a294")))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(fila)
	var selo := Label.new()
	selo.text = tecla
	selo.custom_minimum_size = Vector2(66, 26)
	selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	selo.add_theme_font_size_override("font_size", 14)
	selo.add_theme_color_override("font_color", Color("0c0b0a") if tecla in ["Q", "Auto"] else cor)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = cor if tecla in ["Q", "Auto"] else Color(cor, 0.0 if tecla == "Passiva" else 0.16)
	caixa.set_corner_radius_all(0)
	selo.add_theme_stylebox_override("normal", caixa)
	fila.add_child(selo)
	var titulo := Label.new()
	titulo.text = nome
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(titulo)
	return linha


func _explicar(nome: String, texto: String, cor: Color) -> void:
	%NomeHabilidade.text = nome
	%NomeHabilidade.visible = nome != ""
	%NomeHabilidade.add_theme_color_override("font_color", cor)
	%TextoHabilidade.text = texto
	%TextoHabilidade.modulate.a = 1.0 if nome != "" else 0.6


## Passa o que está nas telas para a Sessao e salva.
func _guardar() -> void:
	var nome := campo_nome.text.strip_edges()
	Sessao.nome = nome if nome != "" else "Jogador"
	Sessao.ip = campo_ip.text.strip_edges()
	Sessao.heroi_bot = str(adversario.get_selected_metadata())
	Sessao.salvar()


func _jogar() -> void:
	_guardar()
	if Sessao.modo == Sessao.Modo.CLIENTE and Sessao.ip == "":
		aviso.text = "Digite o IP de quem criou a partida."
		aviso.show()
		return
	Sons.na_tela(get_tree().root, "comecar", -6.0)
	get_tree().change_scene_to_file("res://cenas/jogo.tscn")
