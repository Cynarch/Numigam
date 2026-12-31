extends Heroi
## As cinco chaves seguem as poses dos modelos. Os efeitos passam pelo árbitro
## de golpes de Jogo, inclusive escudos, estados e alvos escolhidos pelo jogador.
const ORDEM := ["basico", "lanca", "pacto", "algemas", "escarlate"]

var golpes := {}
var _intervalo := 0.0
var _apoio := false
var _procurar_em := 0.0
var item: MeshInstance3D
var mangas: Array[Node3D] = []
var _protegido: Jogador


func _ready() -> void:
	configurar()
	_apoio = Sessao.HEROIS[jogador.tipo].funcao == "suporte"
	var textos: Array = Habilidades.TEXTOS[jogador.tipo]
	for i in ORDEM.size():
		golpes[ORDEM[i]].arma = textos[i][1]
	if not jogador.local():
		return
	var bracadeira := _bracadeira()
	var pulseira := StandardMaterial3D.new()
	pulseira.albedo_color = cor_ultimate
	pulseira.metallic = 0.55
	for lado in ["MaoE", "MaoD"]:
		var luva := jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/" + lado)
		var manga := luva.get_node("Manga") as MeshInstance3D
		manga.mesh = bracadeira
		mangas.append(manga)
		luva.get_node("Gota").visible = false
		luva.get_node("Faixa").material_override = pulseira
	item = MeshInstance3D.new()
	item.mesh = load("res://modelos/%s/Arma.res" % jogador.tipo)
	jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/MaoD").add_child(item)
	item.position = Vector3(0, 0, -0.04)
	item.scale = Vector3.ONE * 0.55
	item.rotation = Vector3(-0.53, 0, -0.18)
	match jogador.tipo:
		"nimbo", "forja":
			item.rotation = Vector3(0.075, -0.05, 0)
			item.scale = Vector3.ONE * 0.86
		"aurora", "mirra", "vespa":
			item.scale = Vector3.ONE * 0.78
			item.rotation = Vector3(-0.14, -0.38, -0.1)


	if jogador.tipo in ["brasa", "onix", "boreal", "vespa", "mirra"]:
		item.rotate_object_local(Vector3.UP, PI)
	if jogador.tipo == "raiz":
		item.rotation = Vector3(0.35, 0, 0)
		item.scale = Vector3.ONE
	if jogador.tipo == "boreal":
		_escudo()


# Um perfil facetado por herói, compartilhado pelas duas mangas.
func _bracadeira() -> ImmediateMesh:
	var forma := ImmediateMesh.new()
	var liga := StandardMaterial3D.new()
	liga.vertex_color_use_as_albedo = true
	liga.vertex_color_is_srgb = true
	liga.metallic = 0.24
	liga.roughness = 0.43
	liga.cull_mode = BaseMaterial3D.CULL_DISABLED
	var base := cor_ultimate.darkened(0.68)
	var metal := Color("bfd9ed") if jogador.tipo in ["nimbo", "boreal", "vespa", "onix"] else Color("ecb65c")
	var alturas := [-0.324,-0.298,-0.284,-0.26,-0.244,-0.12,-0.105,-0.08,-0.06,0.324]
	var raios := [0.065,0.082,0.082,0.078,0.085,0.102,0.105,0.10,0.095,0.13]
	var tons := [base,metal,base,cor_ultimate,base.lightened(0.08),metal,base,cor_ultimate,base]
	var n := 8 if golpes.basico.alcance < 5 else 12
	forma.surface_begin(Mesh.PRIMITIVE_TRIANGLES, liga)
	for i in n:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / n)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / n)
		var normal := (a + b).normalized()
		for k in tons.size():
			var cor: Color = tons[k]
			forma.surface_set_color(cor.darkened(0.14 if i % 2 else 0))
			forma.surface_set_normal(normal)
			for j in [0, 1, 2, 2, 1, 3]:
				var m: int = k + (j >> 1)
				var d := a if j % 2 == 0 else b
				var ponta := 0.039 if m in [5,6] and (i + j % 2) % 2 == 0 else 0.0
				forma.surface_add_vertex(d * float(raios[m]) + Vector3.UP * (float(alturas[m]) + ponta))
	forma.surface_end()
	return forma


func _escudo() -> void:
	var escudo := MeshInstance3D.new()
	var forma := ImmediateMesh.new()
	var metal := StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo = true
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.metallic = 0.36
	forma.surface_begin(Mesh.PRIMITIVE_TRIANGLES, metal)
	var borda := [Vector3(0,0.31,0), Vector3(0.23,0.14,0), Vector3(0.17,-0.11,0),
		Vector3(0,-0.36,0), Vector3(-0.17,-0.11,0), Vector3(-0.23,0.14,0)]
	for i in 6:
		var a: Vector3 = borda[i]
		var b: Vector3 = borda[(i + 1) % 6]
		var k := 1.0
		for cor in [Color("d2efff"), Color("163471"), cor_ultimate, Color("b7faff")]:
			var r := maxf(0, k - (0.09 if k == 1 else 0.32))
			var z := Vector3.BACK * 0.08
			forma.surface_set_normal((a - z).cross(b - z).normalized() * -1)
			forma.surface_set_color(cor)
			for v in [z.lerp(a,k), z.lerp(b,k), z.lerp(a,r), z.lerp(a,r), z.lerp(b,k), z.lerp(b,r)]:
				forma.surface_add_vertex(v)
			k = r
	forma.surface_end()
	escudo.mesh = forma
	escudo.position = Vector3(-0.105, 0, -0.085)
	jogador.get_node("Cabeca/Camera/ArmaPrimeiraPessoa/MaoE").add_child(escudo)


# O cotovelo permanece abaixo da câmera quando o pulso gira.
func alinhar_mangas() -> void:
	for i in mangas.size():
		var manga := mangas[i]
		var mao := manga.get_parent() as Node3D
		var punho := mao.transform * Vector3(0, -0.01, 0.075)
		var cotovelo := Vector3(-0.43 if i == 0 else 0.43, -0.55, 0.055)
		var eixo := cotovelo - punho
		var b := Basis(Quaternion(Vector3.UP, eixo.normalized())).scaled_local(Vector3(0.85, eixo.length() / 0.647, 0.85))
		manga.transform = mao.transform.affine_inverse() * Transform3D(b, (cotovelo + punho) * 0.5)


func iniciar_basico() -> String:
	return "basico"


func apos_acerto(_chave: String, _alvo: Node3D) -> void:
	pass


func configurar() -> void:
	pass


func ataque(dano: int, alcance: float, recarga: float, extra: Dictionary = {}) -> Dictionary:
	var dados := {"dano": dano, "alcance": alcance, "recarga": recarga,
		"duracao": minf(0.5, recarga * 0.9), "momento": 0.27, "forma": "linha", "largura": 0.55}
	dados.merge(extra, true)
	if dados.forma == "area":
		dados.todos = true
	return dados


func secundario(extra: Dictionary = {}) -> Dictionary:
	return ataque(melee_dano, melee_alcance, melee_recarga, extra)


func protecao(alcance: float, aliado: Dictionary, proprio: Dictionary) -> Dictionary:
	alcance_aliado = alcance
	return ataque(0, alcance, recarga_1, {"aliado": 0, "momento": 0.15,
		"fortalece": {"aliado": aliado, "eu": proprio}})


func reiniciar() -> void:
	super()
	_intervalo = 0.0
	_protegido = null
	_procurar_em = 0.0


func atualizar(delta: float, livre: bool, cmd: Comandos) -> void:
	_procurar_em -= delta
	super(delta, livre, cmd)


func _usar_melee() -> void:
	jogador.golpear("lanca")


func _usar_habilidade_1() -> void:
	var id := aliado_mirado.id() if alcance_aliado > 0 and is_instance_valid(aliado_mirado) else 0
	jogador.golpear("pacto:%d" % id)


func _usar_habilidade_2() -> void:
	var impulso: Vector3 = golpes.algemas.get("impulso_local", Vector3.ZERO)
	if not impulso.is_zero_approx():
		var eixo := jogador.cmd.mover
		if eixo.is_zero_approx():
			eixo = Vector2(0, -1)
		var rumo := (jogador.global_basis * Vector3(eixo.x, 0, eixo.y)).normalized()
		jogador.arrancar(rumo * impulso.x + Vector3.UP * impulso.y, impulso.z, golpes.algemas.get("atravessa", false))
	jogador.golpear("algemas")


func _usar_ultimate() -> void:
	super()
	jogador.golpear("escarlate")


func atacar_sem_arma(delta: float, atacando: bool) -> void:
	_intervalo = maxf(0.0, _intervalo - delta)
	if atacando and _intervalo <= 0.0 and not jogador.golpeando():
		_intervalo = golpes.basico.recarga
		jogador.golpear(iniciar_basico())


func dados_golpe(tipo: String, _em_ultimate: bool) -> Dictionary:
	var chave := tipo.get_slice(":", 0)
	if not golpes.has(chave):
		return {}
	# Jogo pode acrescentar campos ao golpe. Não reutilize o dicionário em outra ativação.
	var g: Dictionary = golpes[chave].duplicate()
	if g.has("aliado"):
		g.aliado = tipo.get_slice(":", 1).to_int()
	return g


func mostrar_efeito(jogo: Jogo, tipo: String, fim: Vector3, alcance: float) -> void:
	var g := dados_golpe(tipo, jogador.rede_ultimate)
	var origem := jogador.global_position
	var mao := origem + Vector3.UP * 1.24 - jogador.global_basis.z * 0.55
	if jogador.local() and item:
		match jogador.tipo:
			"nimbo", "forja":
				mao = item.to_global(Vector3(0, 0.08, -0.85 if jogador.tipo == "nimbo" else -0.52))
			"aurora", "tempo", "mirra", "mare":
				mao = item.to_global(Vector3(0, 0.55, 0))
			_:
				mao = item.global_position
	if g.has("aliado"):
		var outro := jogo.jogadores.get_node_or_null(str(g.aliado)) as Jogador
		if outro and jogo.aliados(jogador, outro):
			origem = outro.global_position
	var fx := preload("res://scripts/herois/efeitos_lendas.gd").new()
	fx.lancar(jogo, jogador, tipo, g, mao, origem, fim, cor_ultimate)


func pose_das_maos(tipo: String, t: float, lado: float) -> Array[Vector3]:
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var acao := tipo.get_slice(":", 0)
	var marco: float = golpes[acao].momento
	var preparo := smoothstep(0, marco * 0.72, t)
	var soltar := smoothstep(marco * 0.68, marco + 0.1, t)
	var peso := preparo * (1.0 - smoothstep(marco + 0.1, 1, t))
	var recuo := smoothstep(marco, marco + 0.1, t) * (1.0 - smoothstep(marco + 0.1, 0.94, t))
	var giro := lerpf(-1, 1, soltar) * peso
	match acao:
		"basico", "lanca":
			match jogador.tipo:
				"nimbo", "forja":
					var coice := recuo * (1.7 if acao == "lanca" else 1.0)
					p[2] = Vector3(-0.025, 0.028, 0.087) * coice
					p[3] = Vector3(0.18, 0.04, -0.07) * coice
					p[0] = Vector3(0.12, 0.03, -0.12) * peso
				"brasa", "onix", "boreal", "raiz":
					p[2] = Vector3(-0.16 * (peso + giro * lado), 0.05 * peso - giro * 0.11, -0.22 * peso)
					p[3] = Vector3(-0.21 * peso, giro * lado * 0.52, giro * lado * 1.15)
					p[0] = Vector3(-0.09, 0.055, 0.075) * peso
				"aurora":
					p[0] = Vector3(0.39 * peso + 0.065 * giro, 0.125 * peso, -0.08 * peso)
					p[1].z = -giro
					p[2] = Vector3(-0.095, 0.045, -0.12) * peso
					p[3].z = 0.14 * giro
				"vespa":
					p[2] = Vector3(-0.23, 0.16, -0.52) * recuo
					p[3].x = -1.24 * peso
				_:
					p[2] = Vector3(-0.13 * recuo, -0.09 * giro, -0.31 * recuo)
					p[3] = Vector3(-0.67 * giro, 0, -0.58 * peso)
					if jogador.tipo == "mirra":
						p[3].z = giro * 1.35
		"pacto":
			p[0] = Vector3(0.16, 0.17, -0.22) * peso
			p[1] = Vector3(0.6, 0, 0.56) * peso
			p[3].z = 0.72 * peso
		"algemas", "escarlate":
			for i in [0, 2]:
				var s := 1.0 if i == 0 else -1.0
				p[i] = Vector3(-s * giro * 0.22, (0.19 if acao == "escarlate" else -0.09) * peso, -0.18 * recuo)
				p[i+1] = Vector3(-0.42 * giro, 0, -s * giro)
	return p


func distancia_bot() -> Vector2:
	var alcance: float = golpes.basico.alcance
	return Vector2(0, alcance - 0.3) if alcance < 5 else Vector2(alcance * 0.38, alcance * 0.8)


func segue_aliados() -> bool:
	return _apoio


func aliado_do_bot() -> Jogador:
	if alcance_aliado <= 0 or espera_1 > 0 or jogador.time == 0:
		return null
	if _procurar_em <= 0.0:
		_procurar_em = 0.18
		_protegido = jogador.aliado_em_perigo(alcance_aliado - 0.4)
	if is_instance_valid(_protegido) and not _protegido.morto:
		return _protegido
	return null


func apoiar_bot(bot: Bot, aliado: Jogador) -> void:
	aliado_mirado = jogador.aliado_na_mira(alcance_aliado)
	bot.cmd.habilidade_1 = aliado_mirado == aliado


func pensar_bot(bot: Bot, _alvo: Jogador, distancia: float, vendo: bool) -> void:
	aliado_mirado = null
	if jogador.preparando_habilidade():
		return
	var perigo := jogador.vida < vida_maxima * 0.6 and jogador.tempo_sem_dano < 1.5
	if jogador.tipo == "nimbo" and is_instance_valid(_alvo) and vendo and jogador._jogo.marcas_de(jogador, _alvo) >= 3 and espera_melee <= 0 and bot.mira_boa(4.0):
		bot.cmd.melee = true
		return
	if jogador.tipo == "forja" and espera_1 <= 0 and vendo and distancia < 15:
		bot.cmd.habilidade_1 = true
		return
	if carga >= 100 and vendo and distancia < golpes.escarlate.alcance and (golpes.escarlate.forma == "area" or bot.mira_boa(5.0)):
		bot.cmd.ultimate = true
	elif espera_1 <= 0 and (perigo or (vendo and alcance_aliado <= 0 and bot.chance_por_segundo(0.7))):
		bot.cmd.habilidade_1 = true
	elif jogador.tipo != "nimbo" and vendo and espera_melee <= 0 and distancia <= melee_alcance and bot.mira_boa(4.0):
		bot.cmd.melee = true
	elif espera_2 <= 0 and vendo and _usar_shift_bot(distancia, perigo, bot):
		bot.cmd.habilidade_2_agora = true
		bot.cmd.habilidade_2 = true
	else:
		var perto: bool = golpes.basico.forma == "frente"
		bot.cmd.atirar = vendo and distancia <= golpes.basico.alcance and bot.mira_boa(32.0 if perto else 4.5)


func _usar_shift_bot(distancia: float, perigo: bool, bot: Bot) -> bool:
	var g: Dictionary = golpes.algemas
	if g.has("impulso_local"):
		return perigo or (distancia > golpes.basico.alcance and distancia <= 12.0)
	if g.forma == "area":
		return distancia < g.alcance
	if g.dano == 0:
		return perigo or bot.chance_por_segundo(0.5)
	return distancia <= g.alcance and bot.mira_boa(5.0)
