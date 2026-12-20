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
const PLACA: Rect2 = Rect2(24, 8, 330, 202)

# Offsets (esq, topo, dir, base) relativos a placa, derivados da yaml: titulo (40,14,300,20); retrato 96 em (65,36); rotulos
# x 186 w 100 e valores x 276 w 40, y 45/67/89/111, h 12; descricao (40,132,298,70) ancorada na base da placa (202 de altura:
# top = 124 - 202, bottom = 194 - 202). Cada no listado e a excecao a herdar do `PainelGalo.tscn` registrada no 04-plan.
const OVERRIDES_DO_REI: Dictionary = {
	"Raca": [16.0, 6.0, 316.0, 26.0],
	"Retrato": [41.0, 28.0, 137.0, 124.0],
	"TamanhoTexto": [162.0, 37.0, 262.0, 49.0],
	"Tamanho": [252.0, 37.0, 292.0, 49.0],
	"ForcaTexto": [162.0, 59.0, 262.0, 71.0],
	"Forca": [252.0, 59.0, 292.0, 71.0],
	"VelocidadeTexto": [162.0, 81.0, 262.0, 93.0],
	"Velocidade": [252.0, 81.0, 292.0, 93.0],
	"ResistenciaTexto": [162.0, 103.0, 262.0, 115.0],
	"Resistencia": [252.0, 103.0, 292.0, 115.0],
	"Rolagem": [16.0, -78.0, 314.0, -8.0],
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
				# `Raca` x `Retrato` do galo: a caixa minima do Label (23) passa dos 20 da yaml e herda o 1 px de sobra do
				# `PainelGalo.tscn` (retrato com margem transparente no topo); a yaml aprovada o mantem assim
				if rotulo == "Raca" and nome_no == "PainelGalo/Retrato":
					continue
				var cobre: Rect2 = cobrem[nome_no]
				assert_false(rect.intersects(cobre), "campeao %d: %s %s coberto por %s %s" % [fase, rotulo, rect, nome_no, cobre])
		for nome_no: String in ["Campeao", "Nome", "Voltar", "Lutar"]:
			var rect: Rect2 = _rect_na_cena(rei.get_node(nome_no) as Control, rei)
			assert_true(QUADRO.encloses(rect), "campeao %d: %s %s fora de 0-480 x 0-270" % [fase, nome_no, rect])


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
