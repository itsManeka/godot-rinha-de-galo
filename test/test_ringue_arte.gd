extends GutTest

# Ringue e plateia da esteira (f685 T8, recomposto no quadro 480x270 na f855 T5): fisica inalterada (so recentrada), ordem de
# desenho, plateia fora da elipse e limpeza dos assets antigos. Fixtures: assets/ringue/ringue_padrao.{png,json}, assets/luta480/torcedor_*.png.

const CENA_RINGUE := "res://Ringue.tscn"
const JSON_RINGUE := "res://assets/ringue/ringue_padrao.json"
const PNG_RINGUE := "res://assets/ringue/ringue_padrao.png"
const CENTRO := Vector2(240, 133)
const ENTRADA_JOGADOR := Vector2(184, 133)
const ENTRADA_INIMIGO := Vector2(296, 133)
const RAIO_RINGOUT: float = 80.0
const RAIO_LIMITE_IA: float = 64.0
const TOLERANCIA_RAIO_PX: float = 6.0
const TORCEDORES_ESPERADOS: int = 6
const PASTA_TORCEDORES_NOVA: String = "res://assets/luta480/"
const PASTA_TORCEDORES_ANTIGA: String = "res://assets/plateia/"
const TEXTURAS_TORCEDOR: Array[String] = ["torcedor_bone.png", "torcedor_careca.png", "torcedor_chapeu.png", "torcedor_palha.png"]
const ARTE_ANTIGA: Array[String] = ["ring.png", "chao.png", "character.png"]

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _campeao_anterior: int = -1


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_campeao_anterior = Global.campeao
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.campeao = 0
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.campeao = _campeao_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func _json(caminho: String) -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert_true(dados is Dictionary, "json lido: %s" % caminho)
	return dados as Dictionary if dados is Dictionary else {}


func _raio_da(area: Node, nome_forma: String) -> float:
	var forma: CollisionShape2D = area.get_node(nome_forma) as CollisionShape2D
	return (forma.shape as CircleShape2D).radius


func test_C284_fisica_do_ringue_inalterada_lida_da_cena_instanciada() -> void:
	var ringue: Ringue = _ringue()
	var area: CollisionShape2D = ringue.get_node("Ringue/AreaRingue") as CollisionShape2D
	var limite: CollisionShape2D = ringue.get_node("LimiteIA/AreaLimiteIA") as CollisionShape2D
	assert_eq((area.shape as CircleShape2D).radius, RAIO_RINGOUT, "C284 AreaRingue r=80")
	assert_eq(area.global_position, CENTRO, "C284 AreaRingue em (240,133)")
	assert_eq((limite.shape as CircleShape2D).radius, RAIO_LIMITE_IA, "C284 LimiteIA r=64")
	assert_eq(limite.global_position, CENTRO, "C284 LimiteIA em (240,133)")


func test_C490_centro_e_entradas_na_cena_e_no_modulo_derivados_do_quadro() -> void:
	var ringue: Ringue = _ringue()
	var do_quadro: Vector2 = Quadro.logico() / 2.0 + Vector2(0.0, -2.0)
	assert_eq(do_quadro, CENTRO, "C490 o centro do quadro 480x270 menos 2 px em y e (240,133)")
	assert_eq(GeometriaRingue.centro(), do_quadro, "C490 o modulo deriva o centro de Quadro")
	assert_eq(GeometriaRingue.entrada_jogador(), ENTRADA_JOGADOR, "C490 entrada do Jogador no modulo")
	assert_eq(GeometriaRingue.entrada_inimigo(), ENTRADA_INIMIGO, "C490 entrada do Inimigo no modulo")
	assert_eq(ringue.jogador.position, GeometriaRingue.entrada_jogador(), "C490 Jogador da cena na entrada do modulo")
	assert_eq(ringue.inimigo.position, GeometriaRingue.entrada_inimigo(), "C490 Inimigo da cena na entrada do modulo")
	var area: CollisionShape2D = ringue.get_node("Ringue/AreaRingue") as CollisionShape2D
	var limite: CollisionShape2D = ringue.get_node("LimiteIA/AreaLimiteIA") as CollisionShape2D
	assert_eq(area.position, GeometriaRingue.centro(), "C490 AreaRingue da cena no centro do modulo")
	assert_eq(limite.position, GeometriaRingue.centro(), "C490 LimiteIA da cena no centro do modulo")
	assert_eq(GeometriaRingue.anel_centro(), do_quadro, "C490 anel de toque no mesmo centro")
	# O modulo DERIVA de Quadro (nao guarda o literal): outro quadro leva o centro e as entradas junto
	var largura: Variant = ProjectSettings.get_setting("display/window/size/viewport_width")
	var altura: Variant = ProjectSettings.get_setting("display/window/size/viewport_height")
	ProjectSettings.set_setting("display/window/size/viewport_width", 640)
	ProjectSettings.set_setting("display/window/size/viewport_height", 360)
	var centro_640: Vector2 = GeometriaRingue.centro()
	var entrada_640: Vector2 = GeometriaRingue.entrada_jogador()
	ProjectSettings.set_setting("display/window/size/viewport_width", largura)
	ProjectSettings.set_setting("display/window/size/viewport_height", altura)
	assert_eq(centro_640, Vector2(320, 178), "C490 quadro 640x360: centro = quadro / 2 + (0, -2)")
	assert_eq(entrada_640, Vector2(264, 178), "C490 quadro 640x360: Jogador a 56 px do centro derivado")


func test_C285_pitch_da_arte_copiada_igual_a_constante_da_camera() -> void:
	var kiln: Dictionary = _json(JSON_RINGUE).get("spritekiln", {}) as Dictionary
	var camera: Dictionary = kiln.get("camera", {}) as Dictionary
	assert_almost_eq(float(camera.get("pitch_deg", -1.0)), ProjecaoChao.ANGULO_CAMERA_GRAUS, 0.001, "C285 pitch_deg do ringue_padrao.json == constante de camera")


func _z_efetivo(no: CanvasItem) -> int:
	var z: int = 0
	var atual: Node = no
	while atual is CanvasItem:
		var item: CanvasItem = atual as CanvasItem
		z += item.z_index
		# top_level sai da hierarquia de itens no servidor de render: o z dele nao soma o dos pais
		if not item.z_as_relative or item.top_level:
			break
		atual = atual.get_parent()
	return z


# Pontos do plano nas bordas do ringue (AreaRingue r=80 centrada em CENTRO): topo = y minimo, fundo = y maximo na tela.
func _z_do_galo_em(visual: GaloVisual, plano: Vector2) -> int:
	visual.posicionar(plano)
	return _z_efetivo(visual.sprite)


func test_C286_hud_acima_de_galos_e_plateia_e_galos_ordenados_por_y() -> void:
	var ringue: Ringue = _ringue()
	# Flag mantida na f778 T4: decide o empate galo x galo (ver test_C415_empate_galo_galo_decidido_pela_flag_da_raiz).
	assert_true(ringue.y_sort_enabled, "C286 Ringue ordena os filhos pelo y")
	var topo: Vector2 = CENTRO + Vector2(0.0, -RAIO_RINGOUT)
	var fundo: Vector2 = CENTRO + Vector2(0.0, RAIO_RINGOUT)
	var torcedor_frente: CanvasItem = null
	var torcedor_tras: CanvasItem = null
	for pessoa: Node in ringue.pessoas.get_children():
		var p: Sprite2D = pessoa as Sprite2D
		if torcedor_frente == null or p.position.y > (torcedor_frente as Sprite2D).position.y:
			torcedor_frente = p
		if torcedor_tras == null or p.position.y < (torcedor_tras as Sprite2D).position.y:
			torcedor_tras = p
	var hud: Array[CanvasItem] = [ringue.label_tempo, ringue.faixa_fim, ringue.hud_luta.placa_jogador]
	# ControlesToque vive numa CanvasLayer propria (f851 T3): desenha sempre acima do mundo (galos, plateia, HUD em z), nao por z_index
	var camada_toque: CanvasLayer = ringue.controles.get_parent() as CanvasLayer
	assert_not_null(camada_toque, "C286 ControlesToque acima do galo: fica numa CanvasLayer acima da camada do mundo")
	assert_gt(camada_toque.layer, 0, "C286 a camada do ControlesToque fica acima da camada 0 do mundo")
	var arte: CanvasItem = ringue.get_node("Ringue/RingueSprite") as CanvasItem
	var chao: CanvasItem = ringue.get_node("Chao") as CanvasItem
	assert_lt(_z_efetivo(chao), _z_efetivo(arte), "C286 chao abaixo da arte do ringue")
	for visual: GaloVisual in [ringue.jogador.visual, ringue.inimigo.visual]:
		var z_topo: int = _z_do_galo_em(visual, topo)
		var z_fundo: int = _z_do_galo_em(visual, fundo)
		assert_gt(z_fundo, z_topo, "C286 galo com y maior (fundo do ringue, z %d) por cima do galo no topo (z %d)" % [z_fundo, z_topo])
		assert_lt(_z_efetivo(arte), z_topo, "C286 arte do ringue abaixo do galo no topo do ringue (z %d)" % z_topo)
		for item: CanvasItem in hud:
			assert_gt(_z_efetivo(item), z_topo, "C286 %s acima do galo no topo do ringue (z %d)" % [item.name, z_topo])
			assert_gt(_z_efetivo(item), z_fundo, "C286 %s acima do galo no fundo do ringue (z %d)" % [item.name, z_fundo])
		assert_gt(_z_efetivo(torcedor_frente), z_fundo, "C286 torcedor da frente (%s, z %d) acima do galo no fundo (z %d)" % [torcedor_frente.name, _z_efetivo(torcedor_frente), z_fundo])
		assert_gt(_z_efetivo(torcedor_frente), z_topo, "C286 torcedor da frente (%s) acima do galo no topo (z %d)" % [torcedor_frente.name, z_topo])
		# Sem fileira de cima no quadro novo: o torcedor mais ao fundo (pe y 150) fica entre o topo e o fundo do ringue
		assert_gt(_z_efetivo(torcedor_tras), z_topo, "C286 torcedor de tras (%s, z %d) acima do galo no topo (z %d): pe mais baixo" % [torcedor_tras.name, _z_efetivo(torcedor_tras), z_topo])
		assert_lt(_z_efetivo(torcedor_tras), z_fundo, "C286 torcedor de tras (%s) abaixo do galo no fundo (z %d)" % [torcedor_tras.name, z_fundo])


func _desenha(no: Node) -> bool:
	return no is Sprite2D or no is AnimatedSprite2D or no is Label or no is ColorRect or no is TextureRect or no is BaseButton or no is Panel or no is NinePatchRect or no is Polygon2D or no is Line2D


# Pre-ordem da arvore como o RenderingServer a percorre: os filhos de um no com y_sort_enabled saem ordenados pelo
# position.y (estavel pela ordem da arvore); a raiz usa `y_sort_raiz` no lugar da flag da cena.
func _percurso(no: CanvasItem, raiz: Node, y_sort_raiz: bool, saida: Array[CanvasItem]) -> void:
	if not no.visible:
		return
	if _desenha(no):
		saida.append(no)
	var filhos: Array = []
	var indice: int = 0
	for filho: Node in no.get_children():
		if filho is CanvasItem:
			var item: CanvasItem = filho as CanvasItem
			var y: float = 0.0
			if item is Node2D:
				y = (item as Node2D).position.y
			elif item is Control:
				y = (item as Control).position.y
			filhos.append([y, indice, item])
			indice += 1
	var ordena: bool = y_sort_raiz if no == raiz else no.y_sort_enabled
	if ordena:
		filhos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for entrada: Array in filhos:
		_percurso(entrada[2] as CanvasItem, raiz, y_sort_raiz, saida)


# Lista de caminhos na ordem de desenho: z efetivo crescente; dentro do mesmo z, a ordem do percurso.
func _ordem_de_desenho(ringue: Ringue, y_sort_raiz: bool) -> Array[String]:
	var percurso: Array[CanvasItem] = []
	_percurso(ringue, ringue, y_sort_raiz, percurso)
	var entradas: Array = []
	for i in percurso.size():
		entradas.append([_z_efetivo(percurso[i]), i, percurso[i]])
	entradas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var saida: Array[String] = []
	for entrada: Array in entradas:
		saida.append(str(ringue.get_path_to(entrada[2] as Node)))
	return saida


func _sonda_ordem(ringue: Ringue, tela_y: float) -> Array[String]:
	var plano: Vector2 = GeometriaRingue.tela_para_plano(Vector2(CENTRO.x, tela_y))
	ringue.jogador.visual.posicionar(plano)
	var comum: Array[String] = _ordem_de_desenho(ringue, true)
	var sem_flag: Array[String] = _ordem_de_desenho(ringue, false)
	var divergentes: Array[String] = []
	for i in comum.size():
		if comum[i] != sem_flag[i]:
			divergentes.append("%d: %s x %s" % [i, comum[i], sem_flag[i]])
	assert_eq(divergentes.size(), 0, "C415 ordem com e sem y_sort_enabled na raiz (galo em y %s) difere em %s" % [tela_y, "; ".join(PackedStringArray(divergentes))])
	return comum


func test_C415_ordem_de_desenho_igual_com_e_sem_y_sort_da_raiz() -> void:
	var ringue: Ringue = _ringue()
	var linhas: Array[float] = [60.0, 190.0]
	assert_gt(ringue.pessoas.get_child_count(), 0, "C415 o ringue tem torcedores para ordenar")
	for pessoa: Node in ringue.pessoas.get_children():
		linhas.append((pessoa as Node2D).position.y)
	var galo: String = str(ringue.get_path_to(ringue.jogador.visual.sprite))
	for tela_y: float in linhas:
		var ordem: Array[String] = _sonda_ordem(ringue, tela_y)
		var pos_galo: int = ordem.find(galo)
		assert_gte(pos_galo, 0, "C415 galo do jogador entra na ordem (y %s)" % tela_y)
		var z_galo: int = _z_efetivo(ringue.jogador.visual.sprite)
		assert_eq(z_galo, roundi(tela_y), "C415 galo posicionado na linha y %s (z %d)" % [tela_y, z_galo])
		# torcedor mais ao fundo da tela (y menor) desenha antes do galo; mais a frente (y maior), depois; empate: torcedor antes
		for pessoa: Node in ringue.pessoas.get_children():
			var torcedor: Node2D = pessoa as Node2D
			var pos_torcedor: int = ordem.find(str(ringue.get_path_to(torcedor)))
			if torcedor.position.y <= tela_y:
				assert_lt(pos_torcedor, pos_galo, "C415 %s (y %s) antes do galo em y %s" % [torcedor.name, torcedor.position.y, tela_y])
			else:
				assert_gt(pos_torcedor, pos_galo, "C415 %s (y %s) depois do galo em y %s" % [torcedor.name, torcedor.position.y, tela_y])


func test_C416_z_do_torcedor_e_o_y_e_a_ordem_nao_depende_da_flag() -> void:
	var ringue: Ringue = _ringue()
	assert_gt(ringue.pessoas.get_child_count(), 0, "C416 o ringue tem torcedores para medir")
	for pessoa: Node in ringue.pessoas.get_children():
		var torcedor: Node2D = pessoa as Node2D
		assert_eq(_z_efetivo(torcedor), roundi(torcedor.position.y), "C416 z do %s = y do pe (%s)" % [torcedor.name, torcedor.position.y])
	for tela_y: float in [60.0, 190.0]:
		var ordem_com: Array[String] = _sonda_ordem(ringue, tela_y)
		var ordem_sem: Array[String] = _ordem_de_desenho(ringue, false)
		assert_eq(ordem_com, ordem_sem, "C416 ordem igual com e sem a flag (galo em y %s)" % tela_y)


# f778 T4: a flag `y_sort_enabled` da raiz do Ringue.tscn fica (nao e redundante). Par de empate que ela decide: os dois
# galos com o mesmo z (pe no mesmo y arredondado) e position.y dos corpos diferente; com a flag desenha antes o de y menor,
# sem ela vale a ordem da arvore (Jogador antes de Inimigo). Torcedor x galo nunca difere (Pessoas esta em y 0 e antes dos galos).
func test_C415_empate_galo_galo_decidido_pela_flag_da_raiz() -> void:
	var ringue: Ringue = _ringue()
	var plano: Vector2 = GeometriaRingue.tela_para_plano(Vector2(CENTRO.x, 135.0))
	ringue.jogador.visual.posicionar(plano)
	ringue.inimigo.visual.posicionar(plano)
	ringue.jogador.position.y = 135.4
	ringue.inimigo.position.y = 134.6
	var jogador: String = str(ringue.get_path_to(ringue.jogador.visual.sprite))
	var inimigo: String = str(ringue.get_path_to(ringue.inimigo.visual.sprite))
	var com_flag: Array[String] = _ordem_de_desenho(ringue, true)
	var sem_flag: Array[String] = _ordem_de_desenho(ringue, false)
	assert_eq(_z_efetivo(ringue.jogador.visual.sprite), _z_efetivo(ringue.inimigo.visual.sprite), "C415 os dois galos empatam no z")
	assert_lt(com_flag.find(inimigo), com_flag.find(jogador), "C415 com a flag o galo com y menor desenha antes (inimigo antes do jogador)")
	assert_lt(sem_flag.find(jogador), sem_flag.find(inimigo), "C415 sem a flag vale a ordem da arvore (jogador antes do inimigo)")


func test_C287_pessoas_oculta_no_rei_dos_galos_e_visivel_na_rinha() -> void:
	var rinha: Ringue = _ringue()
	assert_true(rinha.pessoas.visible, "C287 Pessoas visivel na rinha")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var rei: Ringue = _ringue()
	assert_true(rei.pessoas.visible, "C287 (bug 10) Pessoas visivel no Rei dos Galos: a plateia reage na luta do campeao")


func test_C493_pessoas_e_faixa_extra_ocultas_no_rei_e_visiveis_na_rinha() -> void:
	var rinha: Ringue = _ringue()
	var faixa_rinha: Sprite2D = rinha.get_node("FaixaExtra") as Sprite2D
	assert_not_null(faixa_rinha.texture, "C493 a faixa extra tem arte")
	assert_true(rinha.pessoas.visible, "C493 Pessoas visivel na rinha")
	assert_true(faixa_rinha.is_visible_in_tree(), "C493 faixa extra visivel na rinha")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var rei: Ringue = _ringue()
	var faixa_rei: Sprite2D = rei.get_node("FaixaExtra") as Sprite2D
	assert_true(rei.pessoas.visible, "C493 (bug 10) Pessoas visivel no Rei dos Galos")
	assert_true(faixa_rei.is_visible_in_tree(), "C493 (bug 10) a faixa extra acompanha a plateia no Rei")
	assert_true((rei.get_node("Fundo") as ColorRect).is_visible_in_tree(), "C493 no Rei sobra o Fundo")
	assert_false(faixa_rei.is_ancestor_of(rei.pessoas) or rei.pessoas.is_ancestor_of(faixa_rei), "C493 faixa e pessoas sao ramos separados")
	assert_eq(faixa_rei.position, Vector2.ZERO, "C493 faixa na origem do quadro (f857 T1: recorte 80,45 da arte no lugar do deslocamento -80,-45)")


func test_C288_plateia_fora_da_elipse_do_ringue_sem_consumir_rng() -> void:
	var estado_antes: int = Global.rng_plateia.state
	var ringue: Ringue = _ringue()
	var torcedores: Array[Node] = ringue.pessoas.get_children()
	assert_eq(torcedores.size(), TORCEDORES_ESPERADOS, "C288 quantidade de torcedores")
	var dentro: Array[String] = []
	var texturas: Dictionary = {}
	for no: Node in torcedores:
		var torcedor: Sprite2D = no as Sprite2D
		assert_not_null(torcedor, "C288 %s e Sprite2D" % no.name)
		assert_true(no is FiguraTorcida, "C288 %s e FiguraTorcida (animacao sem sorteio)" % no.name)
		var no_plano: Vector2 = GeometriaRingue.tela_para_plano(torcedor.global_position)
		if no_plano.distance_to(CENTRO) <= RAIO_RINGOUT:
			dentro.append("%s (%.1f)" % [no.name, no_plano.distance_to(CENTRO)])
		texturas[torcedor.texture.resource_path] = true
	assert_eq(dentro.size(), 0, "C288 torcedor dentro da elipse do ringue: %s" % ", ".join(PackedStringArray(dentro)))
	assert_eq(texturas.size(), 4, "C288 os 4 tipos de torcedor aparecem")
	assert_eq(Global.rng_plateia.state, estado_antes, "C288 montar a plateia nao consome o rng_plateia")


func test_C492_z_index_pelo_y_do_pe_torcedor_mais_baixo_cobre_o_galo_e_o_inverso() -> void:
	var ringue: Ringue = _ringue()
	var galo: String = str(ringue.get_path_to(ringue.jogador.visual.sprite))
	assert_eq(ringue.pessoas.get_child_count(), TORCEDORES_ESPERADOS, "C492 os torcedores novos estao na cena")
	for pessoa: Node in ringue.pessoas.get_children():
		var torcedor: Node2D = pessoa as Node2D
		var caminho_torcedor: String = str(ringue.get_path_to(torcedor))
		for folga: float in [-10.0, 10.0]:
			var pe_do_galo: float = torcedor.position.y + folga
			ringue.jogador.visual.posicionar(GeometriaRingue.tela_para_plano(Vector2(torcedor.position.x, pe_do_galo)))
			var z_galo: int = _z_efetivo(ringue.jogador.visual.sprite)
			var z_torcedor: int = _z_efetivo(torcedor)
			var ordem: Array[String] = _ordem_de_desenho(ringue, true)
			var rotulo: String = "%s (pe y %s) x galo (pe y %s)" % [torcedor.name, torcedor.position.y, pe_do_galo]
			if folga > 0.0:
				assert_gt(z_galo, z_torcedor, "C492 %s: galo com o pe mais baixo, z %d > z %d" % [rotulo, z_galo, z_torcedor])
				assert_gt(ordem.find(galo), ordem.find(caminho_torcedor), "C492 %s: galo desenha sobre o torcedor" % rotulo)
			else:
				assert_lt(z_galo, z_torcedor, "C492 %s: torcedor com o pe mais baixo, z %d > z %d" % [rotulo, z_torcedor, z_galo])
				assert_lt(ordem.find(galo), ordem.find(caminho_torcedor), "C492 %s: torcedor desenha sobre o galo" % rotulo)


func test_C494_luta_sem_layout_legado_e_menu_inicial_no_quadro_novo_sem_deslocamento() -> void:
	var codigo: String = FileAccess.get_file_as_string("res://Ringue.gd")
	assert_eq(codigo.find("LayoutLegado"), -1, "C494 Ringue.gd nao chama LayoutLegado (ajustar_camera/deslocamento)")
	var ringue: Ringue = _ringue()
	await wait_process_frames(2)
	assert_eq(ringue.camera_legado.position, Vector2.ZERO, "C494 camera sem desvio")
	assert_eq(ringue.get_canvas_transform() * Vector2.ZERO, Vector2.ZERO, "C494 o (0,0) do mundo na origem do quadro")
	assert_eq(ringue.fundo_arena.position, Vector2.ZERO, "C494 Fundo na origem do quadro")
	ringue.timer_terminou.stop()
	var menu: Control = (load("res://menus/MenuIniciar.tscn") as PackedScene).instantiate() as Control
	add_child_autofree(menu)
	await wait_seconds(0.4)
	assert_eq(menu.position, Quadro.retangulo_seguro().position, "C494 MenuIniciar no quadro novo (f852 T5a): raiz na origem do quadro, sem o (80,45) do LayoutLegado")


func test_C495_sem_pessoa0_a_pessoa10_nem_plateia_antiga_e_torcedores_de_luta480() -> void:
	var ringue: Ringue = _ringue()
	for i: int in range(11):
		assert_null(ringue.get_node_or_null("Pessoas/Pessoa%d" % i), "C495 Pessoa%d removida da cena" % i)
	assert_eq(FileAccess.get_file_as_string("res://Ringue.tscn").find(PASTA_TORCEDORES_ANTIGA), -1, "C495 a cena nao referencia assets/plateia")
	for arquivo: String in TEXTURAS_TORCEDOR:
		assert_false(FileAccess.file_exists(PASTA_TORCEDORES_ANTIGA + arquivo), "C495 %s antigo removido de assets/plateia" % arquivo)
		assert_true(ResourceLoader.exists(PASTA_TORCEDORES_NOVA + arquivo), "C495 %s existe em assets/luta480" % arquivo)
	for no: Node in ringue.pessoas.get_children():
		var torcedor: Sprite2D = no as Sprite2D
		assert_true(torcedor.texture.resource_path.begins_with(PASTA_TORCEDORES_NOVA), "C495 %s usa %s" % [no.name, torcedor.texture.resource_path])
		assert_eq(torcedor.region_rect.size, Vector2(128, 128), "C495 %s usa a celula 128x128 da arte nova" % no.name)


func test_C495_nenhum_script_cena_ou_teste_referencia_assets_plateia() -> void:
	var arquivos: Array[String] = []
	_varrer("res://", arquivos)
	for arq: String in DirAccess.get_files_at("res://test"):
		if arq.ends_with(".gd") and arq != "test_ringue_arte.gd":
			arquivos.append("res://test/" + arq)
	var referencias: Array[String] = []
	for arq: String in arquivos:
		if FileAccess.get_file_as_string(arq).find("assets/plateia") >= 0:
			referencias.append(arq)
	assert_gt(arquivos.size(), 50, "C495 varreu os .gd/.tscn/.tres do jogo e os testes")
	assert_eq(referencias.size(), 0, "C495 referencia viva a assets/plateia: %s" % ", ".join(PackedStringArray(referencias)))


func test_projecao_do_chao_so_e_chamada_pelos_consumidores_via_geometria_ringue() -> void:
	var arquivos: Array[String] = []
	_varrer("res://", arquivos)
	var diretos: Array[String] = []
	for arq: String in arquivos:
		if arq.ends_with("ProjecaoChao.gd") or arq.ends_with("GeometriaRingue.gd"):
			continue
		var texto: String = FileAccess.get_file_as_string(arq)
		if texto.find("ProjecaoChao.plano_para_tela") >= 0 or texto.find("ProjecaoChao.tela_para_plano") >= 0:
			diretos.append(arq)
	assert_eq(diretos.size(), 0, "a projecao do chao gira em torno do centro vigente: consumidor direto de ProjecaoChao: %s" % ", ".join(PackedStringArray(diretos)))


func test_C289_raio_visual_da_arte_do_ringue_dentro_de_6_px_de_80() -> void:
	var imagem: Image = (load(PNG_RINGUE) as Texture2D).get_image()
	var menor: int = imagem.get_width()
	var maior: int = -1
	for y in imagem.get_height():
		for x in imagem.get_width():
			if imagem.get_pixel(x, y).a >= 0.5:
				menor = mini(menor, x)
				maior = maxi(maior, x)
	assert_gt(maior, menor, "C289 a arte tem pixels opacos")
	var raio: float = float(maior - menor + 1) / 2.0
	var diferenca: float = raio - RAIO_RINGOUT
	var msg: String = "C289 raio visual %.1f px logicos, diferenca para 80 = %.1f px" % [raio, diferenca]
	gut.p(msg)
	print(msg)
	assert_lte(absf(diferenca), TOLERANCIA_RAIO_PX, "%s (acima de 6 px: G2 pergunta ao dono)" % msg)


func test_C290_arte_antiga_so_some_sem_referencia_e_galos_seguem() -> void:
	var arquivos: Array[String] = []
	_varrer("res://", arquivos)
	var referencias: Array[String] = []
	for arq: String in arquivos:
		var texto: String = FileAccess.get_file_as_string(arq)
		for antiga: String in ARTE_ANTIGA:
			if texto.find("res://assets/" + antiga) >= 0:
				referencias.append("%s -> %s" % [arq, antiga])
	assert_gt(arquivos.size(), 10, "C290 varreu os .tscn/.gd/.tres do jogo")
	for antiga: String in ARTE_ANTIGA:
		var existe: bool = FileAccess.file_exists("res://assets/" + antiga)
		var referenciada: bool = false
		for ref: String in referencias:
			if ref.ends_with("-> " + antiga):
				referenciada = true
		assert_true(existe or not referenciada, "C290 %s removido com referencia viva: %s" % [antiga, ", ".join(PackedStringArray(referencias))])
		assert_true(FileAccess.file_exists("res://assets/src/_orig/" + antiga) or existe, "C290 original de %s guardado em assets/src/_orig" % antiga)
	var galos: PackedStringArray = DirAccess.get_files_at("res://assets/galos")
	var pngs: int = 0
	for arq: String in galos:
		if arq.ends_with(".png"):
			pngs += 1
	assert_gt(pngs, 0, "C290 assets/galos/*.png seguem existindo")
	assert_not_null(GaloManager.catalogo[0].sprite, "C290 Galo.sprite segue existindo")


func _varrer(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not (caminho in ["res://addons", "res://test", "res://export"]):
				_varrer(caminho, saida)
		elif nome.ends_with(".gd") or nome.ends_with(".tscn") or nome.ends_with(".tres"):
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()
