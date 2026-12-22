extends GutTest

# f770 T8: Aviario na composicao (`aviario.yaml`) com o painel da T7. `Quantidade` le `Dados.get_qtd_racao()` (C358),
# usar racao nao mexe na economia (C359), `Voltar` visivel/tocavel e sem cobertura do painel (C360).
# Save proprio (`Melhorar` grava): o save real nunca e tocado.

const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const RACA: String = "Rhode Island Red"
# f853 T3: o aviario vive no quadro 480x270 inteiro, alvo fixo de 34 px
const AREA_X_MIN: float = 0.0
const AREA_X_MAX: float = 480.0
const AREA_Y_MAX: float = 270.0
const ALVO_QUADRO: float = 34.0

var _caminho_anterior: String = ""
var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	Dados.caminho_save = "user://t_aviario_f770.json"
	Dados.galos.clear()
	Dados.galos.append((GaloManager.get_galo_por_raca(RACA) as Galo).duplicate() as Galo)
	Dados.qtd_racao_especial = 2


func after_each() -> void:
	for caminho: String in [Dados.caminho_save, Dados.caminho_save + ".tmp"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(caminho)
	Dados.caminho_save = _caminho_anterior
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


func _aviario() -> Control:
	var no: Control = (load(CENA_AVIARIO) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	await wait_process_frames(3)
	return no


func test_C358_quantidade_acompanha_a_racao_e_sem_racao_o_cta_desliga() -> void:
	var aviario: Control = await _aviario()
	var quantidade: Label = aviario.get_node("Quantidade") as Label
	var usar: Button = aviario.get_node("Melhorar") as Button
	assert_eq(quantidade.text, "2", "C358: Quantidade vem de Dados.get_qtd_racao()")
	assert_eq(usar.theme_type_variation, &"Cta", "C358: Usar racao e a acao principal (cta)")
	assert_false(usar.disabled, "C358: com racao o botao fica habilitado")
	aviario._on_GridGalos_selecionou(Dados.get_galos()[0])
	aviario._on_Melhorar_button_down()
	assert_eq(quantidade.text, "1", "C358: Quantidade atualiza depois de usar racao")
	assert_false(usar.disabled, "C358: com 1 racao o botao segue habilitado")
	aviario._on_Melhorar_button_down()
	assert_eq(Dados.get_qtd_racao(), 0, "C358: a ultima racao foi usada")
	assert_eq(quantidade.text, "0", "C358: Quantidade mostra 0 sem racao")
	assert_true(usar.disabled, "C358: sem racao o Usar racao fica desabilitado")
	assert_eq(usar.theme_type_variation, &"Cta", "C358: desabilitado continua cta (estilo desligado)")


func test_C358_degenerado_entrar_sem_racao_nasce_desligado() -> void:
	Dados.qtd_racao_especial = 0
	var aviario: Control = await _aviario()
	assert_eq((aviario.get_node("Quantidade") as Label).text, "0", "C358: Quantidade 0 ao entrar")
	assert_true((aviario.get_node("Melhorar") as Button).disabled, "C358: sem racao o botao nasce desabilitado")


func test_f853_rotulo_quantidade_e_valor_verde_separados_como_na_spec() -> void:
	var aviario: Control = await _aviario()
	var rotulo: Label = aviario.get_node("QuantidadeLabel") as Label
	var valor: Label = aviario.get_node("Quantidade") as Label
	assert_eq(rotulo.text, "Rações que você tem:", "o rotulo e so o texto fixo")
	assert_eq(valor.text, str(Dados.get_qtd_racao()), "o valor e so o numero da racao")
	assert_true(valor.has_theme_color_override("font_color"), "o valor tem cor propria")
	assert_eq(valor.get_theme_color("font_color"), Color(0.301961, 0.835294, 0.14902, 1), "valor em verde")
	assert_eq(rotulo.position, Vector2(120, 238), "rotulo em 120,238, na ficha do rodape")
	assert_eq(valor.position, Vector2(260, 238), "valor em 260,238, ao lado do rotulo")


func test_f853_borda_racao_de_dois_digitos_cabe_na_largura_do_valor() -> void:
	Dados.qtd_racao_especial = 12
	var aviario: Control = await _aviario()
	var valor: Label = aviario.get_node("Quantidade") as Label
	assert_eq(valor.text, "12", "racao com 2 digitos")
	# Largura do texto pela fonte contra a do no no .tscn (offset 246..294 = 48 px): o `size` do Control ja cresce ate o
	# minimo, entao compara-lo com `get_minimum_size()` nao mede nada
	var fonte: Font = valor.get_theme_font("font")
	var tamanho: int = valor.get_theme_font_size("font_size")
	var largura_texto: float = fonte.get_string_size(valor.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	assert_lte(largura_texto, valor.offset_right - valor.offset_left, "o valor de 2 digitos cabe nos 48 px do no")


func test_C359_usar_racao_nao_altera_dinheiro() -> void:
	Dados.dinheiro = 123.5
	var aviario: Control = await _aviario()
	var antes: float = Dados.dinheiro
	aviario._on_GridGalos_selecionou(Dados.get_galos()[0])
	aviario._on_Melhorar_button_down()
	assert_eq(Dados.get_qtd_racao(), 1, "C359: a racao foi de fato usada")
	assert_eq(Dados.dinheiro, antes, "C359: dinheiro antes = depois de usar racao")


func test_C360_voltar_visivel_tocavel_e_sem_cobertura() -> void:
	var aviario: Control = await _aviario()
	var voltar: Button = aviario.get_node("Voltar") as Button
	var r: Rect2 = voltar.get_rect()
	assert_true(voltar.is_visible_in_tree(), "C360: Voltar visivel")
	assert_false(voltar.disabled, "C360: Voltar tocavel")
	assert_ne(voltar.mouse_filter, Control.MOUSE_FILTER_IGNORE, "C360: Voltar recebe toque")
	assert_gte(r.size.x, ALVO_QUADRO, "C360: Voltar largura >= ALVO")
	assert_gte(r.size.y, ALVO_QUADRO, "C360: Voltar altura >= ALVO")
	assert_gte(r.position.x, AREA_X_MIN, "C360: Voltar dentro da area segura (x)")
	assert_lte(r.end.x, AREA_X_MAX, "C360: Voltar dentro da area segura (x fim)")
	assert_lte(r.end.y, AREA_Y_MAX, "C360: Voltar dentro da area segura (y fim)")
	for nome_no: String in ["GridGalos", "PainelGalo"]:
		var no_rect: Rect2 = (aviario.get_node(nome_no) as Control).get_rect()
		assert_false(r.intersects(no_rect), "C360: %s nao cobre o Voltar" % nome_no)
	for irmao: Node in aviario.get_children():
		if irmao == voltar or irmao.get_index() < voltar.get_index() or not (irmao is Control):
			continue
		var c: Control = irmao as Control
		var cobre: bool = c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_rect().intersects(r)
		assert_false(cobre, "C360: %s (desenhado depois) nao cobre o Voltar" % c.name)


func test_rolagem_da_descricao_nao_cobre_a_resistencia() -> void:
	var aviario: Control = await _aviario()
	var painel: Control = aviario.get_node("PainelGalo") as Control
	var rolagem: Rect2 = (painel.get_node("Rolagem") as Control).get_rect()
	for nome_no: String in ["Resistencia", "ResistenciaTexto"]:
		var linha: Rect2 = (painel.get_node(nome_no) as Control).get_rect()
		assert_false(rolagem.intersects(linha), "%s nao fica coberta pela rolagem %s" % [nome_no, rolagem])
