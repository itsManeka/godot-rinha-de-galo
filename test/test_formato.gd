extends GutTest

# Formatador unico de dinheiro (f770 T1): virgula so na exibicao; Dados, save e economia seguem em float.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_CONCLUIDA := "res://menus/LutaConcluida.tscn"

var _dinheiro: float = 0.0
var _resultado: Variant = null
var _aposta: float = 0.0
var _tipo: Variant = null


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_resultado = Global.resultado_luta
	_aposta = Global.valor_aposta
	_tipo = Global.tipo_luta_iniciado


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Global.resultado_luta = _resultado
	Global.valor_aposta = _aposta
	Global.tipo_luta_iniciado = _tipo


func _instancia(caminho: String) -> Control:
	var no: Control = (load(caminho) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	return no


func test_C334_dinheiro_literais_do_caso() -> void:
	assert_eq(Formato.dinheiro(0.0), "0,00", "C334: zero")
	assert_eq(Formato.dinheiro(-5.5), "-5,50", "C334: negativo")
	assert_eq(Formato.dinheiro(160.0), "160,00", "C334: saldo inicial")
	assert_eq(Formato.dinheiro(0.005), "0,01", "C334: arredondamento do %.2f")
	assert_eq(Formato.dinheiro(1234.567), "1234,57", "C334: sem separador de milhar")


func test_C335_exibir_saldo_nao_muda_dinheiro_nem_save() -> void:
	Dados.dinheiro = 160.0
	var menu: Control = _instancia(CENA_MENU)
	assert_eq((menu.get_node("Dinheiro") as Label).text, "160,00", "C335: menu exibe com virgula")
	var loja: Control = _instancia(CENA_LOJA)
	assert_eq((loja.get_node("SeuDinheiro") as Label).text, "160,00", "C335: loja exibe com virgula")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_dados_luta(Global.resultado.EMPATE, 0.0)
	var concluida: Control = _instancia(CENA_CONCLUIDA)
	assert_eq((concluida.get_node("GanhosValor") as Label).text, "10,00", "C335: ganhos exibidos com virgula")
	assert_eq(typeof(Dados.dinheiro), TYPE_FLOAT, "C335: Dados.dinheiro segue float")
	assert_eq(Dados.dinheiro, 170.0, "C335: saldo inicial mais o cache do empate")
	Dados.salva()
	var texto: String = FileAccess.get_file_as_string(Dados.caminho_save)
	assert_eq(texto.find("170,00"), -1, "C335: save sem virgula")
	var lido: Variant = JSON.parse_string(texto)
	assert_eq(typeof(lido), TYPE_DICTIONARY, "C335: save e JSON de objeto")
	var estado: Dictionary = lido
	assert_eq(typeof(estado["dinheiro"]), TYPE_FLOAT, "C335: dinheiro salvo e numero")
	assert_eq(estado["dinheiro"], 170.0, "C335: JSON salvo tem 170.0")


func test_C336_nenhum_menus_gd_usa_percent_2f() -> void:
	var dir: DirAccess = DirAccess.open("res://menus")
	assert_not_null(dir, "abriu res://menus")
	var arquivos: Array[String] = []
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		if not dir.current_is_dir() and nome.ends_with(".gd"):
			arquivos.append("res://menus".path_join(nome))
		nome = dir.get_next()
	dir.list_dir_end()
	assert_gt(arquivos.size(), 0, "achou os .gd de menus")
	assert_true("res://menus/LutaConcluida.gd" in arquivos, "LutaConcluida.gd esta na varredura")
	var achados: Array[String] = []
	for arq in arquivos:
		if FileAccess.get_file_as_string(arq).find("%.2f") >= 0:
			achados.append(arq)
	assert_eq(achados.size(), 0, "C336: formato de 2 casas em menus/*.gd: " + "; ".join(PackedStringArray(achados)))


func test_C337_pontos_de_exibicao_usam_o_formatador() -> void:
	var menu: Control = _instancia(CENA_MENU)
	assert_string_contains(menu.texto_rinha(), "R$20,00", "C337: frase da Rinha")
	assert_eq(CheatsLoja.aplica("macacoagiota", true), "Adicionou R$ 500,00.", "C337: mensagem do cheat")
