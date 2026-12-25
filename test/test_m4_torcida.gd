extends GutTest

# M4: a regra de ringue `torcida` (medidor, bonus de folego, virada), no simulador e no `Ringue`.

var _visual_antes: bool = false
var _antes: Dictionary = {}


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	_antes = {
		"tipo": Global.get_tipo_luta_iniciado(), "luta": Global.luta_campanha, "sel": Global.get_galo_selecionado(),
		"inimigo": Global.get_galo_inimigo(), "nivel": Global.nivel_ia,
	}


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Global.set_tipo_luta_iniciado(_antes["tipo"])
	Global.luta_campanha = _antes["luta"]
	Global.set_galo_selecionado(_antes["sel"])
	Global.set_galo_inimigo(_antes["inimigo"])
	Global.nivel_ia = _antes["nivel"]


func _lutador() -> Lutador:
	Lutador.sem_visual = true
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(GaloManager.get_galo_por_raca("Índio Combatente"), Controlador.new())
	lutador.fisica_manual = true
	return lutador


func test_apoio_pende_vira_e_da_folego_so_ao_apoiado() -> void:
	var apoio: ApoioDaTorcida = ApoioDaTorcida.new()
	watch_signals(apoio)
	assert_eq(apoio.apoiado(), ApoioDaTorcida.NINGUEM)
	assert_false(apoio.feito(ApoioDaTorcida.RIVAL), "o primeiro apoio nao e virada")
	assert_eq(apoio.fator_de_folego(ApoioDaTorcida.RIVAL), ApoioDaTorcida.BONUS_DE_FOLEGO)
	assert_eq(apoio.fator_de_folego(ApoioDaTorcida.JOGADOR), 1.0)
	apoio.feito(ApoioDaTorcida.JOGADOR)
	assert_true(apoio.feito(ApoioDaTorcida.JOGADOR), "passou para o jogador")
	assert_signal_emit_count(apoio, "virou", 1)
	for i: int in 10:
		apoio.feito(ApoioDaTorcida.JOGADOR)
	assert_eq(apoio.valor, ApoioDaTorcida.PEDACOS, "o medidor tem teto")


func test_golpe_forte_e_esquiva_mexem_golpe_fraco_nao() -> void:
	var a: Lutador = _lutador()
	var b: Lutador = _lutador()
	var apoio: ApoioDaTorcida = ApoioDaTorcida.new()
	apoio.ligar(a, b)
	a.golpe_acertou.emit(b, false, 0.0)
	assert_eq(apoio.valor, 0, "golpe fraco nao mexe")
	a.golpe_acertou.emit(b, true, 0.0)
	assert_eq(apoio.valor, 1)
	assert_eq(a.fator_folego_torcida, ApoioDaTorcida.BONUS_DE_FOLEGO)
	assert_eq(b.fator_folego_torcida, 1.0)
	b.esquivou_de_golpe.emit()
	b.esquivou_de_golpe.emit()
	assert_eq(apoio.valor, -1)
	assert_eq(a.fator_folego_torcida, 1.0)
	assert_eq(b.fator_folego_torcida, ApoioDaTorcida.BONUS_DE_FOLEGO)


func test_folego_volta_25_por_cento_mais_rapido() -> void:
	var sem: Lutador = _lutador()
	var com: Lutador = _lutador()
	com.fator_folego_torcida = ApoioDaTorcida.BONUS_DE_FOLEGO
	sem.folego = 0.0
	com.folego = 0.0
	sem._recuperar_folego(0.5)
	com._recuperar_folego(0.5)
	assert_almost_eq(com.folego, sem.folego * 1.25, 0.001)


func test_medidor_enche_do_centro_para_o_lado() -> void:
	var acesos: Array[int] = []
	for i: int in 6:
		if MedidorTorcida.aceso(i, 2):
			acesos.append(i)
	assert_eq(acesos, [1, 2])
	acesos = []
	for i: int in 6:
		if MedidorTorcida.aceso(i, -3):
			acesos.append(i)
	assert_eq(acesos, [3, 4, 5])


func test_simulador_aplica_a_regra() -> void:
	var a: Galo = GaloManager.get_galo_por_raca("Índio Combatente")
	var b: Galo = GaloManager.get_galo_por_raca("Leghorn")
	var mexeu: int = 0
	for semente: int in 30:
		var r: Dictionary = SimuladorLuta.lutar(a, b, 3, 3, semente, null, null, "", {"regra": RegraRingue.TORCIDA})
		assert_between(int(r["torcida"]), -ApoioDaTorcida.PEDACOS, ApoioDaTorcida.PEDACOS)
		mexeu += 1 if int(r["torcida"]) != 0 else 0
		assert_eq(int(SimuladorLuta.lutar(a, b, 3, 3, semente)["torcida"]), 0, "sem a regra, sem medidor")
	assert_gt(mexeu, 0)


func test_no_ringue_o_medidor_aparece_e_avisa_a_virada() -> void:
	var luta: LutaDef = null
	for candidata: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), "centrao").lutas:
		if candidata.id == "centrao_mototaxi":
			luta = candidata
	Global.set_galo_selecionado(GaloManager.get_galo_por_raca("Índio Combatente"))
	Global.prepara_luta_campanha(luta)
	var ringue: Ringue = (load("res://Ringue.tscn") as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	assert_not_null(ringue.apoio, "regra ligada no Centrao")
	assert_not_null(ringue.hud_luta.torcida)
	ringue.inimigo.golpe_acertou.emit(ringue.jogador, true, 0.0)
	ringue.jogador.esquivou_de_golpe.emit()
	ringue.jogador.esquivou_de_golpe.emit()
	assert_true(ringue.hud_luta.torcida.aviso.visible)
	assert_eq(ringue.hud_luta.torcida.aviso.text, "A TORCIDA VIROU!")
	assert_eq(ringue.hud_luta.torcida.legenda.text, "TORCIDA COM VOCÊ")
