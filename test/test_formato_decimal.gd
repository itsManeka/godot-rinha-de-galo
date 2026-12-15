extends GutTest

# `Formato.decimal` (f770 T7 corr1): numero com virgula decimal so na exibicao (o valor do dado segue float/ponto).


func test_decimal_literais_do_caso() -> void:
	assert_eq(Formato.decimal(0.8), "0,8", "0.8 vira 0,8")
	assert_eq(Formato.decimal(1.0), "1,0", "1.0 mantem a casa decimal (1,0)")
	assert_eq(Formato.decimal(1.6), "1,6", "1.6 vira 1,6")


func test_decimal_vazio_negativo_e_varias_casas() -> void:
	assert_eq(Formato.decimal(0.0), "0,0", "zero")
	assert_eq(Formato.decimal(-0.5), "-0,5", "negativo")
	assert_eq(Formato.decimal(1.25), "1,25", "nao perde casa decimal")


func test_decimal_nao_altera_o_valor_de_origem() -> void:
	var valor: float = 0.8
	var texto: String = Formato.decimal(valor)
	assert_eq(texto, "0,8", "exibe com virgula")
	assert_eq(valor, 0.8, "o numero segue com ponto/float")
	assert_eq(str(valor), "0.8", "str() do dado segue com ponto")
