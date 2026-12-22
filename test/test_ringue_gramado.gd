extends GutTest

# Gramado da luta: a malha de ladrilhos do chao cobre a area visivel inteira em qualquer janela (rinha e Rei dos Galos), na mesma
# fase do `Chao` da cena, acompanha a janela com a luta aberta e a cor do fundo da luta e a do pixel dominante do ladrilho.
# Coordenadas do mundo: a origem e o canto do retangulo seguro (o `Gramado` desenha ali).

const CENA_RINGUE := "res://Ringue.tscn"
const PNG_CHAO := "res://assets/luta480/chao_ringue.png"
const JANELA_PADRAO: Vector2i = Vector2i(960, 540)
# Janelas (css x dpr) da matriz de toque mais a do celular com a barra de endereco; retrato incluido
const JANELAS: Array = [
	{"w": 696, "h": 278, "dpr": 3.0},
	{"w": 780, "h": 360, "dpr": 3.0},
	{"w": 932, "h": 430, "dpr": 3.0},
	{"w": 2560, "h": 1080, "dpr": 1.0},
	{"w": 800, "h": 600, "dpr": 1.0},
	{"w": 360, "h": 780, "dpr": 3.0},
]

var _janela_anterior: Vector2i = Vector2i.ZERO
var _tipo_anterior: Variant = null
var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null


func before_each() -> void:
	_janela_anterior = get_tree().root.size
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	get_tree().root.size = _janela_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)


func _ringue(variante: MundoSubViewport.Variante = MundoSubViewport.Variante.OFF) -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	ringue.variante_mundo = variante
	add_child_autofree(ringue)
	return ringue


# Area visivel da janela em coordenadas do mundo (origem no retangulo seguro), das funcoes puras do quadro
func _area_do_mundo(janela: Dictionary) -> Rect2:
	var quadro: Vector2 = Quadro.logico()
	var px: Vector2 = Vector2(float(janela["w"]) * float(janela["dpr"]), float(janela["h"]) * float(janela["dpr"]))
	return _area_de_janela_px(px, quadro)


func _area_de_janela_px(px: Vector2, quadro: Vector2) -> Rect2:
	var visivel: Rect2 = Quadro.area_visivel_de(px, quadro)
	var seguro: Rect2 = Quadro.seguro_em(visivel, quadro)
	return Rect2(visivel.position - seguro.position, visivel.size)


# Retangulo opaco do ladrilho lido da imagem (sem literal): o conteudo que de fato pinta o chao dentro dos 112 px do PNG
func _conteudo_do_ladrilho() -> Rect2i:
	var imagem: Image = (load(PNG_CHAO) as Texture2D).get_image()
	if imagem.is_compressed():
		imagem.decompress()
	return imagem.get_used_rect()


# Intervalos [inicio, fim] cobrem [de, ate] sem buraco? Devolve o primeiro ponto descoberto, ou NAN quando cobre
func _primeiro_buraco(intervalos: Array, de: float, ate: float) -> float:
	var ordenados: Array = intervalos.duplicate()
	ordenados.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var cursor: float = de
	for intervalo: Vector2 in ordenados:
		if intervalo.x > cursor:
			return cursor
		cursor = maxf(cursor, intervalo.y)
		if cursor >= ate:
			return NAN
	return NAN if cursor >= ate else cursor


# Descreve o que falta da area (vazio = coberta pela uniao dos conteudos opacos dos ladrilhos). A malha e uma grade: confere a
# grade completa (colunas x linhas = ladrilhos) e a cobertura de cada eixo.
func _falta_cobrir(centros: Array[Vector2], area: Rect2) -> String:
	var conteudo: Rect2i = _conteudo_do_ladrilho()
	var meio: Vector2 = Vector2(GramadoRingue.LADO, GramadoRingue.LADO) / 2.0
	var colunas: Dictionary = {}
	var linhas: Dictionary = {}
	for centro: Vector2 in centros:
		colunas[centro.x] = true
		linhas[centro.y] = true
	if colunas.size() * linhas.size() != centros.size():
		return "a malha nao e uma grade completa (%d x %d != %d)" % [colunas.size(), linhas.size(), centros.size()]
	var em_x: Array = []
	for x: float in colunas:
		var inicio: float = x - meio.x + float(conteudo.position.x)
		em_x.append(Vector2(inicio, inicio + float(conteudo.size.x)))
	var em_y: Array = []
	for y: float in linhas:
		var inicio_y: float = y - meio.y + float(conteudo.position.y)
		em_y.append(Vector2(inicio_y, inicio_y + float(conteudo.size.y)))
	var buraco_x: float = _primeiro_buraco(em_x, area.position.x, area.end.x)
	if not is_nan(buraco_x):
		return "buraco em x=%s da area %s" % [buraco_x, area]
	var buraco_y: float = _primeiro_buraco(em_y, area.position.y, area.end.y)
	if not is_nan(buraco_y):
		return "buraco em y=%s da area %s" % [buraco_y, area]
	return ""


func test_C2360_gramado_cobre_a_area_visivel_inteira_na_rinha_e_no_rei_em_todas_as_janelas() -> void:
	assert_eq(_conteudo_do_ladrilho(), Rect2i(8, 19, 96, 74), "fixture: conteudo opaco do ladrilho de 112 px lido do PNG")
	for tipo: Variant in [Global.tipo_luta.RINHA, Global.tipo_luta.REI_DOS_GALOS]:
		Global.set_tipo_luta_iniciado(tipo)
		var ringue: Ringue = _ringue()
		for janela: Dictionary in JANELAS:
			var area: Rect2 = _area_do_mundo(janela)
			ringue.gramado.definir_area(area)
			var rotulo: String = "tipo %s, janela %dx%d css dpr %s, area %s" % [tipo, janela["w"], janela["h"], janela["dpr"], area]
			var falta: String = _falta_cobrir(ringue.gramado.ladrilhos(), area)
			assert_eq(falta, "", "C2360 o gramado nao cobre a area visivel (%s): %s" % [falta, rotulo])


func test_C2361_centros_do_gramado_congruentes_com_os_do_chao_em_todas_as_janelas() -> void:
	var ringue: Ringue = _ringue()
	var chao: Node2D = ringue.get_node("Chao") as Node2D
	assert_gt(chao.get_child_count(), 0, "fixture: o Chao tem ladrilhos")
	for janela: Dictionary in JANELAS:
		var area: Rect2 = _area_do_mundo(janela)
		ringue.gramado.definir_area(area)
		var centros: Array[Vector2] = ringue.gramado.ladrilhos()
		assert_gt(centros.size(), 0, "C2361 o gramado tem ladrilhos na janela %dx%d" % [janela["w"], janela["h"]])
		var fora_da_fase: Array[String] = []
		for centro: Vector2 in centros:
			if not is_equal_approx(fposmod(centro.x, 96.0), 48.0) or not is_equal_approx(fposmod(centro.y, 73.0), fposmod(-13.0, 73.0)):
				fora_da_fase.append(str(centro))
		assert_eq(fora_da_fase.size(), 0, "C2361 centros fora de (48 mod 96, -13 mod 73) na janela %dx%d: %s" % [janela["w"], janela["h"], ", ".join(PackedStringArray(fora_da_fase))])
	for filho: Node in chao.get_children():
		var ladrilho: Sprite2D = filho as Sprite2D
		assert_true(is_equal_approx(fposmod(ladrilho.position.x, 96.0), 48.0), "C2361 %s do Chao em 48 mod 96" % ladrilho.name)
		assert_true(is_equal_approx(fposmod(ladrilho.position.y, 73.0), fposmod(-13.0, 73.0)), "C2361 %s do Chao em -13 mod 73" % ladrilho.name)
	# O gramado repete os ladrilhos do Chao: o do canto (48, -13) esta na malha
	ringue.gramado.definir_area(Rect2(0, 0, 480, 270))
	assert_true(ringue.gramado.ladrilhos().has(Vector2(48, -13)), "C2361 o ladrilho (48, -13) do Chao esta na malha do gramado")
	assert_true(ringue.gramado.ladrilhos().has(Vector2(432, 279)), "C2361 o ladrilho (432, 279) do Chao esta na malha do gramado")


func test_C2362_janela_muda_com_a_luta_aberta_e_o_gramado_cobre_a_area_nova() -> void:
	get_tree().root.size = JANELA_PADRAO
	await get_tree().process_frame
	var ringue: Ringue = _ringue(MundoSubViewport.Variante.A)
	await wait_physics_frames(3)
	ringue.timer_terminou.stop()
	var antes: Rect2 = Quadro.area_visivel()
	assert_eq(antes.size, Quadro.logico(), "fixture: a luta abre em janela 16:9, area visivel = quadro")
	assert_eq(_falta_cobrir(ringue.gramado.ladrilhos(), ringue.gramado.area), "", "C2362 cobre a area da janela 16:9")
	get_tree().root.size = Vector2i(2088, 834)
	await get_tree().process_frame
	await get_tree().process_frame
	var visivel: Rect2 = Quadro.area_visivel()
	assert_gt(visivel.size.x, Quadro.logico().x, "fixture: a janela nova e mais larga que 16:9")
	var esperada: Rect2 = Rect2(visivel.position - Quadro.retangulo_seguro().position, visivel.size)
	assert_eq(ringue.gramado.area, esperada, "C2362 o gramado refez a area com a luta aberta")
	assert_eq(_falta_cobrir(ringue.gramado.ladrilhos(), esperada), "", "C2362 cobre a area da janela 696x278 css dpr 3 depois da mudanca")


func test_C2363_ordem_de_desenho_fundo_gramado_faixa_extra_chao_e_gramado_visivel_no_rei() -> void:
	var ringue: Ringue = _ringue()
	var fundo: CanvasItem = ringue.get_node("Fundo") as CanvasItem
	var gramado: CanvasItem = ringue.get_node("Gramado") as CanvasItem
	var faixa: CanvasItem = ringue.get_node("FaixaExtra") as CanvasItem
	var chao: CanvasItem = ringue.get_node("Chao") as CanvasItem
	# Mesmo z do Fundo: o Gramado desenha depois pela ordem na arvore; a faixa e o chao ficam em z maior
	assert_eq(gramado.z_index, fundo.z_index, "C2363 Gramado no mesmo z do Fundo")
	assert_gt(gramado.get_index(), fundo.get_index(), "C2363 Gramado depois do Fundo na arvore")
	assert_lt(gramado.z_index, faixa.z_index, "C2363 Gramado abaixo da FaixaExtra")
	assert_lt(faixa.z_index, chao.z_index, "C2363 FaixaExtra abaixo do Chao")
	assert_true(gramado.is_visible_in_tree(), "C2363 Gramado visivel na rinha")
	assert_true(faixa.is_visible_in_tree(), "C2363 FaixaExtra visivel na rinha")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var rei: Ringue = _ringue()
	assert_true((rei.get_node("Gramado") as CanvasItem).is_visible_in_tree(), "C2363 no Rei o Gramado segue visivel")
	assert_true((rei.get_node("FaixaExtra") as CanvasItem).is_visible_in_tree(), "C2363 (bug 10) no Rei a FaixaExtra acompanha a plateia")


func test_C2364_fundo_da_luta_e_fundo_web_na_cor_dominante_do_chao_ringue() -> void:
	var imagem: Image = (load(PNG_CHAO) as Texture2D).get_image()
	if imagem.is_compressed():
		imagem.decompress()
	var contagem: Dictionary = {}
	for y: int in imagem.get_height():
		for x: int in imagem.get_width():
			var cor: Color = imagem.get_pixel(x, y)
			if cor.a >= 0.99:
				var chave: String = cor.to_html(false)
				contagem[chave] = int(contagem.get(chave, 0)) + 1
	var dominante: String = ""
	var maior: int = 0
	for chave: String in contagem:
		if int(contagem[chave]) > maior:
			maior = int(contagem[chave])
			dominante = chave
	assert_ne(dominante, "", "fixture: o chao_ringue.png tem pixels opacos")
	var ringue: Ringue = _ringue()
	var fundo: ColorRect = ringue.get_node("Fundo") as ColorRect
	assert_eq(fundo.color.to_html(false), dominante, "C2364 o Fundo da luta e o pixel dominante do chao_ringue.png (#%s)" % dominante)
	assert_eq(FundoWeb.COR_LUTA, "#" + dominante, "C2364 FundoWeb.COR_LUTA e o pixel dominante do chao_ringue.png (#%s)" % dominante)
	assert_eq(FundoWeb.cor_para(true), FundoWeb.COR_LUTA, "C2364 a luta usa COR_LUTA no body da pagina")
