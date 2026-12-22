extends GutTest

# f862 T5: regra unica papel -> FontVariation (docs/planejamento-implementacao.md, "Regra de texto por papel"). Le o
# estado do PackedScene (sem instanciar: nao dispara _ready nem pede estado do jogo) e confere a fonte de cada no de
# texto citado. Os valores de spacing_top foram MEDIDOS contra a tela da esteira (tabela no 06 da f862); mudar o valor
# reprova C2256, e as tres Fonte*.tres da f852 ficam literais (C2251).

const TITULO: String = "res://menus/fontes/FonteTituloPlaca.tres"
const TEXTO: String = "res://menus/fontes/FonteTextoPlaca.tres"
const ROTULO: String = "res://menus/fontes/FonteRotuloBotao.tres"
const NUMERO_HUD: String = "res://menus/fontes/FonteNumeroHud.tres"
const PROP_FONTE: StringName = &"theme_override_fonts/font"
const PROP_TAMANHO: StringName = &"theme_override_font_sizes/font_size"

const LINHAS: String = "ItemList/Rolagem/VBoxContainer/"


func _propriedade(cena: String, caminho: String, propriedade: StringName) -> Variant:
	var estado: SceneState = (load(cena) as PackedScene).get_state()
	for i: int in estado.get_node_count():
		if str(estado.get_node_path(i)) != "./" + caminho:
			continue
		for p: int in estado.get_node_property_count(i):
			if estado.get_node_property_name(i, p) == propriedade:
				return estado.get_node_property_value(i, p)
	return null


func _fonte_do_no(cena: String, caminho: String) -> String:
	var fonte: Variant = _propriedade(cena, caminho, PROP_FONTE)
	if fonte is Resource:
		return (fonte as Resource).resource_path
	return ""


func _confere(cena: String, esperado: Dictionary) -> void:
	for caminho: String in esperado:
		assert_eq(_fonte_do_no(cena, caminho), esperado[caminho], "%s: no %s usa a fonte do papel" % [cena.get_file(), caminho])


func _spacing_top(caminho: String) -> int:
	var fonte: FontVariation = load(caminho) as FontVariation
	assert_not_null(fonte, "%s carrega como FontVariation" % caminho)
	return fonte.spacing_top


func test_C2243_loja_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	_confere("res://menus/Loja.tscn", {
		"RotuloDinheiro": TEXTO,
		"SeuDinheiro": TEXTO,
		"Mensagem": TEXTO,
		LINHAS + "HBoxContainer/Preco": TEXTO,
		LINHAS + "HBoxContainer2/Preco": TEXTO,
		LINHAS + "HBoxContainer3/Preco": TEXTO,
		LINHAS + "HBoxContainer/Galo": TEXTO,
		LINHAS + "HBoxContainer2/GaloEsp": TEXTO,
		LINHAS + "HBoxContainer3/Racao": TEXTO,
		"Cheat": ROTULO,
		"Voltar": ROTULO,
	})


func test_C2244_aviario_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	_confere("res://menus/Aviario.tscn", {"QuantidadeLabel": TEXTO, "Quantidade": TEXTO, "Voltar": ROTULO, "Melhorar": ROTULO})


func test_C2245_rei_dos_galos_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	_confere("res://menus/ReiDosGalos.tscn", {"Nome": TEXTO, "Voltar": ROTULO, "Lutar": ROTULO})


func test_C2246_apostas_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	_confere("res://menus/Apostas.tscn", {
		"Panel/Apostas": TEXTO,
		"Panel/SeuGalo": TEXTO,
		"Panel/ApostaSeuGalo": TEXTO,
		"Panel/GaloAdv": TEXTO,
		"Panel/ApostaGaloAdv": TEXTO,
	})


func test_C2247_selecionar_galo_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	_confere("res://menus/SelecionarGalo.tscn", {
		"DinheiroLabel": TEXTO,
		"Dinheiro": TEXTO,
		"Voltar": ROTULO,
		"Batalhar": ROTULO,
	})


func test_C2248_luta_concluida_usa_a_fontvariation_do_papel_e_o_12_do_codigo_nao_soma_spacing() -> void:
	_confere("res://menus/LutaConcluida.tscn", {
		"Ganhos": TEXTO,
		"GanhosValor": TITULO,
		"Titulo": TITULO,
		"VoltarMenu": ROTULO,
	})
	var codigo: String = FileAccess.get_file_as_string("res://menus/LutaConcluida.gd")
	assert_false(codigo.contains("add_theme_font_size_override"), "C2248: f854 T6: o codigo nao troca mais o tamanho do Titulo (a caixa 432x72 comporta o 20)")
	assert_false(codigo.contains("spacing_top"), "C2248: o codigo nao soma nada ao spacing_top da variation")
	assert_false(codigo.contains("FontVariation"), "C2248: o codigo nao cria outra variation (a da cena vale)")
	assert_eq(_spacing_top(TITULO), -5, "C2248: o Titulo (20) fica com o spacing_top do papel, sem +12")
	assert_eq(_propriedade("res://menus/LutaConcluida.tscn", "Titulo", PROP_TAMANHO), 20, "C2248: font_size do Titulo na cena segue 20")


func test_C2249_painel_galo_nos_de_texto_usam_a_fontvariation_do_papel() -> void:
	var esperado: Dictionary = {"Raca": TITULO}
	for caminho: String in ["TamanhoTexto", "Tamanho", "ForcaTexto", "Forca", "VelocidadeTexto", "Velocidade", "ResistenciaTexto", "Resistencia"]:
		esperado[caminho] = TEXTO
	_confere("res://menus/PainelGalo.tscn", esperado)
	assert_eq(_propriedade("res://menus/PainelGalo.tscn", "Raca", PROP_TAMANHO), 20, "C2249: Raca segue com font_size 20")


func test_C2250_hud_tempo_30_e_fim_20_usam_a_fontvariation_do_papel() -> void:
	_confere("res://Ringue.tscn", {"Tempo": NUMERO_HUD, "Fim": TITULO})
	assert_eq(_propriedade("res://Ringue.tscn", "Tempo", PROP_TAMANHO), 20, "C2250: Tempo com font_size 20 (f857 T1: cabe na placa)")
	assert_eq(_propriedade("res://Ringue.tscn", "Fim", PROP_TAMANHO), 20, "C2250: Fim segue com font_size 20")
	assert_eq(_propriedade("res://Ringue.tscn", "Tempo", &"theme_override_constants/outline_size"), 2, "C2250: contorno do Tempo inalterado")


func test_C2251_as_tres_fontes_da_f852_mantem_o_spacing_top_do_head() -> void:
	assert_eq(_spacing_top(TITULO), -5, "C2251: FonteTituloPlaca -5 (HEAD)")
	assert_eq(_spacing_top(TEXTO), -2, "C2251: FonteTextoPlaca -2 (HEAD)")
	assert_eq(_spacing_top(ROTULO), -6, "C2251: FonteRotuloBotao -6 (HEAD)")


func test_C2256_spacing_top_por_papel_e_o_valor_medido_contra_a_esteira() -> void:
	assert_eq(_spacing_top(TITULO), -5, "C2256: titulo de placa (20 px) = -5 medido")
	assert_eq(_spacing_top(TEXTO), -2, "C2256: texto de placa e sobre o fundo (10 px) = -2 medido")
	assert_eq(_spacing_top(ROTULO), -6, "C2256: rotulo de botao = -6 medido")
	assert_eq(_spacing_top(NUMERO_HUD), -18, "C2256: numero do HUD (30 px, rotulo em caixa de 46) = -18 medido")
