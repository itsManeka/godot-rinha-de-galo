extends GutTest

# HUD da luta na composicao da f760 (f770 T12): pausa desacoplada do Tempo, flag de FPS, "K.O!" so no fim por K.O.,
# placas de Apostas e Tempo nas posicoes de telas/hud.yaml. Valores literais vindos da YAML.

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_insets_anteriores = GameState.safe_insets
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	GameState.safe_insets = SafeArea.zerados()
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	GameState.safe_insets = _insets_anteriores
	ControlesToque.esquecer_toque_real()
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_C375_regiao_da_pausa_nao_depende_da_posicao_do_tempo() -> void:
	var ringue: Ringue = _ringue()
	var esperada: Rect2 = Rect2(430, 4, 46, 46)
	assert_eq(ringue.regiao_pausa(), esperada, "C375 regiao da pausa no canto sup. dir. da area visivel (x 430, 4 px da borda) com o Tempo em x 380")
	ringue.label_tempo.position.x = 280.0
	assert_eq(ringue.regiao_pausa(), esperada, "C375 mover o Tempo para x 280 nao move a regiao da pausa")
	ringue.label_tempo.position.x = 196.0
	assert_eq(ringue.regiao_pausa(), esperada, "C375 o Tempo em x 196 nao move a regiao da pausa")
	ringue.aplicar_safe_area({"esq": 0, "topo": 6, "dir": 10, "base": 0})
	assert_eq(ringue.regiao_pausa(), Rect2(420, 10, 46, 46), "C375 so os insets (dir -10, topo +6) deslocam a regiao")
	var botao: Panel = ringue.botao_pausa
	assert_eq(Rect2(botao.position, botao.size), ringue.regiao_pausa(), "C375 o botao ocupa a regiao")
	assert_almost_eq(botao.modulate.a, 1.0, 0.001, "C375 a pausa e opaca, como o Tempo")
	assert_true(botao.get_theme_stylebox("panel") is StyleBoxTexture, "C375 a pausa usa a pastilha do kit (f856 T6, StyleBoxTexture)")


func test_C376_flag_fps_so_em_debug_e_gamestate_fps_zero_sem_ela() -> void:
	assert_false(FpsOverlay.ligado_por_flag(true, null), "C376 debug sem a flag: sem overlay")
	assert_true(FpsOverlay.ligado_por_flag(true, ""), "C376 debug com --fps (valor vazio): overlay")
	assert_true(FpsOverlay.ligado_por_flag(true, "1"), "C376 debug com --fps=1: overlay")
	assert_false(FpsOverlay.ligado_por_flag(false, ""), "C376 release ignora a flag")
	var args: PackedStringArray = PackedStringArray(["--fps"])
	assert_true(FpsOverlay.ligado_por_flag(true, DebugArgs.param_de(false, true, args, null, "fps")), "C376 DebugArgs.param le --fps no debug")
	assert_false(FpsOverlay.ligado_por_flag(true, DebugArgs.param_de(false, true, PackedStringArray(), null, "fps")), "C376 sem --fps nos args")
	assert_false(FpsOverlay.ligado_por_flag(false, DebugArgs.param_de(false, false, args, null, "fps")), "C376 release com --fps nos args")
	var ringue: Ringue = _ringue()
	var overlays: int = 0
	for filho: Node in ringue.get_children():
		if filho is FpsOverlay:
			overlays += 1
	assert_eq(overlays, 0, "C376 luta sem a flag nao monta o FpsOverlay")
	assert_false(GameState.is_processing(), "C376 sem a flag a medicao de FPS fica desligada")
	var fps: Dictionary = GameState.montar()["fps"] as Dictionary
	assert_eq(fps["atual"], 0, "C376 GameState publica fps 0 sem a flag")
	assert_eq(fps["minimo"], 0, "C376 GameState publica fps minimo 0 sem a flag")


func test_C377_ko_visivel_so_apos_luta_terminada_por_ko() -> void:
	var durante: Ringue = _ringue()
	assert_false(durante.label_fim.visible, "C377 durante a luta o K.O! esta invisivel")
	durante._on_timeout()
	assert_false(durante.label_fim.visible, "C377 tick de tempo com a luta em curso nao mostra K.O!")

	var empate: Ringue = _ringue()
	empate.tempo = 1
	empate._on_timeout()
	assert_true(empate.terminou, "C377 fixture: o tempo esgotou")
	assert_eq(empate.resultado_luta, Global.resultado.EMPATE, "C377 fixture: fim por tempo e empate")
	assert_false(empate.label_fim.visible, "C377 empate por tempo nao mostra K.O!")
	empate.timer_terminou.stop()

	var derrota: Ringue = _ringue()
	derrota._on_saiu_do_ringue(derrota.jogador.area_colisao)
	assert_eq(derrota.resultado_luta, Global.resultado.PERDEU, "C377 fixture: jogador fora do ringue perde")
	assert_true(derrota.label_fim.visible, "C377 derrota por K.O. mostra K.O!")
	derrota.timer_terminou.stop()

	var vitoria: Ringue = _ringue()
	vitoria._on_saiu_do_ringue(vitoria.inimigo.get_node("AreaColisao") as Area2D)
	assert_eq(vitoria.resultado_luta, Global.resultado.GANHOU, "C377 fixture: inimigo fora do ringue perde")
	assert_true(vitoria.label_fim.visible, "C377 vitoria por K.O. mostra K.O!")
	vitoria.timer_terminou.stop()


func test_ko_esconde_placa_de_apostas_e_tempo_so_no_fim_por_ko() -> void:
	var durante: Ringue = _ringue()
	assert_true(durante.aposta.visible, "A6 durante a luta a placa de Apostas aparece")
	assert_true(durante.label_tempo.visible, "A6 durante a luta o Tempo aparece")

	var empate: Ringue = _ringue()
	empate.tempo = 1
	empate._on_timeout()
	assert_eq(empate.resultado_luta, Global.resultado.EMPATE, "A6 fixture: fim por tempo e empate")
	assert_true(empate.aposta.visible, "A6 empate por tempo mantem a placa de Apostas")
	assert_true(empate.label_tempo.visible, "A6 empate por tempo mantem o Tempo")
	empate.timer_terminou.stop()

	var derrota: Ringue = _ringue()
	derrota._on_saiu_do_ringue(derrota.jogador.area_colisao)
	assert_true(derrota.label_fim.visible, "A6 fixture: derrota por K.O. mostra K.O!")
	assert_false(derrota.aposta.visible, "A6 derrota por K.O. esconde a placa de Apostas")
	assert_false(derrota.label_tempo.visible, "A6 derrota por K.O. esconde o Tempo")
	derrota.timer_terminou.stop()

	var vitoria: Ringue = _ringue()
	vitoria._on_saiu_do_ringue(vitoria.inimigo.get_node("AreaColisao") as Area2D)
	assert_false(vitoria.aposta.visible, "A6 vitoria por K.O. esconde a placa de Apostas")
	assert_false(vitoria.label_tempo.visible, "A6 vitoria por K.O. esconde o Tempo")
	vitoria.timer_terminou.stop()


func test_fundo_da_luta_cor_do_gramado_6e6038_e_ladrilhos_no_passo_da_arena() -> void:
	var ringue: Ringue = _ringue()
	var fundo: ColorRect = ringue.get_node("Fundo") as ColorRect
	var chao: Node2D = ringue.get_node("Chao") as Node2D
	assert_eq(fundo.color, Color("#6e6038"), "A1 fundo na cor do gramado da arena (#6e6038)")
	var quadro: Vector2i = SafeAreaFonte.tamanho_logico()
	# f855 T5: a cena e desenhada no quadro 480x270 e a camera nao tem desvio: o fundo cobre o quadro a partir de (0,0)
	assert_eq(fundo.get_rect(), Rect2(Vector2.ZERO, Vector2(quadro)), "A1 o fundo cobre o quadro logico inteiro (480x270 sem desvio de camera)")
	assert_lt(fundo.z_index, chao.z_index, "A1 o fundo fica abaixo do Chao")
	var centros: Array[Vector2] = []
	for y: int in [-13, 60, 133, 206, 279]:
		for x: int in [48, 144, 240, 336, 432]:
			centros.append(Vector2(x, y))
	var obtidos: Array[Vector2] = []
	for filho: Node in chao.get_children():
		var ladrilho: Sprite2D = filho as Sprite2D
		assert_false(ladrilho.region_enabled, "A1 ladrilho usa a imagem inteira (112x112, passo 96 x 73)")
		assert_eq(ladrilho.texture.get_size(), Vector2(112, 112), "A1 ladrilho de 112 px")
		assert_true(ladrilho.centered, "A1 ladrilho centrado no ponto da arena")
		obtidos.append(ladrilho.position)
	assert_eq(obtidos, centros, "A1 centros dos ladrilhos = lista da arena (passo 96 x 73)")


func test_C507_tempo_mostra_tempo_rinha_e_desconta_a_cada_segundo_ate_zerar_e_terminar() -> void:
	var ringue: Ringue = _ringue()
	var inicial: int = Balanceamento.padrao().tempo_rinha
	assert_eq(inicial, 60, "C507 fixture: tempo_rinha padrao = 60")
	assert_eq(ringue.tempo, inicial, "C507 a luta comeca com tempo_rinha")
	assert_eq(ringue.label_tempo.text, "60", "C507 o Tempo mostra 60")
	ringue._on_timeout()
	assert_eq(ringue.tempo, 59, "C507 a cada segundo o tempo desconta 1")
	assert_eq(ringue.label_tempo.text, "59", "C507 o Tempo mostra 59 depois de 1 s")
	ringue._on_timeout()
	assert_eq(ringue.label_tempo.text, "58", "C507 o Tempo mostra 58 depois de 2 s")
	ringue.tempo = 1
	assert_false(ringue.terminou, "C507 com 1 s restante a luta segue")
	ringue._on_timeout()
	assert_eq(ringue.label_tempo.text, "00", "C507 no fim o Tempo zera")
	assert_true(ringue.terminou, "C507 zerado, a luta termina")
	ringue.timer_terminou.stop()


func test_C509_ko_centralizado_em_x_no_ringue_e_acima_dos_galos_nao_no_centro_do_quadro() -> void:
	var ringue: Ringue = _ringue()
	var centro_ko: Vector2 = (ringue.get_node("Fim") as Label).get_rect().get_center()
	assert_eq(centro_ko.x, GeometriaRingue.centro().x, "C509 K.O! centrado em x no centro do ringue (dado)")
	assert_eq(centro_ko, Vector2(240, 101), "C509 centro do K.O! = (240,101): 32 px acima do centro do ringue (f857 T1)")
	assert_lt(centro_ko.y, GeometriaRingue.centro().y, "C509 K.O! acima do centro do ringue, fora dos galos terminados")
	assert_ne(centro_ko, Vector2(SafeAreaFonte.tamanho_logico()) / 2.0, "C509 K.O! nao esta no centro do quadro")


func test_C2366_ko_fora_do_retangulo_dos_galos_terminados() -> void:
	var ringue: Ringue = _ringue()
	var galos_terminados: Rect2 = Rect2(218, 128, 60, 24)
	var fim: Rect2 = (ringue.get_node("Fim") as Label).get_rect()
	assert_false(fim.intersects(galos_terminados), "C2366 K.O! %s nao toca os galos terminados %s" % [fim, galos_terminados])
	assert_lt(fim.end.y, galos_terminados.position.y, "C2366 K.O! termina acima do topo dos galos terminados (y 128)")


func test_C2367_plateia_sem_celula_repetida_e_dentro_da_textura() -> void:
	var ringue: Ringue = _ringue()
	var vistos: Array[String] = []
	var por_atlas: Dictionary = {}
	var torcedores: Array[Node] = ringue.get_node("Pessoas").get_children()
	assert_eq(torcedores.size(), 6, "C2367 fixture: 6 torcedores")
	for no: Node in torcedores:
		var torcedor: Sprite2D = no as Sprite2D
		var atlas: String = torcedor.texture.resource_path
		por_atlas[atlas] = int(por_atlas.get(atlas, 0)) + 1
		var chave: String = "%s %s" % [atlas, torcedor.region_rect]
		assert_false(vistos.has(chave), "C2367 %s repete atlas+celula %s" % [torcedor.name, chave])
		vistos.append(chave)
		var textura: Rect2 = Rect2(Vector2.ZERO, torcedor.texture.get_size())
		assert_true(textura.encloses(torcedor.region_rect), "C2367 %s: region_rect %s cai fora da textura %s" % [torcedor.name, torcedor.region_rect, textura])
		# medido nas celulas: a tinta termina ~5 px abaixo da posicao do no (pe); o quadro logico acaba em y 270
		assert_lt(torcedor.position.y + 5.0, float(SafeAreaFonte.tamanho_logico().y), "C2367 %s: pe em y %s corta o torcedor na borda inferior do quadro" % [torcedor.name, torcedor.position.y])
	assert_lte(int(por_atlas.get("res://assets/luta480/torcedor_chapeu.png", 0)), 1, "C2367 no maximo 1 torcedor de chapeu (f855b)")
	assert_lte(int(por_atlas.get("res://assets/luta480/torcedor_palha.png", 0)), 1, "C2367 no maximo 1 torcedor de palha (f855b)")


func test_C2368_ladrilhos_vizinhos_do_chao_tem_flips_diferentes() -> void:
	var ringue: Ringue = _ringue()
	var chao: Node2D = ringue.get_node("Chao") as Node2D
	var pares: int = 0
	for linha: int in range(5):
		for coluna: int in range(5):
			var atual: Sprite2D = chao.get_node("Ladrilho%d%d" % [linha, coluna]) as Sprite2D
			var vizinhos: Array[Vector2i] = []
			if coluna < 4:
				vizinhos.append(Vector2i(linha, coluna + 1))
			if linha < 4:
				vizinhos.append(Vector2i(linha + 1, coluna))
			for v: Vector2i in vizinhos:
				var vizinho: Sprite2D = chao.get_node("Ladrilho%d%d" % [v.x, v.y]) as Sprite2D
				var mesmo: bool = atual.flip_h == vizinho.flip_h and atual.flip_v == vizinho.flip_v
				assert_false(mesmo, "C2368 %s e %s tem o mesmo flip (h=%s v=%s)" % [atual.name, vizinho.name, atual.flip_h, atual.flip_v])
				pares += 1
	assert_eq(pares, 40, "C2368 fixture: 40 pares de vizinhos conferidos (5x5)")


func test_f856e_texto_das_apostas_acima_do_piso_de_glifo_de_10_px_e_cabe_na_placa() -> void:
	const PISO_GLIFO_PX: int = 10  # ADR 0011: texto de HUD nunca abaixo de 10 px logicos (08-ux-review da f856, S5: a 10 estava no limite)
	var apostas: Control = _ringue().get_node("Apostas") as Control
	var rotulos: Array[Label] = []
	for nome: String in ["Apostas", "SeuGalo", "ApostaSeuGalo", "GaloAdv", "ApostaGaloAdv"]:
		rotulos.append(apostas.get_node("Panel/" + nome) as Label)
	assert_eq(rotulos.size(), 5, "f856e fixture: 5 textos da placa de Apostas")
	for rotulo: Label in rotulos:
		var tamanho: int = rotulo.get_theme_font_size("font_size")
		assert_gt(tamanho, PISO_GLIFO_PX, "f856e %s: font_size %s deve ficar acima do piso de %s px" % [rotulo.name, tamanho, PISO_GLIFO_PX])
		var texto: Vector2 = rotulo.get_theme_font("font").get_string_size(rotulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
		assert_lte(texto.x, rotulo.size.x, "f856e %s: texto de %s px de largura cabe no rotulo de %s px" % [rotulo.name, texto.x, rotulo.size.x])
		assert_lte(texto.y, rotulo.size.y, "f856e %s: texto de %s px de altura cabe no rotulo de %s px" % [rotulo.name, texto.y, rotulo.size.y])
		assert_true(Rect2(Vector2.ZERO, apostas.size).encloses(rotulo.get_rect()), "f856e %s: rotulo dentro da placa 96x58" % rotulo.name)
	var seu_galo: Label = rotulos[1]
	var valor: Label = rotulos[2]
	assert_lt(seu_galo.get_rect().end.x, valor.get_rect().position.x, "f856e rotulo e valor nao se tocam na mesma linha")


func test_C2369_digitos_do_tempo_cabem_na_placa_com_folga_de_2_px() -> void:
	var tempo: Label = _ringue().label_tempo
	var caixa: StyleBoxTexture = tempo.get_theme_stylebox("normal") as StyleBoxTexture
	var placa: float = tempo.size.y + caixa.expand_margin_top + caixa.expand_margin_bottom
	var interior: float = placa - caixa.texture_margin_top - caixa.texture_margin_bottom
	var fonte: Font = tempo.get_theme_font("font")
	var altura: float = fonte.get_height(tempo.get_theme_font_size("font_size"))
	var folga: float = (interior - altura) / 2.0
	assert_gte(folga, 2.0, "C2369 interior da placa %s, altura da fonte %s: folga %s px em cima e embaixo (minimo 2)" % [interior, altura, folga])

# f857 T1 (correcao 1): a faixa extra de arte (640x360, em -80,-45) mostrava plateia fora do quadro 480x270 numa janela mais larga
# que 16:9 (fantasmas laterais em 696x278). A regra: o recorte da faixa fica dentro do quadro, em qualquer janela.
func test_f857_faixa_extra_so_desenha_dentro_do_quadro_em_janela_mais_larga() -> void:
	var ringue: Ringue = _ringue()
	var faixa: Sprite2D = ringue.get_node("FaixaExtra") as Sprite2D
	assert_true(faixa.region_enabled, "f857 faixa extra recortada (region_enabled): sem recorte a arte mostra plateia fora do quadro em janela mais larga")
	var textura: Rect2 = Rect2(Vector2.ZERO, faixa.texture.get_size())
	assert_true(textura.encloses(faixa.region_rect), "f857 region_rect %s cai fora da textura %s" % [faixa.region_rect, textura])
	var desenhado: Rect2 = Rect2(faixa.position, faixa.region_rect.size)
	var quadro: Rect2 = Rect2(Vector2.ZERO, Vector2(SafeAreaFonte.tamanho_logico()))
	assert_true(quadro.encloses(desenhado), "f857 faixa extra desenha %s fora do quadro %s" % [desenhado, quadro])


func test_C378_placas_de_apostas_e_tempo_nas_posicoes_da_yaml() -> void:
	var ringue: Ringue = _ringue()
	# f855 T7b: posicoes de telas/hud.yaml e hud_ko.yaml (cantos da area visivel; K.O! centrado no centro do ringue)
	assert_eq(ringue.aposta.get_rect(), Rect2(4, 4, 96, 58), "C378 placa de Apostas em 4,4 96x58")
	assert_eq(ringue.label_tempo.get_rect(), Rect2(380, 4, 46, 46), "C378 placa do Tempo em 380,4 46x46")
	assert_eq(ringue.get_node("Fim").get_rect(), Rect2(190, 86, 100, 30), "C378 K.O! em 190,86 100x30 (acima dos galos terminados, f857 T1)")
	var seu_galo: Label = ringue.aposta.get_node("Panel/SeuGalo") as Label
	var galo_adv: Label = ringue.aposta.get_node("Panel/GaloAdv") as Label
	assert_true(seu_galo.text.begins_with("Seu galo"), "C378 rotulo Seu galo")
	assert_true(galo_adv.text.begins_with("Galo adv"), "C378 rotulo Galo adv")
	ringue.aposta.aposta_galo = 12.5
	ringue.aposta.aposta_adv = 7.0
	ringue.aposta.atualiza_texto_aposta()
	assert_eq(ringue.aposta.label_aposta_galo.text, "12,50", "C378 aposta do galo com virgula")
	assert_eq(ringue.aposta.label_aposta_adv.text, "7,00", "C378 aposta do adversario com virgula")
	assert_eq(ringue.label_tempo.text, "%02d" % ringue.tempo, "C378 o Tempo mostra o tempo da luta com 2 digitos")
	assert_false(ringue.controles.visible, "C378 sem toque os controles de toque estao escondidos (Q2)")
	assert_false(ringue.botao_pausa.visible, "C378 sem toque o botao de pausa esta escondido (Q2)")
	var toque: InputEventScreenTouch = InputEventScreenTouch.new()
	toque.pressed = true
	ringue.controles._input(toque)
	assert_true(ringue.controles.visible, "C378 o 1o toque revela os controles de toque")
	assert_true(ringue.botao_pausa.visible, "C378 o 1o toque revela o botao de pausa")
