extends GutTest

# Primeira luta guiada: a máquina de passos (`TutorialLuta`), o cartão e a ligação com o `Ringue`.

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _luta_anterior: LutaDef = null
var _vencidas_anteriores: PackedStringArray = PackedStringArray()


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_luta_anterior = Global.luta_campanha
	_vencidas_anteriores = Dados.lutas_vencidas.duplicate()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	Global.luta_campanha = _luta_anterior
	Dados.lutas_vencidas = _vencidas_anteriores
	randomize()


func _luta_guiada() -> LutaDef:
	# M1: a luta guiada e a do beco (Tião), a primeira da campanha
	return (load("res://dados/campanha/bairros/beco.tres") as BairroDef).lutas[0]


func _ringue(tipo: Global.tipo_luta, luta: LutaDef) -> Ringue:
	Global.set_tipo_luta_iniciado(tipo)
	Global.luta_campanha = luta
	Dados.lutas_vencidas = PackedStringArray()
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_passos_avancam_com_o_que_cada_cartao_pede() -> void:
	var t: TutorialLuta = TutorialLuta.new()
	assert_eq(t.passo, TutorialLuta.Passo.GOLPE)
	t.esquivou()
	assert_eq(t.passo, TutorialLuta.Passo.GOLPE, "esquivar não conta como golpe")
	t.golpe_acertado(false)
	assert_eq(t.passo, TutorialLuta.Passo.CARREGADO)
	t.golpe_acertado(false)
	assert_eq(t.passo, TutorialLuta.Passo.CARREGADO, "golpe leve não conta como carregado")
	t.golpe_acertado(true)
	assert_eq(t.passo, TutorialLuta.Passo.ESQUIVA)
	t.passar(100.0)
	assert_eq(t.passo, TutorialLuta.Passo.ESQUIVA, "o tempo não passa o cartão de esquiva")
	t.esquivou()
	assert_eq(t.passo, TutorialLuta.Passo.TONTURA)


func test_cartoes_informativos_saem_sozinhos_apos_quatro_segundos() -> void:
	var t: TutorialLuta = TutorialLuta.new()
	t.golpe_acertado(true)
	t.golpe_acertado(true)
	t.esquivou()
	t.passar(TutorialLuta.TEMPO_INFORMATIVO - 0.1)
	assert_eq(t.passo, TutorialLuta.Passo.TONTURA)
	t.passar(0.2)
	assert_eq(t.passo, TutorialLuta.Passo.FOLEGO)
	t.passar(TutorialLuta.TEMPO_INFORMATIVO)
	assert_eq(t.passo, TutorialLuta.Passo.FIM)
	assert_true(t.concluido())


func test_ia_fica_parada_ate_a_esquiva_depois_ataca_devagar_e_volta_ao_normal() -> void:
	var t: TutorialLuta = TutorialLuta.new()
	assert_true(t.ia_parada())
	t.golpe_acertado(false)
	assert_true(t.ia_parada())
	t.golpe_acertado(true)
	assert_false(t.ia_parada())
	assert_eq(t.fator_intervalo_ia(), TutorialLuta.FATOR_INTERVALO_IA)
	t.esquivou()
	t.passar(TutorialLuta.TEMPO_INFORMATIVO)
	t.passar(TutorialLuta.TEMPO_INFORMATIVO)
	assert_eq(t.fator_intervalo_ia(), 1.0)


func test_so_a_luta_marcada_e_nao_vencida_ensina() -> void:
	var luta: LutaDef = _luta_guiada()
	assert_eq(luta.id, "beco_tiao")
	assert_true(luta.tutorial)
	var nenhuma: PackedStringArray = PackedStringArray()
	assert_true(TutorialLuta.deve_ensinar(Global.tipo_luta.CAMPANHA, luta, nenhuma))
	assert_false(TutorialLuta.deve_ensinar(Global.tipo_luta.CAMPANHA, luta, PackedStringArray([luta.id])))
	assert_false(TutorialLuta.deve_ensinar(Global.tipo_luta.RINHA, luta, nenhuma))
	assert_false(TutorialLuta.deve_ensinar(Global.tipo_luta.CAMPANHA, null, nenhuma))
	assert_false(TutorialLuta.deve_ensinar(Global.tipo_luta.CAMPANHA, LutaDef.new(), nenhuma))


func test_cada_passo_tem_arte_e_texto_e_o_fim_esconde_o_cartao() -> void:
	var cartao: CartaoTutorial = add_child_autofree(CartaoTutorial.new()) as CartaoTutorial
	assert_false(cartao.visible)
	for passo: TutorialLuta.Passo in TutorialLuta.CARTOES:
		cartao.mostrar(passo)
		assert_true(cartao.visible)
		assert_not_null(cartao.arte.texture, "arte do passo %s" % passo)
		assert_eq(cartao.texto.text, (TutorialLuta.CARTOES[passo] as Array)[1])
		var arquivo: String = str((TutorialLuta.CARTOES[passo] as Array)[0]) + ".png"
		var area: Rect2 = ManifestoArte.retangulo(ManifestoArte.peca(ManifestoArte.HUD, arquivo)["area_texto"] as Array)
		assert_eq(cartao.texto.get_rect(), area, "o texto do passo %s cabe na area do cartao" % passo)
	cartao.mostrar(TutorialLuta.Passo.FIM)
	assert_false(cartao.visible)


func test_ringue_da_primeira_luta_mostra_o_cartao_e_avanca_pelos_sinais_do_jogador() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.CAMPANHA, _luta_guiada())
	var cartao: CartaoTutorial = ringue.hud_luta.cartao
	var ia: ControladorIA = ringue.inimigo.controlador as ControladorIA
	assert_true(cartao.visible)
	assert_eq(cartao.texto.text, (TutorialLuta.CARTOES[TutorialLuta.Passo.GOLPE] as Array)[1])
	assert_true(ia.parada, "o adversário espera o jogador aprender")
	ringue.jogador.golpe_acertou.emit(ringue.inimigo, false, 1.0)
	ringue.jogador.golpe_acertou.emit(ringue.inimigo, true, 1.0)
	assert_eq(ringue.tutorial.passo, TutorialLuta.Passo.ESQUIVA)
	assert_false(ia.parada)
	assert_eq(ia.fator_intervalo, TutorialLuta.FATOR_INTERVALO_IA)
	ringue.jogador.esquiva_iniciada.emit()
	assert_eq(ringue.tutorial.passo, TutorialLuta.Passo.TONTURA)


func test_luta_de_rua_nao_tem_tutorial() -> void:
	var ringue: Ringue = _ringue(Global.tipo_luta.RINHA, _luta_guiada())
	assert_null(ringue.tutorial)
	assert_false(ringue.hud_luta.cartao.visible)
