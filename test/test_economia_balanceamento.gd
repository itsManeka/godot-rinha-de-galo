extends GutTest

# Economia lida de Balanceamento (f638 T3): texto do MenuIniciar, Dados, racao, entrada, pote e precos da Loja.
# Os literais esperados sao os valores originais do jogo, independentes do .tres (o SUT).

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_APOSTAS := "res://menus/Apostas.tscn"
const CENA_LOJA := "res://menus/Loja.tscn"
const TEXTO_RINHA := "Aposte R$20.00 e lute uma rinha com um galo aleatório. Ganhe 25% das apostas se vencer e 10% se terminar em empate."

var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []
var _tipo_luta: Variant = null


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos = Dados.galos.duplicate()
	_tipo_luta = Global.tipo_luta_iniciado


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Global.tipo_luta_iniciado = _tipo_luta


func _cena(caminho: String) -> Node:
	var cena: PackedScene = load(caminho) as PackedScene
	assert_not_null(cena, "%s carrega" % caminho)
	var no: Node = cena.instantiate()
	add_child_autofree(no)
	return no


func test_C83_texto_do_menu_iniciar_montado_e_identico_ao_original() -> void:
	var menu: Control = _cena(CENA_MENU) as Control
	menu.call("_on_Rinha_mouse_entered")
	var descricao: Label = menu.get_node("Descricao") as Label
	assert_eq(descricao.text, TEXTO_RINHA, "C83: texto da Rinha montado do recurso igual ao literal original")


func test_C84_dados_novo_inicia_em_160_sem_o_setup_do_pre_run() -> void:
	var script: GDScript = load("res://Dados.gd") as GDScript
	var novo: Node = script.new() as Node
	assert_eq(novo.get("dinheiro"), 160.0, "C84: instancia nova de Dados inicia em 160.0")
	novo.free()


func test_C85_racao_em_galo_100_100_20_da_110_110_22() -> void:
	var galo: Galo = Galo.new()
	galo.velocidade_maxima = 100
	galo.forca = 100
	galo.resistencia = 20
	galo.aplica_racao()
	assert_eq(galo.get_velocidade_maxima(), 110, "C85: velocidade 100 -> 110")
	assert_eq(galo.get_forca(), 110, "C85: forca 100 -> 110")
	assert_eq(galo.get_resistencia(), 22, "C85: resistencia 20 -> 22")


func test_C86_selecionar_galo_recusa_com_19_99_e_aceita_com_20_deduzindo_20() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Dados.dinheiro = 19.99
	var recusa: Control = _cena(CENA_SELECAO) as Control
	assert_true((recusa.get_node("Batalhar") as Button).disabled, "C86: 19.99 desabilita o Batalhar")
	Dados.dinheiro = 20.00
	var aceita: Control = _cena(CENA_SELECAO) as Control
	assert_false((aceita.get_node("Batalhar") as Button).disabled, "C86: 20.00 habilita o Batalhar")
	aceita.call("cobra_entrada")
	assert_eq(Dados.get_dinheiro(), 0.0, "C86: a entrada deduz 20 do saldo de 20")


func test_C86_apostas_inicia_com_pote_20_mais_20() -> void:
	var apostas: Control = _cena(CENA_APOSTAS) as Control
	assert_eq(apostas.get("aposta_galo"), 20.0, "C86: pote do galo inicia em 20")
	assert_eq(apostas.get("aposta_adv"), 20.0, "C86: pote do adversario inicia em 20")
	assert_eq(apostas.call("get_total_aposta"), 40.0, "C86: total inicial do pote 40")


func test_C87_loja_compra_galo_por_200() -> void:
	Dados.dinheiro = 1000.0
	var loja: Control = _cena(CENA_LOJA) as Control
	loja.call("_on_Galo_button_down")
	assert_eq(Dados.get_dinheiro(), 800.0, "C87: galo normal custa 200")


func test_C87_loja_compra_galo_especial_por_500() -> void:
	Dados.dinheiro = 1000.0
	var loja: Control = _cena(CENA_LOJA) as Control
	loja.call("_on_GaloEsp_button_down")
	assert_eq(Dados.get_dinheiro(), 500.0, "C87: galo especial custa 500")


func test_C87_loja_compra_racao_por_100() -> void:
	Dados.dinheiro = 1000.0
	var antes: int = Dados.get_qtd_racao()
	var loja: Control = _cena(CENA_LOJA) as Control
	loja.call("_on_Racao_button_down")
	assert_eq(Dados.get_dinheiro(), 900.0, "C87: racao custa 100")
	assert_eq(Dados.get_qtd_racao(), antes + 1, "C87: racao entra no estoque")


func test_C104_compra_de_racao_escreve_mensagem_com_especial() -> void:
	Dados.dinheiro = 1000.0
	var loja: Control = _cena(CENA_LOJA) as Control
	loja.call("_on_Racao_button_down")
	var mensagem: Label = loja.get_node("ItemList/VBoxContainer/HBoxContainer5/Mensagem") as Label
	assert_eq(mensagem.text, "Comprou ração especial.", "C104: mensagem da compra de racao")
