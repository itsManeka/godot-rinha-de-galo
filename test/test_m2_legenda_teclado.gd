extends GutTest

## M2 (round 2): legenda de teclas do ringue. Sem Garra, a legenda e a de sempre; com Garra cheia ganha "E: canto". A
## placa e escura e translucida, como os outros textos do HUD (`PecasUI.caixa_escura`).


func test_sem_garra_a_legenda_e_a_de_sempre() -> void:
	assert_eq(LeituraLuta.texto_da_dica(false), LeituraLuta.DICA_TECLADO, "sem Garra, sem a tecla do Canto")
	assert_false(LeituraLuta.texto_da_dica(false).contains("E: canto"), "E nao aparece sem Garra")


func test_com_garra_a_legenda_mostra_a_tecla_do_canto() -> void:
	var texto: String = LeituraLuta.texto_da_dica(true)
	assert_true(texto.begins_with(LeituraLuta.DICA_TECLADO), "a legenda base continua")
	assert_true(texto.ends_with("E: canto"), "a tecla E do Canto entra no fim")

