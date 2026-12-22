extends GutTest

# `HudLuta`: tontura % com cor por degrau e barra de folego do jogador.

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador() -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	return l


func test_texto_da_tontura_e_inteiro_com_porcento() -> void:
	assert_eq(HudLuta.texto_tontura(0.0), "0%")
	assert_eq(HudLuta.texto_tontura(49.6), "50%")
	assert_eq(HudLuta.texto_tontura(130.2), "130%")


func test_cor_da_tontura_sobe_em_degraus() -> void:
	assert_eq(HudLuta.cor_tontura(49.9, 100.0), HudLuta.COR_CALMA, "abaixo de 50")
	assert_eq(HudLuta.cor_tontura(50.0, 100.0), HudLuta.COR_ALERTA, "alerta a partir de 50")
	assert_eq(HudLuta.cor_tontura(99.9, 100.0), HudLuta.COR_ALERTA, "ainda alerta")
	assert_eq(HudLuta.cor_tontura(100.0, 100.0), HudLuta.COR_PERIGO, "perigo")


func test_numeros_cores_e_barra_acompanham_os_lutadores() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var hud: HudLuta = add_child_autofree(HudLuta.new()) as HudLuta
	hud.ligar(j, a)
	assert_eq(hud.tontura_jogador.text, "0%")
	assert_eq(hud.barra_folego.value, j.bal.folego_max, "folego cheio")
	assert_eq(hud.barra_folego.modulate, Color.WHITE)
	j.tontura = 62.0
	a.tontura = 120.0
	j.folego = 5.0
	hud.atualizar()
	assert_eq(hud.tontura_jogador.text, "62%", "jogador")
	assert_eq(hud.tontura_adversario.text, "120%", "rival")
	assert_eq(hud.tontura_jogador.get_theme_color("font_color"), HudLuta.COR_ALERTA)
	assert_eq(hud.tontura_adversario.get_theme_color("font_color"), HudLuta.COR_PERIGO)
	assert_eq(hud.barra_folego.value, 5.0, "a barra segue o folego")
	assert_eq(hud.barra_folego.modulate, HudLuta.COR_SEM_FOLEGO, "avisa que falta folego para o golpe")


func test_sem_lutadores_ligados_nao_faz_nada() -> void:
	var hud: HudLuta = add_child_autofree(HudLuta.new()) as HudLuta
	hud.atualizar()
	assert_eq(hud.tontura_jogador.text, "0%")
