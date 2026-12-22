extends GutTest

# f853 T4 / f854 T7: o `ReiDosGalos` no quadro 480x270 (yaml aprovada `rei_dos_galos.yaml`, T3): placa de 330x202 que
# herda do `PainelGalo.tscn` e sobrescreve so os nos listados em `OVERRIDES_DO_REI` (largura da placa, `Raca`, os 4 valores
# de atributo e a janela da `Rolagem`, 5 linhas de 298 px). Os valores esperados vem da yaml (coordenadas absolutas do quadro
# menos a origem da placa), nunca da cena sob teste.

const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const CENA_PAINEL: String = "res://menus/PainelGalo.tscn"
const CAMPEOES: int = 5
const QUADRO: Rect2 = Rect2(0, 0, 480, 270)
const PIOR_CASO: String = "res://dados/galos/plymouth_rock.tres"
const LINHAS_DA_DESCRICAO: int = 5
const PIOR_CASO_CARACTERES: int = 245

# Placa da yaml: x 24-354 (330 de largura), y 8-210 (202 de altura)
# f857 T8 (correcao 1): placa x 24-354, y 8-214 (206 de altura): a borda volta a y 8 (margem de e88c8ec); a base fica em 214
# e `Voltar`/`Lutar` descem para y 220 (correcao 2, respiro de 6 px). Para caber, a folga interna de cima encurta: `Raca` 2-25 (caixa minima de 23 px),
# `Retrato` 25-121 (96 px, quadro do f770), `Rolagem` 121-191 (5 linhas de 70 px); a 5a linha fica 1 px acima da moldura
# de 14 px (folga > 0).
const PLACA: Rect2 = Rect2(24, 8, 330, 206)

# Offsets (esq, topo, dir, base) relativos a placa, derivados da yaml: titulo (40,14,300,20); retrato 96 em (65,25) (f857 T8
# correcao 1: topo 25, base 121); rotulos x 186 w 100 e valores x 276 w 40, y 45/67/89/111, h 12; descricao (janela `Rolagem`,
# 5 linhas de 70 px) com topo a 121 e base a 191 da placa (206 de altura: top = H - 85, bottom = H - 15). Cada no listado
# e a excecao a herdar do `PainelGalo.tscn` registrada no 04-plan.
const OVERRIDES_DO_REI: Dictionary = {
	"Raca": [16.0, 2.0, 316.0, 25.0],
	"Retrato": [41.0, 25.0, 137.0, 121.0],
	"TamanhoTexto": [162.0, 37.0, 262.0, 49.0],
	"Tamanho": [252.0, 37.0, 292.0, 49.0],
	"ForcaTexto": [162.0, 59.0, 262.0, 71.0],
	"Forca": [252.0, 59.0, 292.0, 71.0],
	"VelocidadeTexto": [162.0, 81.0, 262.0, 93.0],
	"Velocidade": [252.0, 81.0, 292.0, 93.0],
	"ResistenciaTexto": [162.0, 103.0, 262.0, 115.0],
	"Resistencia": [252.0, 103.0, 292.0, 115.0],
	"Rolagem": [16.0, -85.0, 314.0, -15.0],
}
const ROTULOS_DO_PAINEL: Array[String] = [
	"Raca", "TamanhoTexto", "Tamanho", "ForcaTexto", "Forca", "VelocidadeTexto", "Velocidade", "ResistenciaTexto", "Resistencia", "Rolagem"
]

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo


func _rei(fase: int) -> Control:
	Global.campeao = fase
	var no: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	# Espera a entrada (tween do MovimentoUI no painel) assentar antes de medir
	await wait_seconds(0.5)
	return no


func _offsets(no: Control) -> Array:
	return [no.offset_left, no.offset_top, no.offset_right, no.offset_bottom]


func _linha(texto: RichTextLabel) -> float:
	return ceilf(texto.get_theme_font("normal_font").get_height(texto.get_theme_font_size("normal_font_size"))) + float(texto.get_theme_constant("line_separation"))


# Retangulo do no em coordenadas da cena (sem o deslocamento da raiz)
func _rect_na_cena(no: Control, raiz: Control) -> Rect2:
	var global: Rect2 = no.get_global_rect()
	return Rect2(global.position - raiz.global_position, global.size)


func test_c2287_geometria_do_rei_placa_de_330_e_overrides_so_nos_nos_da_lista() -> void:
	# Fora da arvore: `_ready` do painel nao roda e nao reescreve o topo da `Rolagem`
	var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	autofree(rei)
	var base: Control = (load(CENA_PAINEL) as PackedScene).instantiate() as Control
	autofree(base)
	var placa: Control = rei.get_node("PainelGalo") as Control
	assert_eq(placa.offset_right - placa.offset_left, PLACA.size.x, "PainelGalo: largura da placa do Rei e %s" % PLACA.size.x)
	assert_eq(placa.offset_bottom - placa.offset_top, PLACA.size.y, "PainelGalo: altura da placa do Rei e %s" % PLACA.size.y)
	assert_eq([placa.offset_left, placa.offset_top], [PLACA.position.x, PLACA.position.y], "PainelGalo: placa na posicao da yaml")
	for nome_no: String in OVERRIDES_DO_REI:
		var no: Control = rei.get_node("PainelGalo/%s" % nome_no) as Control
		var esperado: Array = OVERRIDES_DO_REI[nome_no]
		assert_eq(str(_offsets(no)), str(esperado), "%s: offsets (esq, topo, dir, base) %s diferem da yaml %s" % [nome_no, _offsets(no), esperado])
	var rolagem: Control = rei.get_node("PainelGalo/Rolagem") as Control
	assert_eq([rolagem.anchor_top, rolagem.anchor_bottom], [1.0, 1.0], "Rolagem: ancoras vertical presas na base da placa")
	# Qualquer outro no da placa (fora da lista de overrides) herda os offsets do `PainelGalo.tscn`
	var herdados: int = 0
	var pilha: Array[Node] = base.get_children()
	while not pilha.is_empty():
		var no_base: Node = pilha.pop_back()
		pilha.append_array(no_base.get_children())
		var caminho: String = str(base.get_path_to(no_base))
		if OVERRIDES_DO_REI.has(caminho):
			continue
		# f857 T6: `IndicioRolagem` e um Polygon2D (sem offsets); so a existencia na placa do Rei e conferida
		if not no_base is Control:
			assert_not_null(rei.get_node_or_null("PainelGalo/%s" % caminho), "%s: o no existe na placa do Rei" % caminho)
			continue
		herdados += 1
		var no_rei: Control = rei.get_node("PainelGalo/%s" % caminho) as Control
		assert_not_null(no_rei, "%s: o no existe na placa do Rei" % caminho)
		assert_eq(str(_offsets(no_rei)), str(_offsets(no_base as Control)), "%s: fora da lista de overrides, offsets herdados do PainelGalo.tscn" % caminho)
	assert_gte(herdados, 1, "a placa tem ao menos um no fora da lista de overrides (Descricao)")


func test_c2264_rolagem_do_rei_e_multiplo_da_linha_e_tem_ao_menos_uma_linha_nos_5_campeoes() -> void:
	for fase: int in range(CAMPEOES):
		var rei: Control = await _rei(fase)
		var rolagem: ScrollContainer = rei.get_node("PainelGalo/Rolagem") as ScrollContainer
		var texto: RichTextLabel = rei.get_node("PainelGalo/Rolagem/Descricao") as RichTextLabel
		var linha: float = _linha(texto)
		assert_eq(fmod(rolagem.size.y, linha), 0.0, "campeao %d: Rolagem.size.y %s nao e multiplo da linha %s" % [fase, rolagem.size.y, linha])
		assert_gte(rolagem.size.y, linha, "campeao %d: Rolagem.size.y %s menor que uma linha (%s)" % [fase, rolagem.size.y, linha])


func test_c2288_descricao_de_pior_caso_aparece_inteira_em_5_linhas_sem_barra_nos_5_campeoes() -> void:
	var pior: Galo = load(PIOR_CASO) as Galo
	assert_gte(pior.descricao.length(), 220, "o pior caso real (plymouth_rock.tres) segue com a descricao longa")
	for fase: int in range(CAMPEOES):
		var rei: Control = await _rei(fase)
		var painel: Control = rei.get_node("PainelGalo") as Control
		var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
		var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
		var barra: ScrollBar = rolagem.get_v_scroll_bar()
		var linha: float = _linha(texto)
		assert_eq(rolagem.size.y, float(LINHAS_DA_DESCRICAO) * linha, "campeao %d: Rolagem.size.y %s nao e N = %d linhas de %s" % [fase, rolagem.size.y, LINHAS_DA_DESCRICAO, linha])
		# O pior caso real (245 car.) e a descricao do campeao da vez que nao passa de 245 car. cabem inteiros; a de 307/311
		# car. (e-Galo, Hell Galo) rola, como decidido na f853 (decisao 2)
		var galos: Array[Galo] = [pior]
		if Global.get_galo_campeao().get_descricao().length() <= PIOR_CASO_CARACTERES:
			galos.append(Global.get_galo_campeao())
		for galo: Galo in galos:
			painel.call("preenche", galo)
			await wait_process_frames(3)
			var quem: String = "campeao %d, galo %s" % [fase, galo.get_raca()]
			assert_lte(texto.get_line_count(), LINHAS_DA_DESCRICAO, "%s: %d linhas, mais que as %d da janela" % [quem, texto.get_line_count(), LINHAS_DA_DESCRICAO])
			assert_lte(texto.size.y, rolagem.size.y, "%s: Descricao.size.y %s cabe em Rolagem.size.y %s" % [quem, texto.size.y, rolagem.size.y])
			assert_false(barra.visible, "%s: barra de rolagem invisivel" % quem)
			assert_lte(barra.max_value, rolagem.size.y + 0.001, "%s: nada para rolar" % quem)


func test_c2289_nenhum_rotulo_do_painel_coberto_pelo_retrato_ou_pelo_campeao_e_botoes_no_quadro() -> void:
	for fase: int in range(CAMPEOES):
		var rei: Control = await _rei(fase)
		var cobrem: Dictionary = {}
		for nome_no: String in ["PainelGalo/Retrato", "Campeao", "Nome"]:
			cobrem[nome_no] = _rect_na_cena(rei.get_node(nome_no) as Control, rei)
		for rotulo: String in ROTULOS_DO_PAINEL:
			var rect: Rect2 = _rect_na_cena(rei.get_node("PainelGalo/%s" % rotulo) as Control, rei)
			for nome_no: String in cobrem:
				var cobre: Rect2 = cobrem[nome_no]
				assert_false(rect.intersects(cobre), "campeao %d: %s %s coberto por %s %s" % [fase, rotulo, rect, nome_no, cobre])
		for nome_no: String in ["Campeao", "Nome", "Voltar", "Lutar"]:
			var rect: Rect2 = _rect_na_cena(rei.get_node(nome_no) as Control, rei)
			assert_true(QUADRO.encloses(rect), "campeao %d: %s %s fora de 0-480 x 0-270" % [fase, nome_no, rect])


# f857 T8: composicao de um campeao. O nome (etiqueta) nao cobre o retrato do campeao (antes 12 px de sobreposicao), a 5a
# linha da descricao termina acima da moldura da placa (folga > 0) e a `Raca` nao cruza o `Retrato` (antes 1 px).
func _confere_composicao(fase: int, quem: String) -> void:
	var rei: Control = await _rei(fase)
	var campeao: Rect2 = _rect_na_cena(rei.get_node("Campeao") as Control, rei)
	var nome: Rect2 = _rect_na_cena(rei.get_node("Nome") as Control, rei)
	assert_false(campeao.intersects(nome), "%s: Nome %s sobrepoe o retrato do campeao %s" % [quem, nome, campeao])
	var placa: Control = rei.get_node("PainelGalo") as Control
	var rolagem: Rect2 = _rect_na_cena(rei.get_node("PainelGalo/Rolagem") as Control, rei)
	var moldura: float = placa.get_theme_stylebox("panel").get_margin(SIDE_BOTTOM)
	var folga: float = _rect_na_cena(placa, rei).end.y - moldura - rolagem.end.y
	assert_gt(folga, 0.0, "%s: 5a linha sem folga ate a moldura da placa (folga %s px)" % [quem, folga])
	var raca: Rect2 = _rect_na_cena(rei.get_node("PainelGalo/Raca") as Control, rei)
	var retrato: Rect2 = _rect_na_cena(rei.get_node("PainelGalo/Retrato") as Control, rei)
	assert_false(raca.intersects(retrato), "%s: Raca %s cruza o Retrato %s" % [quem, raca, retrato])


func test_C2382_rei_laerte_nome_5a_linha_e_raca_x_retrato() -> void:
	await _confere_composicao(4, "rei_laerte")


func test_C2383_rei_maneka_nome_5a_linha_e_raca_x_retrato() -> void:
	await _confere_composicao(3, "rei_maneka")


func test_C2384_rei_viniboy_nome_5a_linha_e_raca_x_retrato() -> void:
	await _confere_composicao(1, "rei_viniboy")


func test_C2385_rei_wilk_nome_5a_linha_e_raca_x_retrato() -> void:
	await _confere_composicao(2, "rei_wilk")


func test_C2386_rei_hellgalo_nome_5a_linha_e_raca_x_retrato() -> void:
	var hell: Galo = load("res://dados/galos/hell_galo.tres") as Galo
	assert_gt(hell.get_descricao().length(), PIOR_CASO_CARACTERES, "rei_hellgalo: o HellGalo tem a descricao longa (5a linha cheia)")
	var rei: Control = await _rei(0)
	rei.get_node("PainelGalo").call("preenche", hell)
	await wait_process_frames(3)
	var texto: RichTextLabel = rei.get_node("PainelGalo/Rolagem/Descricao") as RichTextLabel
	assert_gte(texto.get_line_count(), LINHAS_DA_DESCRICAO, "rei_hellgalo: a descricao enche as 5 linhas da janela")
	await _confere_composicao(0, "rei_hellgalo")


# Luminancia relativa WCAG de uma cor sRGB
func _luminancia(cor: Color) -> float:
	var canais: Array[float] = []
	for c: float in [cor.r, cor.g, cor.b]:
		canais.append(c / 12.92 if c <= 0.03928 else pow((c + 0.055) / 1.055, 2.4))
	return 0.2126 * canais[0] + 0.7152 * canais[1] + 0.0722 * canais[2]


# f857 T8 (correcao 1): a placa do Rei nao sobe alem da margem de e88c8ec (borda superior em y 8). Mutacao: `offset_top` da
# placa de volta a 1.
func test_f857_t8_c1_placa_do_rei_tem_margem_superior_de_e88c8ec() -> void:
	var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	autofree(rei)
	var placa: Control = rei.get_node("PainelGalo") as Control
	assert_gte(placa.offset_top, 8.0, "PainelGalo: margem superior da placa do Rei %s abaixo da de e88c8ec (8)" % placa.offset_top)


# f857 T8 (correcao 2): respiro vertical entre a base da placa e o topo de Voltar/Lutar >= 6 px, igual nos dois. A placa
# fica onde esta (base 214); os botoes descem. Mutacao: `offset_top` do Voltar de volta a 214 zera o respiro dele.
func test_f857_t8_c2_respiro_placa_aos_botoes_do_rei_e_igual_nos_dois() -> void:
	var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	autofree(rei)
	var placa: Control = rei.get_node("PainelGalo") as Control
	var voltar: Control = rei.get_node("Voltar") as Control
	var lutar: Control = rei.get_node("Lutar") as Control
	var respiro_voltar: float = voltar.offset_top - placa.offset_bottom
	var respiro_lutar: float = lutar.offset_top - placa.offset_bottom
	assert_gte(respiro_voltar, 6.0, "Voltar: respiro vertical a partir da placa do Rei %s abaixo de 6" % respiro_voltar)
	assert_gte(respiro_lutar, 6.0, "Lutar: respiro vertical a partir da placa do Rei %s abaixo de 6" % respiro_lutar)
	assert_eq(respiro_voltar, respiro_lutar, "Voltar e Lutar: respiro vertical diferente do Rei (%s x %s)" % [respiro_voltar, respiro_lutar])


func test_C2387_contraste_dos_numeros_do_rei_na_placa_e_ao_menos_4_5() -> void:
	var rei: Control = await _rei(0)
	var imagem: Image = (load("res://assets/ui/placa-normal.png") as Texture2D).get_image()
	var fundo: Color = imagem.get_pixel(imagem.get_width() / 2, imagem.get_height() / 2)
	for nome_no: String in ["Tamanho", "Forca", "Velocidade", "Resistencia"]:
		var numero: Label = rei.get_node("PainelGalo/%s" % nome_no) as Label
		var texto: Color = numero.get_theme_color("font_color")
		var a: float = _luminancia(texto)
		var b: float = _luminancia(fundo)
		var razao: float = (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
		assert_gte(razao, 4.5, "%s: contraste %s:1 (texto %s sobre a placa %s) abaixo de 4,5:1" % [nome_no, snappedf(razao, 0.01), texto, fundo])


func test_c2291_preenche_roda_para_os_5_campeoes_e_o_nome_cabe_na_etiqueta() -> void:
	var nomes: Array[String] = ["Wendel", "Viniboy", "Wilk", "Maneka", "Laerte"]
	for fase: int in range(CAMPEOES):
		var rei: Control = await _rei(fase)
		var etiqueta: Label = rei.get_node("Nome") as Label
		assert_eq(etiqueta.text, nomes[fase], "campeao %d: etiqueta com o nome" % fase)
		var fonte: Font = etiqueta.get_theme_font("font")
		var corpo: int = etiqueta.get_theme_font_size("font_size")
		var largura: float = fonte.get_string_size(etiqueta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		var util: float = etiqueta.size.x - etiqueta.get_theme_stylebox("normal").get_minimum_size().x
		assert_lte(largura, util, "campeao %d: nome %s (%s px) cabe na etiqueta (%s px uteis)" % [fase, etiqueta.text, largura, util])
		var galo: Galo = Global.get_galo_campeao()
		assert_eq((rei.get_node("PainelGalo/Raca") as Label).text, galo.get_raca(), "campeao %d: o painel foi preenchido com o galo do campeao" % fase)
		assert_not_null((rei.get_node("PainelGalo/Retrato") as TextureRect).texture, "campeao %d: o galo tem retrato" % fase)
