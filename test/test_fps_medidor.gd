extends GutTest

# Medidor puro de FPS (janela de 1 s). Sem arvore de cena.


func _alimenta(medidor: FpsMedidor, quadros: int, delta: float) -> int:
	var fechadas: int = 0
	for i: int in quadros:
		if medidor.registrar(delta):
			fechadas += 1
	return fechadas


func test_C215_60_quadros_de_1_60_s_fecham_a_janela_com_atual_60() -> void:
	var medidor: FpsMedidor = FpsMedidor.new()
	assert_eq(_alimenta(medidor, 59, 1.0 / 60.0), 0, "C215: 59 quadros nao fecham a janela")
	assert_eq(medidor.atual, 0, "C215: atual 0 antes da 1a janela")
	assert_true(medidor.registrar(1.0 / 60.0), "C215: o 60o quadro fecha a janela de 1 s")
	assert_eq(medidor.atual, 60, "C215: atual 60 (quadros por segundo da janela)")
	assert_eq(medidor.minimo, 60, "C215: minimo 60 na 1a janela")


func test_C216_quadros_lentos_baixam_o_minimo_e_janela_rapida_nao_o_sobe() -> void:
	var medidor: FpsMedidor = FpsMedidor.new()
	_alimenta(medidor, 20, 0.05)
	assert_eq(medidor.atual, 20, "C216: 20 quadros de 0.05 s dao atual 20")
	assert_eq(medidor.minimo, 20, "C216: minimo 20")
	_alimenta(medidor, 60, 1.0 / 60.0)
	assert_eq(medidor.atual, 60, "C216: a janela rapida seguinte da atual 60")
	assert_eq(medidor.minimo, 20, "C216: minimo nao sobe com a janela rapida")


func test_C217_reiniciar_zera_e_a_1a_janela_volta_a_definir_o_minimo() -> void:
	var medidor: FpsMedidor = FpsMedidor.new()
	_alimenta(medidor, 20, 0.05)
	medidor.reiniciar()
	assert_eq(medidor.atual, 0, "C217: reiniciar zera atual")
	assert_eq(medidor.minimo, 0, "C217: reiniciar zera minimo")
	_alimenta(medidor, 60, 1.0 / 60.0)
	assert_eq(medidor.minimo, 60, "C217: apos reiniciar a 1a janela define o minimo")


func test_C218_delta_zero_e_negativo_e_ignorado() -> void:
	var medidor: FpsMedidor = FpsMedidor.new()
	assert_false(medidor.registrar(0.0), "C218: delta 0 nao fecha janela nem divide por zero")
	assert_false(medidor.registrar(-1.0), "C218: delta negativo nao fecha janela")
	assert_eq(_alimenta(medidor, 5, 0.0), 0, "C218: deltas 0 repetidos nao fecham janela")
	assert_eq(_alimenta(medidor, 59, 1.0 / 60.0), 0, "C218: 59 quadros validos seguem sem fechar")
	assert_false(medidor.registrar(-5.0), "C218: delta negativo nao acumula tempo")
	assert_true(medidor.registrar(1.0 / 60.0), "C218: o 60o quadro valido fecha a janela")
	assert_eq(medidor.atual, 60, "C218: ignorados nao contaram quadro (atual 60)")
