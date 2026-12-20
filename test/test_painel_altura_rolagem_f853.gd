extends GutTest

# f853 T2: a janela da descricao do `PainelGalo` mostra so linhas inteiras (altura = N x altura de linha da fonte, lida em
# runtime), tem no minimo 1 linha, o nome da raca encolhe ate o piso de 8 px e `preenche` volta a rolagem ao topo.

const CENA_PAINEL: String = "res://menus/PainelGalo.tscn"
const FONTE_NOME_ORIGINAL: int = 20
const FONTE_NOME_PISO: int = 8
const DESCRICAO_CURTA: String = "Forte no ataque."
const DESCRICAO_LONGA: String = "Galo de briga muito antigo, criado para o combate corpo a corpo. "
# 245 caracteres: fixture sintetica (o pior caso real hoje e `e_galo`/`hell_galo`)
const DESCRICAO_245: String = "Plymouth Rock e um galo robusto e calmo, de plumagem barrada e, criado para postura e corte. Resistente ao frio, tolera o descanso curto, mas ataca quando provocado e nunca recua. Seu peso o torna lento, porem muito dificil de empurrar do ringue"


func _galo(raca: String, texto: String) -> Galo:
	var galo: Galo = (GaloManager.get_galo_por_raca(raca) as Galo).duplicate() as Galo
	galo.descricao = texto
	return galo


func _painel(antes_de_entrar: Callable = Callable()) -> Panel:
	var painel: Panel = (load(CENA_PAINEL) as PackedScene).instantiate() as Panel
	if antes_de_entrar.is_valid():
		antes_de_entrar.call(painel)
	add_child_autofree(painel)
	await wait_process_frames(2)
	return painel


func _linha(painel: Panel) -> float:
	var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
	var fonte: Font = texto.get_theme_font("normal_font")
	var corpo: int = texto.get_theme_font_size("normal_font_size")
	return ceilf(fonte.get_height(corpo)) + float(texto.get_theme_constant("line_separation"))


func test_c2259_altura_da_rolagem_e_multiplo_da_linha_em_descricao_curta_longa_e_pior_caso() -> void:
	var painel: Panel = await _painel()
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var linha: float = _linha(painel)
	assert_gt(linha, 0.0, "a altura de linha vem da fonte")
	var textos: Array[String] = [DESCRICAO_CURTA, DESCRICAO_LONGA.repeat(6), DESCRICAO_245]
	assert_eq(DESCRICAO_245.length(), 245, "o pior caso tem 245 caracteres")
	for texto: String in textos:
		painel.preenche(_galo("Shamo", texto))
		await wait_process_frames(2)
		assert_eq(fmod(rolagem.size.y, linha), 0.0, "janela %s de %d caracteres: multiplo da linha %s" % [rolagem.size.y, texto.length(), linha])


func test_c2260_folga_menor_que_uma_linha_ainda_mostra_uma_linha_inteira() -> void:
	var painel: Panel = await _painel(
		func(p: Panel) -> void:
			var r: ScrollContainer = p.get_node("Rolagem") as ScrollContainer
			r.offset_top = r.offset_bottom - 5.0
	)
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var linha: float = _linha(painel)
	assert_gte(rolagem.size.y, linha, "folga de 5 px: minimo 1 linha (%s), nunca menor" % linha)
	assert_eq(fmod(rolagem.size.y, linha), 0.0, "e segue multiplo da linha")


func test_c2261_nome_longo_encolhe_a_fonte_mas_nunca_abaixo_do_piso() -> void:
	var painel: Panel = await _painel()
	painel.preenche(_galo("Shamo", DESCRICAO_CURTA))
	var raca: Label = painel.get_node("Raca") as Label
	var galo: Galo = _galo("Shamo", DESCRICAO_CURTA)
	galo.raca = "Rhode Island Red Imperial Dos Pampas ".repeat(4)
	painel.preenche(galo)
	var corpo: int = raca.get_theme_font_size("font_size")
	assert_gte(corpo, FONTE_NOME_PISO, "a fonte do nome (%d) nao passa do piso de 8 px" % corpo)
	assert_lt(corpo, FONTE_NOME_ORIGINAL, "o nome longo encolheu a fonte (%d) abaixo dos %d originais" % [corpo, FONTE_NOME_ORIGINAL])


func test_c2380_descricao_longa_mostra_indicio_de_rolagem_e_curta_nao() -> void:
	var painel: Panel = await _painel()
	var indicio: Polygon2D = painel.get_node("IndicioRolagem") as Polygon2D
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
	for caminho: String in ["res://dados/galos/e_galo.tres", "res://dados/galos/hell_galo.tres"]:
		painel.preenche(load(caminho) as Galo)
		await wait_process_frames(3)
		assert_gt(texto.size.y, rolagem.size.y, "%s: a descricao excede a janela" % caminho)
		assert_true(indicio.visible, "%s: indicio de rolagem visivel sem rolar" % caminho)
		assert_gte(indicio.position.y, rolagem.position.y + rolagem.size.y, "%s: seta abaixo da janela" % caminho)
		rolagem.scroll_vertical = 100000
		await wait_process_frames(3)
		assert_false(indicio.visible, "%s: no fim da rolagem o indicio some" % caminho)
	painel.preenche(_galo("Shamo", DESCRICAO_CURTA))
	await wait_process_frames(3)
	assert_false(indicio.visible, "galo de descricao curta: sem indicio")


func test_c2262_rolar_leva_ao_fim_e_preenche_de_outro_galo_volta_ao_topo() -> void:
	var painel: Panel = await _painel()
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	# f853 T3: na placa nova (4 linhas de 336 px) o pior caso real (245 caracteres) cabe sem rolar; a rolagem e provada com
	# um texto de ~380 caracteres, maior que a janela.
	painel.preenche(_galo("Shamo", DESCRICAO_LONGA.repeat(6)))
	await wait_process_frames(3)
	rolagem.scroll_vertical = int(rolagem.get_v_scroll_bar().max_value)
	await wait_process_frames(2)
	assert_gt(rolagem.scroll_vertical, 0, "o texto longo e maior que a janela e rola ate o fim")
	painel.preenche(_galo("HellGalo", DESCRICAO_CURTA))
	assert_eq(rolagem.scroll_vertical, 0, "preenche de outro galo volta a rolagem ao topo")
