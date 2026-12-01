extends GutTest

# Regra pura do lado da aposta (f642 T1). RNG com seed fixa 12345; randi() anotados (valor, %3, %2):
#   1o 1321476956 (2, 0)   2o 17539747 (1, 1)   3o 3348728241 (0, 1)   4o 2863338820 (1, 0)
# Favorito (%3 < 2): 1o = zebra, 2o e 3o = favorito. Empate (%2 == 0 -> GALO): GALO, ADV, ADV, GALO.

const SEED_FIXA: int = 12345


func _sequencia(jogador: int, inimigo: int, n: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FIXA
	var saida: Array[String] = []
	for i in n:
		saida.append("GALO" if ApostaPlateia.lado(jogador, inimigo, rng) == ApostaPlateia.Lado.GALO else "ADV")
	return ",".join(PackedStringArray(saida))


func test_C119_jogador_apanhou_menos_favorece_galo() -> void:
	assert_eq(_sequencia(1, 3, 3), "ADV,GALO,GALO", "1 x 3: sequencia anotada (2 GALO, 1 ADV)")


func test_C120_inimigo_apanhou_menos_favorece_adv() -> void:
	assert_eq(_sequencia(3, 1, 3), "GALO,ADV,ADV", "3 x 1: sequencia espelhada (2 ADV, 1 GALO)")


func test_C121_empate_zero_a_zero_e_cinquenta_cinquenta() -> void:
	assert_eq(_sequencia(0, 0, 4), "GALO,ADV,ADV,GALO", "0 x 0: lados de randi() % 2 anotados")


func test_C122_empate_com_contagem_nao_zero_igual_ao_zero_a_zero() -> void:
	assert_eq(_sequencia(2, 2, 4), "GALO,ADV,ADV,GALO", "2 x 2: mesma sequencia do 0 x 0")
