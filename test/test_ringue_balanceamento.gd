extends GutTest

# Ringue le tempo, K.O. e intervalo/valor das apostas da plateia do recurso Balanceamento (f638).

const CENA_RINGUE := "res://Ringue.tscn"


var _galo_anterior: Galo = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)


func _ringue(bal: Balanceamento) -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	if bal != null:
		ringue.balanceamento = bal
	add_child_autofree(ringue)
	return ringue


func test_C88_ringue_padrao_tem_60s_aposta_2_e_ko_1_5_apos_ready() -> void:
	var ringue: Ringue = _ringue(null)
	assert_eq(ringue.tempo, 60, "tempo da rinha apos _ready")
	assert_eq(ringue.timer_aposta.wait_time, 2.0, "1o disparo do TimerAposta continua 2.0")
	assert_eq(ringue.timer_terminou.wait_time, 1.5, "TimerTerminou (K.O.) 1.5 apos _ready")


func test_C88_ringue_tempo_e_ko_vem_do_recurso_duplicado() -> void:
	var bal: Balanceamento = Balanceamento.padrao().duplicate() as Balanceamento
	bal.tempo_rinha = 7
	bal.tempo_ko = 0.25
	var ringue: Ringue = _ringue(bal)
	assert_eq(ringue.tempo, 7, "tempo vem do recurso")
	assert_eq(ringue.timer_terminou.wait_time, 0.25, "K.O. vem do recurso")
	assert_eq(ringue.label_tempo.text, "07", "label mostra o tempo do recurso")


func test_C89_intervalo_da_aposta_sai_do_recurso_duplicado() -> void:
	var bal: Balanceamento = Balanceamento.padrao().duplicate() as Balanceamento
	# min == max: randf_range devolve exatamente o limite, sem depender de seed
	bal.intervalo_aposta_min = 0.5
	bal.intervalo_aposta_max = 0.5
	bal.aposta_plateia_min = 3.0
	bal.aposta_plateia_max = 3.0
	var ringue: Ringue = _ringue(bal)
	var total_antes: float = ringue.aposta.get_total_aposta()
	ringue._on_TimerAposta_timeout()
	assert_eq(ringue.timer_aposta.wait_time, 0.5, "TimerAposta reprogramado dentro do intervalo do recurso (0.5)")
	assert_almost_eq(ringue.aposta.get_total_aposta() - total_antes, 3.0, 0.0001, "aposta da plateia vem do recurso (3.0)")
