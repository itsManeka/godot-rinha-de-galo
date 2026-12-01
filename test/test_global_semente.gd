extends GutTest

# Global.semente_rng guarda a seed efetiva do boot e rng_plateia nasce dela (f642 T3). Testa a funcao que o _ready chama.

var _semente_anterior: int = 0
var _rng_plateia_anterior: RandomNumberGenerator = null


func before_each() -> void:
	_semente_anterior = Global.semente_rng
	_rng_plateia_anterior = Global.rng_plateia


func after_each() -> void:
	Global.semente_rng = _semente_anterior
	Global.rng_plateia = _rng_plateia_anterior
	randomize()


func test_C132_seed_decidida_vira_semente_rng() -> void:
	Global.semente_rng = 0
	Global.aplicar_semente(31337)
	assert_eq(Global.semente_rng, 31337, "seed decidida N grava semente_rng = N")


func test_C132_sem_seed_duas_chamadas_dao_sementes_diferentes() -> void:
	Global.aplicar_semente(null)
	var primeira: int = Global.semente_rng
	Global.aplicar_semente(null)
	assert_ne(Global.semente_rng, primeira, "sem seed, cada chamada sorteia semente_rng por randi() apos randomize()")


func test_C133_rng_plateia_semeado_pela_seed_efetiva() -> void:
	Global.aplicar_semente(4321)
	assert_eq(Global.rng_plateia.seed, 4321, "aplicar_semente(N) semeia rng_plateia com N")


func test_C133_mesma_seed_da_o_mesmo_primeiro_sorteio_da_plateia() -> void:
	Global.aplicar_semente(4321)
	var primeiro: int = Global.rng_plateia.randi()
	Global.aplicar_semente(4321)
	assert_eq(Global.rng_plateia.randi(), primeiro, "duas chamadas com o mesmo N dao o mesmo primeiro randi() da plateia")


func test_C133_rng_plateia_nao_e_a_rng_global() -> void:
	Global.aplicar_semente(4321)
	seed(99)
	var esperado: int = randi()
	Global.aplicar_semente(4321)
	seed(99)
	Global.rng_plateia.randi()
	assert_eq(randi(), esperado, "consumir rng_plateia nao muda o randi() global seguinte")
