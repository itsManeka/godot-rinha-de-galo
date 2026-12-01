extends GutTest

# PagamentoLuta (f638 T2). Valores esperados sao literais do codigo original de LutaConcluida (0.25, 0.1, 5000),
# independentes do .tres.


func _bal() -> Balanceamento:
	return Balanceamento.padrao()


func test_C77_vitoria_paga_25_por_cento() -> void:
	assert_eq(PagamentoLuta.vitoria(100.0, _bal()), 25.0, "vitoria com aposta 100 paga 25.0")


func test_C78_empate_paga_10_por_cento() -> void:
	assert_eq(PagamentoLuta.empate(100.0, _bal()), 10.0, "empate com aposta 100 paga 10.0")


func test_C79_derrota_paga_zero() -> void:
	assert_eq(PagamentoLuta.derrota(100.0, _bal()), 0.0, "derrota com aposta 100 paga 0.0")
	assert_eq(PagamentoLuta.derrota(87.35, _bal()), 0.0, "derrota com aposta 87.35 paga 0.0")


func test_C80_rei_dos_galos_paga_5000() -> void:
	assert_eq(PagamentoLuta.rei_dos_galos(_bal()), 5000.0, "Rei dos Galos paga 5000")


func test_C81_pote_nao_redondo_mantem_ordem_aposta_vezes_fator() -> void:
	assert_eq(PagamentoLuta.vitoria(87.35, _bal()), 87.35 * 0.25, "vitoria 87.35 * 0.25 exato")
	assert_eq(PagamentoLuta.empate(87.35, _bal()), 87.35 * 0.1, "empate 87.35 * 0.1 exato")
