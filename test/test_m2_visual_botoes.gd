extends GutTest

# Botao e icone do Canto: so existem com a Garra liberada (Conexao 3 ou mais), pulsam enquanto `pode_cantar` e ficam
# apagados (modulate/self_modulate) quando nao podem. A barra da Garra enche pela fracao da garra.

const CENA_CONTROLES: String = "res://toque/ControlesToque.tscn"

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador(conexao: int) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	l.aplicar_conexao(conexao, true, true)
	return l


func _hud(jogador: Lutador) -> HudLuta:
	var hud: HudLuta = add_child_autofree(HudLuta.new()) as HudLuta
	hud.ligar(jogador, _lutador(1), "RIVAL")
	return hud


func _controles(galo: Lutador) -> ControlesToque:
	var controles: ControlesToque = add_child_autofree((load(CENA_CONTROLES) as PackedScene).instantiate()) as ControlesToque
	controles.acompanhar(galo)
	return controles


func test_hud_sem_garra_nao_tem_barra_nem_icone_do_canto() -> void:
	var hud: HudLuta = _hud(_lutador(Conexao.NIVEL_MINIMO))
	assert_null(hud._garra_moldura, "sem Garra, sem barra")
	assert_null(hud._canto_icone, "sem Garra, sem icone do Canto")


func test_hud_com_garra_monta_barra_e_icone_do_canto() -> void:
	var hud: HudLuta = _hud(_lutador(Conexao.NIVEL_GARRA))
	assert_not_null(hud._garra_moldura, "com Garra, a barra existe")
	assert_not_null(hud._canto_icone, "com Garra, o icone do Canto existe")


func test_icone_do_canto_apagado_sem_garra_cheia_e_claro_com_ela() -> void:
	var jogador: Lutador = _lutador(Conexao.NIVEL_GARRA)
	var hud: HudLuta = _hud(jogador)
	jogador.garra = 0.0
	hud._ao_pulsar_canto(1.0)
	assert_eq(hud._canto_icone.modulate, ApresentacaoCanto.COR_APAGADA, "garra vazia: apagado")
	jogador.garra = Canto.GARRA_MAXIMA
	hud._ao_pulsar_canto(0.0)
	assert_eq(hud._canto_icone.modulate, Color.WHITE, "garra cheia, fase 0: branco")
	hud._ao_pulsar_canto(1.0)
	assert_eq(hud._canto_icone.modulate, ApresentacaoCanto.COR_BRILHO, "garra cheia, fase 1: pulsa para o dourado")


func test_icone_do_canto_apaga_quando_o_canto_ja_foi_usado() -> void:
	var jogador: Lutador = _lutador(Conexao.NIVEL_GARRA)
	var hud: HudLuta = _hud(jogador)
	jogador.garra = Canto.GARRA_MAXIMA
	jogador.canto_usado = true
	hud._ao_pulsar_canto(1.0)
	assert_eq(hud._canto_icone.modulate, ApresentacaoCanto.COR_APAGADA, "cantou nesta luta: apagado")


func test_barra_da_garra_enche_pela_fracao_da_garra() -> void:
	var jogador: Lutador = _lutador(Conexao.NIVEL_GARRA)
	var hud: HudLuta = _hud(jogador)
	jogador.garra = Canto.GARRA_MAXIMA * 0.5
	hud._mostrar_garra()
	assert_eq(hud._garra_moldura.size.x, roundf(HudLuta.GARRA_LARGURA * 0.5), "metade da barra")
	assert_true(hud._garra_moldura.visible, "com garra, a barra aparece")
	jogador.garra = 0.0
	hud._mostrar_garra()
	assert_false(hud._garra_moldura.visible, "garra vazia: a barra some")


func test_botao_do_canto_nao_aparece_sem_garra_liberada() -> void:
	var controles: ControlesToque = _controles(_lutador(Conexao.NIVEL_MINIMO))
	controles._process(0.0)
	assert_false(controles.botao_canto.visible, "Conexao 1: sem botao do Canto")
	assert_false(controles.fundo_canto.visible, "Conexao 1: sem painel do Canto")


func test_botao_do_canto_aparece_apagado_com_garra_liberada_mas_vazia() -> void:
	var galo: Lutador = _lutador(Conexao.NIVEL_GARRA)
	galo.garra = 0.0
	var controles: ControlesToque = _controles(galo)
	controles._process(0.0)
	assert_true(controles.botao_canto.visible, "Conexao 3: o botao aparece")
	assert_eq(controles.fundo_canto.self_modulate, ApresentacaoCanto.COR_APAGADA, "sem garra cheia: apagado")


func test_botao_do_canto_pulsa_com_a_garra_cheia() -> void:
	var galo: Lutador = _lutador(Conexao.NIVEL_GARRA)
	galo.garra = Canto.GARRA_MAXIMA
	var controles: ControlesToque = _controles(galo)
	controles._ao_pulsar_canto(0.0)
	controles._process(0.0)
	assert_eq(controles.fundo_canto.self_modulate, Color.WHITE, "garra cheia, fase 0")
	controles._ao_pulsar_canto(1.0)
	controles._process(0.0)
	assert_eq(controles.fundo_canto.self_modulate, ApresentacaoCanto.COR_BRILHO, "garra cheia, fase 1: dourado")


func test_botao_do_canto_apaga_depois_de_cantar() -> void:
	var galo: Lutador = _lutador(Conexao.NIVEL_GARRA)
	galo.garra = Canto.GARRA_MAXIMA
	galo.canto_usado = true
	var controles: ControlesToque = _controles(galo)
	controles._ao_pulsar_canto(1.0)
	controles._process(0.0)
	assert_true(controles.botao_canto.visible, "o botao continua visivel (Garra liberada)")
	assert_eq(controles.fundo_canto.self_modulate, ApresentacaoCanto.COR_APAGADA, "mas apagado: ja cantou")
