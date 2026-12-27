extends GutTest

# M5, fase 8: o ringue de verdade (relogio curto, selo, encolhimento), a cena da prorrogacao e o Despertar.

const RINGUE: PackedScene = preload("res://Ringue.tscn")

var _estado: Dictionary = {}


func before_each() -> void:
	_estado = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "tipo": Global.tipo_luta_iniciado,
		"luta": Global.luta_campanha, "selecionado": Global.galo_selecionado, "inimigo": Global.galo_inimigo,
		"visual": Lutador.sem_visual,
	}
	Dados.caminho_save = "user://test_m5_torre_ringue.json"
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL).duplicate() as Galo)
	Lutador.sem_visual = false


func after_each() -> void:
	get_tree().paused = false
	Dados.galos.clear()
	Dados.galos.append_array(_estado["galos"])
	Dados.caminho_save = _estado["caminho"]
	Global.tipo_luta_iniciado = _estado["tipo"]
	Global.luta_campanha = _estado["luta"]
	Global.galo_selecionado = _estado["selecionado"]
	Global.galo_inimigo = _estado["inimigo"]
	Global.falas_pendentes = PackedStringArray()
	Lutador.sem_visual = _estado["visual"]
	GeometriaRingue.definir_fator_raio(1.0)


func _ringue(indice: int) -> Ringue:
	var torre: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "torre_tigrinho")
	Global.prepara_luta_campanha(torre.lutas[indice])
	Global.set_galo_selecionado(Dados.galos[0])
	var ringue: Ringue = RINGUE.instantiate() as Ringue
	ringue.variante_mundo = MundoSubViewport.Variante.OFF
	add_child_autofree(ringue)
	return ringue


func test_o_primeiro_andar_abre_com_45_segundos_e_o_selo() -> void:
	var ringue: Ringue = _ringue(0)
	assert_eq(ringue.tempo, 45)
	assert_eq(ringue.label_tempo.text, "45")
	assert_eq(ringue.selo_da_trapaca.text, "RELÓGIO: 45 s")


func test_o_circulo_da_torre_encolhe_com_a_luta() -> void:
	var ringue: Ringue = _ringue(3)
	ringue._aplicar_torre(10.0)
	assert_lt(GeometriaRingue.fator_raio(), 1.0)


func test_a_prorrogacao_toca_a_cena_e_desperta_o_galo() -> void:
	var ringue: Ringue = _ringue(5)
	ringue.tempo = 0
	ringue.inimigo.truque.acabou_o_tempo(ringue.inimigo)
	await wait_process_frames(3)
	assert_not_null(ringue.cena_da_prorrogacao)
	assert_true(get_tree().paused)
	assert_false(ringue.camada_toque.visible)
	ringue.cena_da_prorrogacao.call("concluir")
	await wait_process_frames(2)
	assert_false(get_tree().paused)
	assert_true(ringue.jogador.despertou)
	assert_false(ringue.terminou)
	assert_eq(ringue.tempo, Balanceamento.padrao().tempo_rinha)
	assert_not_null(ringue.aura)
	assert_eq(ringue.selo_da_trapaca.visible, false)
