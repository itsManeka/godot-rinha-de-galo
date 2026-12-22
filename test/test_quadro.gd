extends GutTest

# f851 T1: fonte unica do quadro logico (`Quadro`, le `display/window/size/viewport_*` do project.godot) e seus
# consumidores. Cada teste de consumidor troca o quadro para 640x360 (distinto do antigo 320x180 e do novo 480x270),
# de modo que um literal de quadro no consumidor reprova. O `after_each` restaura o ProjectSettings.

const CHAVE_LARGURA: String = "display/window/size/viewport_width"
const CHAVE_ALTURA: String = "display/window/size/viewport_height"
const QUADRO_TESTE: Vector2i = Vector2i(640, 360)
const QUADRO_NOVO: Vector2i = Vector2i(480, 270)
const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const SCRIPTS_SEM_QUADRO_LITERAL: Array[String] = [
	"res://toque/ControlesToqueConfig.gd",
	"res://toque/ControlesToque.gd",
	"res://SafeAreaFonte.gd",
	"res://PonteEstado.gd",
	"res://FpsOverlay.gd",
	"res://Ringue.gd",
	"res://scripts/GaloVisual.gd",
]

var _largura: Variant = null
var _altura: Variant = null
var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_largura = ProjectSettings.get_setting(CHAVE_LARGURA)
	_altura = ProjectSettings.get_setting(CHAVE_ALTURA)
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_insets_anteriores = GameState.safe_insets
	GameState.safe_insets = SafeArea.zerados()
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	ProjectSettings.set_setting(CHAVE_LARGURA, _largura)
	ProjectSettings.set_setting(CHAVE_ALTURA, _altura)
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	GameState.safe_insets = _insets_anteriores
	ControlesToque.esquecer_toque_real()
	randomize()


func _quadro(quadro: Vector2i) -> void:
	ProjectSettings.set_setting(CHAVE_LARGURA, quadro.x)
	ProjectSettings.set_setting(CHAVE_ALTURA, quadro.y)


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_C445_quadro_le_o_viewport_do_project_settings() -> void:
	assert_eq(Quadro.tamanho(), QUADRO_NOVO, "C445: o project.godot entrega 480x270")
	_quadro(QUADRO_TESTE)
	assert_eq(Quadro.tamanho(), QUADRO_TESTE, "C445: trocar o setting para 640x360 muda Quadro.tamanho()")
	assert_eq(Quadro.logico(), Vector2(640, 360), "C445: trocar o setting para 640x360 muda Quadro.logico()")


func test_C446_controles_toque_config_segue_a_fonte_unica() -> void:
	_quadro(QUADRO_TESTE)
	assert_eq(ControlesToqueConfig.logico(), Vector2(640, 360), "C446: logico() de ControlesToqueConfig segue a fonte unica")
	assert_eq(
		ControlesToqueConfig.area_segura(SafeArea.zerados()),
		Rect2(0, 0, 640, 360),
		"C446: area segura em cima do quadro trocado"
	)
	var pecas: Dictionary = ControlesToqueConfig.layout_dp(SafeArea.zerados())
	var ataque: Rect2 = pecas["ataque"]
	var margem: float = ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_LATERAL_DP)
	assert_eq(640.0 - ataque.end.x, margem, "C446: ataque a margem da borda direita do quadro trocado")


func test_C447_safe_area_fonte_segue_a_fonte_unica() -> void:
	_quadro(QUADRO_TESTE)
	assert_eq(SafeAreaFonte.tamanho_logico(), QUADRO_TESTE, "C447: tamanho_logico() segue a fonte unica")


func test_C448_ponte_publica_o_quadro_da_fonte_unica_nos_defaults() -> void:
	_quadro(QUADRO_TESTE)
	var tela: Dictionary = PonteEstado.build("menu")["tela"] as Dictionary
	assert_eq(tela["largura"], 640, "C448: tela.largura padrao segue a fonte unica")
	assert_eq(tela["altura"], 360, "C448: tela.altura padrao segue a fonte unica")
	assert_eq(tela["logica_largura"], 640, "C448: tela.logica_largura padrao segue a fonte unica")
	assert_eq(tela["logica_altura"], 360, "C448: tela.logica_altura padrao segue a fonte unica")


func test_C449_overlay_de_pausa_segue_a_fonte_unica() -> void:
	_quadro(QUADRO_TESTE)
	var ringue: Ringue = _ringue()
	assert_eq(ringue.overlay_pausa.size, Vector2(640, 360), "C449: overlay de pausa cobre o quadro trocado")
	var veu: Control = ringue.overlay_pausa.get_child(0) as Control
	assert_eq(veu.size, Vector2(640, 360), "C449: veu cobre o quadro trocado")
	assert_eq(ringue.aviso_entrada.size.x, 640.0, "C449: aviso tem a largura do quadro trocado")
	var centro_x: float = ringue.botao_retomar.position.x + ringue.botao_retomar.size.x / 2.0
	assert_eq(centro_x, 320.0, "C449: Retomar centrado no quadro trocado")
	assert_eq(ringue.botao_retomar.position.y, Ringue.PAUSA_BOTAO_Y + 90.0, "C449: Retomar em PAUSA_BOTAO_Y + deslocamento.y do quadro trocado")


func test_C450_scripts_sem_literal_de_quadro_320_180() -> void:
	var regex: RegEx = RegEx.create_from_string("\\b(320|180)\\b")
	var sobras: Array[String] = []
	for caminho: String in SCRIPTS_SEM_QUADRO_LITERAL:
		var linhas: PackedStringArray = FileAccess.get_file_as_string(caminho).split("\n")
		assert_gt(linhas.size(), 1, "C450: leu %s" % caminho)
		for i: int in range(linhas.size()):
			if regex.search(linhas[i]) == null:
				continue
			# Unico uso legitimo: faixa -180..180 de yaw em graus (GaloVisual)
			var e_yaw: bool = caminho.ends_with("GaloVisual.gd") and linhas[i].find("-180") >= 0 and (linhas[i].to_lower().find("yaw") >= 0 or linhas[i].find("wrapf(") >= 0)
			if not e_yaw:
				sobras.append("%s:%d: %s" % [caminho, i + 1, linhas[i].strip_edges()])
	assert_eq(sobras.size(), 0, "C450: literal de quadro 320/180 restante: %s" % "; ".join(PackedStringArray(sobras)))


func test_C451_project_godot_diz_480x270_e_janela_960x540() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://project.godot"), OK, "C451: project.godot carrega")
	assert_eq(cfg.get_value("display", "window/size/viewport_width", 0), 480, "C451: viewport largura 480")
	assert_eq(cfg.get_value("display", "window/size/viewport_height", 0), 270, "C451: viewport altura 270")
	assert_eq(cfg.get_value("display", "window/size/window_width_override", 0), 960, "C451: janela largura 960")
	assert_eq(cfg.get_value("display", "window/size/window_height_override", 0), 540, "C451: janela altura 540")
	assert_eq(cfg.get_value("display", "window/stretch/mode", ""), "canvas_items", "C451: stretch mode inalterado")
	assert_eq(cfg.get_value("display", "window/stretch/aspect", ""), "keep", "C451: stretch aspect inalterado")
	assert_eq(cfg.get_value("display", "window/stretch/scale_mode", ""), "integer", "C451: stretch scale_mode inalterado")


func test_C452_perambular_sorteia_no_limite_do_balanceamento_e_nao_no_quadro() -> void:
	_quadro(QUADRO_TESTE)
	var area: Rect2 = GeometriaRingue.limites_perambular()
	# A area acompanha o CENTRO (derivado de Quadro: 640x360 -> (320, 178)) e mantem o tamanho calibrado, nao o do quadro
	var centro: Vector2 = Vector2(QUADRO_TESTE) / 2.0 + Vector2(0.0, -2.0)
	assert_eq(area.size, Vector2(320, 180), "C452: tamanho da area de perambular = o da calibragem, nao o do quadro")
	assert_eq(area.position, centro + Vector2(-160, -88), "C452: canto min da area relativo ao centro")
	assert_eq(area.end, centro + Vector2(160, 92), "C452: canto max da area relativo ao centro")
	var inimigo: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	inimigo.timer_perambular.stop()
	inimigo.dentro_da_area = true
	seed(7)
	var maior: Vector2 = Vector2.ZERO
	for i: int in range(60):
		inimigo.atualiza_perambular()
		maior.x = maxf(maior.x, inimigo.destino_perambular.x)
		maior.y = maxf(maior.y, inimigo.destino_perambular.y)
		assert_true(area.has_point(inimigo.destino_perambular), "C452: destino dentro da area relativa ao centro (%s)" % inimigo.destino_perambular)
	assert_gt(maior.x, centro.x, "C452: o sorteio usa a faixa inteira do limite")
	inimigo.timer_perambular.stop()


func test_C452_perambular_mantem_o_numero_de_sorteios() -> void:
	var inimigo: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	inimigo.timer_perambular.stop()
	inimigo.dentro_da_area = true
	var bal: Balanceamento = Balanceamento.padrao()
	var area: Rect2 = GeometriaRingue.limites_perambular()
	seed(11)
	inimigo.atualiza_perambular()
	var depois: float = randf()
	seed(11)
	randf_range(bal.perambular_min, bal.perambular_max)
	randf_range(area.position.x, area.end.x)
	randf_range(area.position.y, area.end.y)
	assert_eq(depois, randf(), "C452: 3 sorteios por chamada (tempo, x, y), como antes")
	inimigo.timer_perambular.stop()


func test_C481_controles_nas_bordas_do_quadro_e_overlay_no_conteudo_centralizado() -> void:
	_quadro(QUADRO_NOVO)
	var ringue: Ringue = _ringue()
	var conteudo: Rect2 = Rect2(80, 45, 320, 180)
	var pecas: Dictionary = ringue.controles.rects()
	var stick: Rect2 = pecas["stick"]
	var ataque: Rect2 = pecas["ataque"]
	var metrica: Dictionary = ControlesToqueConfig.metrica_atual()
	var margem: float = ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_LATERAL_DP, metrica)
	var base: float = ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_BASE_DP, metrica)
	assert_eq(stick.position.x, margem, "C481: Stick encostado na borda esquerda do quadro pela margem")
	assert_eq(480.0 - ataque.end.x, margem, "C481: Ataque encostado na borda direita do quadro pela margem")
	assert_lt(stick.position.x, conteudo.position.x, "C481: Stick fora do conteudo legado (x < 80), nao deslocado")
	assert_gt(ataque.end.x, conteudo.end.x, "C481: Ataque fora do conteudo legado (x > 400), nao deslocado")
	assert_false(conteudo.intersects(stick), "C481: Stick nao toca o retangulo do conteudo")
	assert_eq(stick.end.y, 270.0 - ControlesToqueConfig.MARGEM_HOME_Y - base, "C481: base do Stick no pe do quadro novo")
	assert_eq(ataque.end.y, stick.end.y, "C481: base do Ataque no pe do quadro, como a do Stick")
	# CanvasLayer nao acompanha a camera da luta: a posicao global e a do layout
	assert_eq(ringue.controles.stick.get_global_rect().position, stick.position, "C481: a camera nao desloca os controles")
	var pausa: Rect2 = ringue.regiao_pausa()
	assert_eq(480.0 - pausa.end.x, Ringue.HUD_MARGEM, "C481: botao de pausa a 4 px da borda direita do quadro (HUD nos cantos, f855 T7b)")
	assert_gt(pausa.position.x, conteudo.end.x - 24.0, "C481: pausa no lado direito do quadro")
	var botao: Rect2 = Rect2(ringue.botao_pausa.position, ringue.botao_pausa.size)
	assert_eq(botao, pausa, "C481: o botao ocupa regiao_pausa()")
	var centro_x: float = ringue.botao_retomar.position.x + ringue.botao_retomar.size.x / 2.0
	assert_eq(centro_x, 240.0, "C481: Retomar centrado no quadro")
	assert_eq(ringue.botao_retomar.position.y, Ringue.PAUSA_BOTAO_Y + 45.0, "C481: Retomar em PAUSA_BOTAO_Y + deslocamento.y")
