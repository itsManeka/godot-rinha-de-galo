extends GutTest

# `HudLuta` e `PlacaLutador`: tontura % com cor por degrau, barra que enche e barra de fôlego de cada galo.

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador(indice: int = 0) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[indice], Controlador.new())
	return l


func _hud(j: Lutador, a: Lutador, nome: String = HudLuta.ROTULO_ADVERSARIO) -> HudLuta:
	var hud: HudLuta = add_child_autofree(HudLuta.new()) as HudLuta
	hud.ligar(j, a, nome)
	return hud


func _largura_cheia(placa: PlacaLutador, parte: String) -> float:
	return ManifestoArte.retangulo(placa.layout[parte] as Array).size.x


func test_texto_da_tontura_e_inteiro_com_porcento() -> void:
	assert_eq(HudLuta.texto_tontura(0.0), "0%")
	assert_eq(HudLuta.texto_tontura(49.6), "50%")
	assert_eq(HudLuta.texto_tontura(130.2), "130%")


func test_cor_da_tontura_sobe_em_degraus() -> void:
	assert_eq(HudLuta.cor_tontura(49.9, 100.0), HudLuta.COR_CALMA, "abaixo de 50")
	assert_eq(HudLuta.cor_tontura(50.0, 100.0), HudLuta.COR_ALERTA, "alerta a partir de 50")
	assert_eq(HudLuta.cor_tontura(99.9, 100.0), HudLuta.COR_ALERTA, "ainda alerta")
	assert_eq(HudLuta.cor_tontura(100.0, 100.0), HudLuta.COR_PERIGO, "perigo")


func test_fracao_da_barra_de_tontura_vai_de_vazia_a_cheia() -> void:
	assert_eq(HudLuta.fracao_tontura(0.0), 0.0)
	assert_almost_eq(HudLuta.fracao_tontura(75.0), 0.5, 0.001)
	assert_eq(HudLuta.fracao_tontura(400.0), 1.0, "passa do limite sem estourar a barra")


func test_nome_do_adversario_por_tipo_de_luta() -> void:
	var galo: Galo = GaloManager.catalogo[1]
	var luta: LutaDef = LutaDef.new()
	luta.adversario = "Seu Zé"
	assert_eq(HudLuta.nome_do_adversario(Global.tipo_luta.CAMPANHA, luta, null, galo), "Seu Zé")
	assert_eq(HudLuta.nome_do_adversario(Global.tipo_luta.RINHA, luta, null, galo), galo.raca)
	assert_eq(HudLuta.nome_do_adversario(Global.tipo_luta.RINHA, null, null, null), HudLuta.ROTULO_ADVERSARIO)


func test_placas_mostram_nome_e_comecam_com_tontura_vazia_e_folego_cheio() -> void:
	var hud: HudLuta = _hud(_lutador(), _lutador(1), "Seu Zé")
	assert_eq(hud.placa_jogador.nome.text, HudLuta.ROTULO_JOGADOR)
	assert_eq(hud.placa_rival.nome.text, "Seu Zé")
	assert_eq(hud.placa_jogador.numero.text, "0%")
	assert_false(hud.placa_jogador.barra_tontura.visible, "tontura zero: só o trilho")
	assert_eq(hud.placa_jogador.barra_folego.size.x, _largura_cheia(hud.placa_jogador, "folego"), "fôlego cheio")
	assert_eq(hud.placa_jogador.barra_folego.modulate, Color.WHITE)
	assert_not_null(hud.placa_jogador.retrato.texture, "retrato do galo")


func test_numeros_cores_e_barras_acompanham_os_lutadores() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador(1)
	var hud: HudLuta = _hud(j, a)
	j.tontura = 75.0
	a.tontura = 120.0
	j.folego = 0.0
	hud.atualizar()
	assert_eq(hud.placa_jogador.numero.text, "75%", "jogador")
	assert_eq(hud.placa_rival.numero.text, "120%", "rival")
	assert_eq(hud.placa_jogador.numero.get_theme_color("font_color"), HudLuta.COR_ALERTA)
	assert_eq(hud.placa_rival.numero.get_theme_color("font_color"), HudLuta.COR_PERIGO)
	assert_eq(hud.placa_jogador.barra_tontura.self_modulate, HudLuta.COR_ALERTA, "a barra usa a cor do degrau")
	assert_eq(
		hud.placa_jogador.barra_tontura.size.x, roundf(_largura_cheia(hud.placa_jogador, "tontura") * 0.5), "meia barra"
	)
	assert_false(hud.placa_jogador.barra_folego.visible, "sem fôlego: só o trilho")
	assert_eq(hud.placa_jogador.barra_folego.modulate, PlacaLutador.COR_SEM_FOLEGO, "avisa que falta fôlego para o golpe")


func test_a_placa_do_rival_enche_da_direita_para_a_esquerda() -> void:
	var a: Lutador = _lutador(1)
	var hud: HudLuta = _hud(_lutador(), a)
	a.tontura = 75.0
	hud.atualizar()
	var area: Rect2 = ManifestoArte.retangulo(hud.placa_rival.layout["tontura"] as Array)
	var barra: NinePatchRect = hud.placa_rival.barra_tontura
	assert_eq(barra.position.x + barra.size.x, area.end.x, "a barra termina na borda direita da área")
	assert_gt(barra.position.x, area.position.x)
	assert_true(hud.placa_rival.retrato.flip_h, "o retrato do rival olha para o jogador")


func test_tentar_agir_sem_folego_pisca_a_barra_e_o_aviso_passa() -> void:
	var j: Lutador = _lutador()
	var hud: HudLuta = _hud(j, _lutador(1))
	var placa: PlacaLutador = hud.placa_jogador
	var posicao_trilho: float = placa.trilho_folego.position.x
	j.faltou_folego.emit()
	assert_eq(placa.aviso_resta, PlacaLutador.AVISO_DURACAO)
	placa.passar(0.01)
	assert_ne(placa.trilho_folego.position.x, posicao_trilho, "a barra treme durante o aviso")
	placa.passar(PlacaLutador.AVISO_DURACAO)
	assert_eq(placa.aviso_resta, 0.0)
	assert_eq(placa.trilho_folego.position.x, posicao_trilho, "o trilho volta ao lugar")
	assert_eq(placa.trilho_folego.modulate, Color.WHITE)


func test_sem_lutadores_ligados_nao_faz_nada() -> void:
	var hud: HudLuta = add_child_autofree(HudLuta.new()) as HudLuta
	hud.atualizar()
	assert_eq(hud.placa_jogador.numero.text, "0%")
	assert_eq(hud.placa_jogador.nome.text, "")
