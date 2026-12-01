extends GutTest

## Decisor puro da seed (SeedSource.decide) e leitura bruta dos args (DebugArgs). Sem arvore de cena, sem RNG global.


func test_digitos_validos_viram_inteiro() -> void:
	assert_eq(SeedSource.decide("42", true), 42, "42 em debug vira o inteiro 42")
	assert_eq(SeedSource.decide("2147483647", true), 2147483647, "MAX_SEED e aceito")
	assert_eq(SeedSource.decide("0", true), 0, "zero e seed valida")


func test_ausente_ou_vazio_devolve_null() -> void:
	assert_null(SeedSource.decide(null, true), "parametro ausente vira sorteio livre")
	assert_null(SeedSource.decide("", true), "string vazia nao e seed")


func test_release_sempre_null() -> void:
	assert_null(SeedSource.decide("42", false), "release ignora ?seed= mesmo com valor valido")
	assert_null(SeedSource.decide("0", false), "a trava de release vale para qualquer valor")


func test_sinal_devolve_null() -> void:
	assert_null(SeedSource.decide("-1", true), "sinal negativo nao e seed")
	assert_null(SeedSource.decide("+1", true), "sinal positivo nao e seed")


func test_letra_devolve_null() -> void:
	assert_null(SeedSource.decide("abc", true), "so letras nao e seed")
	assert_null(SeedSource.decide("4x", true), "digito seguido de letra nao e seed")


func test_acima_do_maximo_devolve_null() -> void:
	assert_null(SeedSource.decide("2147483648", true), "um acima de MAX_SEED vira null")


func test_mesma_seed_mesma_sequencia_seeds_diferentes_divergem() -> void:
	var seed_a: int = SeedSource.decide("42", true)
	var seed_b: int = SeedSource.decide("43", true)
	var rng_1: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_2: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_3: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_1.seed = seed_a
	rng_2.seed = seed_a
	rng_3.seed = seed_b
	var seq_1: Array[int] = []
	var seq_2: Array[int] = []
	var seq_3: Array[int] = []
	for i: int in 8:
		seq_1.append(rng_1.randi())
		seq_2.append(rng_2.randi())
		seq_3.append(rng_3.randi())
	assert_eq(seq_1, seq_2, "mesma seed do decisor gera a mesma sequencia de randi")
	assert_ne(seq_1, seq_3, "seeds diferentes divergem")


func test_leitura_bruta_nativa_e_decisor_compartilhado() -> void:
	var bruto: Variant = DebugArgs.fonte(false, true, PackedStringArray(["--seed=7"]), "seed")
	assert_eq(bruto, "7", "cmdline --seed=7 devolve o valor bruto 7")
	assert_eq(SeedSource.decide(bruto, true), 7, "o mesmo decisor do web converte o bruto nativo")
	var ausente: Variant = DebugArgs.fonte(false, true, PackedStringArray(["--outra"]), "seed")
	assert_null(ausente, "cmdline sem --seed devolve null")
	assert_null(SeedSource.decide(ausente, true), "sem seed o decisor devolve null")
	assert_null(DebugArgs.fonte(false, false, PackedStringArray(["--seed=7"]), "seed"), "release nativo nao le args")
	assert_null(DebugArgs.fonte(true, true, PackedStringArray(["--seed=7"]), "seed"), "web nao le args de usuario")
