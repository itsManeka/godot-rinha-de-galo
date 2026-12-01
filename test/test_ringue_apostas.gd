extends GutTest

# Contadores de ataque recebido ligados aos sinais foi_atacado de Jogador/Inimigo (f642 T2).
# O teste emite o sinal real (nao chama o handler), para que a [connection] do Ringue.tscn seja exercitada.

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _semente_anterior: int = 0
var _rng_plateia_anterior: RandomNumberGenerator = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_semente_anterior = Global.semente_rng
	_rng_plateia_anterior = Global.rng_plateia
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.semente_rng = _semente_anterior
	Global.rng_plateia = _rng_plateia_anterior
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


# Lado da aposta da plateia aplicado pelo Ringue (f642 T3). RNG injetada com seed 12345; sequencias anotadas em
# test_aposta_plateia.gd: 1 x 3 -> ADV,GALO,GALO (jogador apanhou menos: favorito GALO); 3 x 1 -> GALO,ADV,ADV;
# 0 x 0 -> GALO,ADV,ADV,GALO (randi() % 2).
const SEED_FIXA: int = 12345


func _rng_fixa() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_FIXA
	return rng


func _ringue_com_rng(rng: RandomNumberGenerator) -> Ringue:
	var bal: Balanceamento = Balanceamento.padrao().duplicate() as Balanceamento
	bal.aposta_plateia_min = 1.0
	bal.aposta_plateia_max = 1.0
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	ringue.balanceamento = bal
	ringue.rng = rng
	add_child_autofree(ringue)
	return ringue


# Dispara n timeouts e devolve o lado de cada aposta (pelo pote que cresceu 1.0)
func _lados(ringue: Ringue, n: int) -> String:
	var saida: Array[String] = []
	for i in n:
		var galo_antes: float = ringue.aposta.aposta_galo
		ringue._on_TimerAposta_timeout()
		saida.append("GALO" if ringue.aposta.aposta_galo > galo_antes else "ADV")
	return ",".join(PackedStringArray(saida))


func test_C126_jogador_apanhou_mais_aposta_no_inimigo_favorito() -> void:
	var ringue: Ringue = _ringue_com_rng(_rng_fixa())
	ringue.ataques_recebidos_jogador = 3
	ringue.ataques_recebidos_inimigo = 0
	assert_eq(_lados(ringue, 3), "GALO,ADV,ADV", "jogador 3 x 0 inimigo: sequencia anotada (2 ADV, 1 GALO)")


func test_C127_inimigo_apanhou_mais_aposta_no_galo_favorito() -> void:
	var ringue: Ringue = _ringue_com_rng(_rng_fixa())
	ringue.ataques_recebidos_jogador = 0
	ringue.ataques_recebidos_inimigo = 3
	assert_eq(_lados(ringue, 3), "ADV,GALO,GALO", "jogador 0 x 3 inimigo: sequencia anotada (2 GALO, 1 ADV)")


func test_C128_zero_a_zero_no_ringue_e_cinquenta_cinquenta() -> void:
	var ringue: Ringue = _ringue_com_rng(_rng_fixa())
	assert_eq(_lados(ringue, 4), "GALO,ADV,ADV,GALO", "0 x 0: lados de randi() % 2 anotados")


func test_C129_rng_nao_injetada_herda_a_seed_global() -> void:
	Global.aplicar_semente(777)
	var referencia := RandomNumberGenerator.new()
	referencia.seed = 777
	var esperado: Array[String] = []
	for i in 6:
		esperado.append("GALO" if ApostaPlateia.lado(0, 0, referencia) == ApostaPlateia.Lado.GALO else "ADV")
	var ringue_a: Ringue = _ringue_com_rng(null)
	assert_same(ringue_a.rng, Global.rng_plateia, "Ringue A usa o rng da plateia do Global")
	var lados_a: String = _lados(ringue_a, 3)
	var ringue_b: Ringue = _ringue_com_rng(null)
	assert_same(ringue_b.rng, Global.rng_plateia, "Ringue B usa o rng da plateia do Global")
	var lados_b: String = _lados(ringue_b, 3)
	assert_eq(lados_a + "," + lados_b, ",".join(PackedStringArray(esperado)), "A+B continuam a sequencia da seed 777 (6 sorteios)")
	assert_eq(lados_b, ",".join(PackedStringArray(esperado.slice(3, 6))), "B vem dos sorteios 4-6, nao reinicia")


func test_C131_ready_do_ringue_nao_consome_a_rng_global() -> void:
	# Referencia: Ringue com rng injetada (o _ready dos filhos pode sortear; o ramo rng == null nao pode somar nada).
	# Pressupoe que os filhos consomem a RNG global na mesma ordem nos dois ramos (mesma cena, mesmo `seed`).
	seed(4242)
	_ringue_com_rng(_rng_fixa())
	var esperado: int = randi()
	seed(4242)
	_ringue_com_rng(null)
	assert_eq(randi(), esperado, "o _ready do Ringue nao consome a RNG global")


func test_C130_rng_injetada_nao_e_sobrescrita_pelo_ready() -> void:
	var rng: RandomNumberGenerator = _rng_fixa()
	var ringue: Ringue = _ringue_com_rng(rng)
	assert_same(ringue.rng, rng, "o _ready mantem o rng injetado")
	ringue.ataques_recebidos_inimigo = 3
	assert_eq(_lados(ringue, 3), "ADV,GALO,GALO", "sequencia anotada da seed injetada")


func test_C124_sinal_foi_atacado_do_jogador_soma_so_no_contador_do_jogador() -> void:
	var ringue: Ringue = _ringue()
	ringue.jogador.emit_signal("foi_atacado")
	assert_eq(ringue.ataques_recebidos_jogador, 1, "sinal do Jogador soma 1 em ataques_recebidos_jogador")
	assert_eq(ringue.ataques_recebidos_inimigo, 0, "sinal do Jogador nao soma em ataques_recebidos_inimigo")


func test_C125_sinal_foi_atacado_do_inimigo_soma_so_no_contador_do_inimigo() -> void:
	var ringue: Ringue = _ringue()
	ringue.inimigo.emit_signal("foi_atacado")
	assert_eq(ringue.ataques_recebidos_inimigo, 1, "sinal do Inimigo soma 1 em ataques_recebidos_inimigo")
	assert_eq(ringue.ataques_recebidos_jogador, 0, "sinal do Inimigo nao soma em ataques_recebidos_jogador")
