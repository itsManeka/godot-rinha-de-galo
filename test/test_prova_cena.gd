extends GutTest

## Cena da prova de rota Blender (f679 T2b): carga headless, material do galo, camera e isolamento do jogo. O render em
## si (aparencia) nao e testado aqui: a imagem capturada com janela e julgada pelo dono.

const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const CAPTURA: GDScript = preload("res://prova/Captura.gd")
const PROVA_SCRIPT: GDScript = preload("res://prova/Prova.gd")
const PASTA_PROVA: String = "res://prova"
const EXTENSOES: Array[String] = [".gd", ".tscn", ".gdshader"]
const PADROES_PROIBIDOS_NO_FILTRO: Array[String] = ["nearest"]
const PADROES_EFEITOS_PROIBIDOS: Array[String] = [
	"jitter", "affine", "warp", "dither", "outline", "contorno", "posteriz", "vertex_snap"
]
const PADROES_DO_JOGO: Array[String] = ["ringue", "jogador", "inimigo"]


func after_each() -> void:
	# a Prova publica a fase `prova` no autoload; nao deixa a fase vazar para os testes seguintes
	GameState.fase = ""
	GameState.ultimo_estado = {}


func _toque() -> InputEventScreenTouch:
	var toque: InputEventScreenTouch = InputEventScreenTouch.new()
	toque.pressed = true
	return toque


func _nova_prova() -> Node:
	var prova: Node = PROVA.instantiate()
	add_child_autofree(prova)
	return prova


func _arquivos(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with("."):
				_arquivos(caminho, saida)
		else:
			for extensao: String in EXTENSOES:
				if nome.ends_with(extensao):
					saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()


## "arquivo (padrao)" para cada padrao presente (sem diferenciar maiusculas) no texto.
func _achados_no_texto(caminho: String, texto: String, padroes: Array[String]) -> Array[String]:
	var achados: Array[String] = []
	var minusculo: String = texto.to_lower()
	for padrao: String in padroes:
		if minusculo.find(padrao) >= 0:
			achados.append("%s (%s)" % [caminho, padrao])
	return achados


func _achados_na_prova(padroes: Array[String]) -> Array[String]:
	var arquivos: Array[String] = []
	_arquivos(PASTA_PROVA, arquivos)
	assert_gt(arquivos.size(), 0, "achou arquivos em prova/")
	var achados: Array[String] = []
	for arquivo: String in arquivos:
		achados.append_array(_achados_no_texto(arquivo, FileAccess.get_file_as_string(arquivo), padroes))
	return achados


func _materiais_da_cena(raiz: Node) -> Array[BaseMaterial3D]:
	var achados: Array[BaseMaterial3D] = []
	for filho: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malha: MeshInstance3D = filho as MeshInstance3D
		for s: int in malha.mesh.get_surface_count():
			var material: BaseMaterial3D = malha.get_active_material(s) as BaseMaterial3D
			if material != null:
				achados.append(material)
	return achados


func test_C143_nenhum_material_da_prova_usa_nearest_e_a_textura_tem_filtro_linear_com_mipmap() -> void:
	var achados: Array[String] = _achados_na_prova(PADROES_PROIBIDOS_NO_FILTRO)
	assert_eq(achados.size(), 0, "filtro Nearest em prova/: %s" % "; ".join(PackedStringArray(achados)))
	var prova: Node = _nova_prova()
	var do_galo: Array[BaseMaterial3D] = prova.call("materiais_do_galo")
	assert_gt(do_galo.size(), 0, "o galo tem material")
	for material: BaseMaterial3D in do_galo:
		assert_eq(
			material.texture_filter,
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
			"filtro de textura do galo deve ser linear com mipmap"
		)
	for material: BaseMaterial3D in _materiais_da_cena(prova):
		assert_ne(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "material da cena sem Nearest")
		assert_ne(
			material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS, "material da cena sem Nearest"
		)


func test_C175_material_do_galo_e_per_pixel_com_albedo_e_filtro_linear_com_mipmap() -> void:
	var prova: Node = _nova_prova()
	var do_galo: Array[BaseMaterial3D] = prova.call("materiais_do_galo")
	assert_gt(do_galo.size(), 0, "o galo tem material")
	for material: BaseMaterial3D in do_galo:
		assert_eq(
			material.shading_mode, BaseMaterial3D.SHADING_MODE_PER_PIXEL, "material do galo deve ser per_pixel"
		)
		assert_not_null(material.albedo_texture, "material do galo com textura de albedo")
		assert_eq(
			material.texture_filter,
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
			"filtro do galo deve ser linear com mipmap"
		)


func test_C176_camera_close_3_4_de_cima_com_o_galo_inteiro_no_quadro() -> void:
	var prova: Node = _nova_prova()
	var jogo: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	var close: Camera3D = prova.get_node("Mundo/CameraClose") as Camera3D
	var centro: Vector3 = prova.call("centro_do_galo")
	var elevacao: float = close.rotation_degrees.x
	assert_between(elevacao, -35.0, -10.0, "elevacao da camera close: %f" % elevacao)
	var d_close: float = close.global_position.distance_to(centro)
	var d_jogo: float = jogo.global_position.distance_to(centro)
	assert_lt(d_close, d_jogo * 0.7, "distancia close %f deve ser < 70%% da do jogo %f" % [d_close, d_jogo])
	assert_true(jogo.current, "a camera do jogo segue a corrente")
	var mundo: SubViewport = prova.get_node("Mundo") as SubViewport
	var tamanho: Vector2 = Vector2(mundo.size)
	var fora: Array[String] = []
	for canto: Vector2 in prova.call("cantos_na_camera", close):
		if canto.x < tamanho.x * 0.05 or canto.x > tamanho.x * 0.95 or canto.y < tamanho.y * 0.05 or canto.y > tamanho.y * 0.95:
			fora.append(str(canto))
	assert_eq(fora.size(), 0, "cantos do galo fora do quadro do close (margem 5%%): %s" % "; ".join(PackedStringArray(fora)))


func test_C177_altura_do_galo_na_camera_do_jogo_fica_entre_120_e_180_px() -> void:
	var prova: Node = _nova_prova()
	var altura: float = prova.call("altura_projetada_px")
	assert_between(altura, 120.0, 180.0, "altura projetada do galo em px: %f" % altura)


func test_C145_prova_sem_jitter_warp_afim_dither_contorno_ou_posterize() -> void:
	var achados: Array[String] = _achados_na_prova(PADROES_EFEITOS_PROIBIDOS)
	assert_eq(achados.size(), 0, "efeito proibido em prova/: %s" % "; ".join(PackedStringArray(achados)))


func test_C145_busca_acusa_o_padrao_e_ignora_texto_limpo_e_vazio() -> void:
	var sujo: Array[String] = _achados_no_texto("x.gdshader", "uniform float Jitter;", PADROES_EFEITOS_PROIBIDOS)
	assert_eq(sujo.size(), 1, "jitter acusado sem diferenciar maiusculas")
	assert_eq(_achados_no_texto("x.gd", "var x: int = 1", PADROES_EFEITOS_PROIBIDOS).size(), 0, "texto limpo passa")
	assert_eq(_achados_no_texto("x.gd", "", PADROES_EFEITOS_PROIBIDOS).size(), 0, "texto vazio passa")


func test_C146_prova_carrega_e_instancia_com_galo_msaa_e_fog() -> void:
	var prova: Node = _nova_prova()
	assert_not_null(prova.get("galo"), "galo.glb instanciado na cena")
	var mundo: SubViewport = prova.get_node("Mundo") as SubViewport
	assert_ne(mundo.msaa_3d, Viewport.MSAA_DISABLED, "MSAA 3D ligado no mundo")
	var ambiente: WorldEnvironment = prova.get_node("Mundo/Ambiente") as WorldEnvironment
	assert_not_null(ambiente.environment, "environment presente")
	assert_true(ambiente.environment.fog_enabled, "fog ligado no environment")


func test_C147_mundo_640x360_e_camera_inclinada_entre_menos_80_e_menos_30_graus() -> void:
	var prova: Node = _nova_prova()
	var mundo: SubViewport = prova.get_node("Mundo") as SubViewport
	assert_eq(mundo.size, Vector2i(640, 360), "tamanho do SubViewport do mundo")
	var camera: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	var inclinacao: float = camera.rotation_degrees.x
	assert_between(inclinacao, -80.0, -30.0, "camera nem reta nem vertical: rotacao X = %f" % inclinacao)


func test_C148_prova_nao_referencia_cenas_do_jogo() -> void:
	var achados: Array[String] = _achados_na_prova(PADROES_DO_JOGO)
	assert_eq(achados.size(), 0, "referencia ao jogo em prova/: %s" % "; ".join(PackedStringArray(achados)))
	assert_eq(_achados_no_texto("x.gd", "", PADROES_DO_JOGO).size(), 0, "texto vazio nao referencia o jogo")
	assert_eq(_achados_no_texto("x.gd", "load(\"res://Ringue/x.tscn\")", PADROES_DO_JOGO).size(), 1, "referencia acusada")


func test_C225_proximo_modo_percorre_os_5_modos_na_ordem_e_volta_ao_primeiro() -> void:
	var esperado: Array[int] = [
		PROVA_SCRIPT.Modo.JOGO_PARADO,
		PROVA_SCRIPT.Modo.JOGO_ANDAR,
		PROVA_SCRIPT.Modo.JOGO_GOLPE,
		PROVA_SCRIPT.Modo.CLOSE_ANDAR,
		PROVA_SCRIPT.Modo.CLOSE_GOLPE,
	]
	assert_eq(PROVA_SCRIPT.CICLO.size(), 5, "o ciclo tem 5 modos")
	var atual: int = esperado[0]
	for i: int in range(1, 6):
		atual = PROVA_SCRIPT.proximo_modo(atual)
		assert_eq(atual, esperado[i % 5], "passo %d do ciclo deve ser o modo %d" % [i, esperado[i % 5]])
	assert_eq(atual, PROVA_SCRIPT.Modo.JOGO_PARADO, "do ultimo modo volta ao primeiro")
	assert_eq(PROVA_SCRIPT.proximo_modo(-7), PROVA_SCRIPT.Modo.JOGO_PARADO, "valor fora do ciclo volta ao primeiro")


func test_C226_prova_instancia_o_overlay_e_mostra_o_texto_do_modo_atual() -> void:
	var prova: Node = _nova_prova()
	var overlay: FpsOverlay = prova.get("overlay_fps") as FpsOverlay
	assert_not_null(overlay, "a Prova instancia o FpsOverlay em build debug")
	assert_true(overlay.get_parent() == prova, "o overlay e filho da Prova")
	assert_true(overlay.rotulo().text.contains("jogo parado"), "texto do modo inicial no overlay")
	prova.call("_input", _toque())
	assert_true(overlay.rotulo().text.contains("jogo + andar"), "texto do modo 2 no overlay")
	assert_true(overlay.rotulo().text.contains("FPS"), "o FPS segue na 1a linha")


func test_toque_avanca_o_modo_troca_camera_e_clip() -> void:
	var prova: Node = _nova_prova()
	var jogo: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	var close: Camera3D = prova.get_node("Mundo/CameraClose") as Camera3D
	var reprodutor: AnimationPlayer = prova.call("reprodutor")
	assert_true(jogo.current, "comeca na camera do jogo")
	assert_false(reprodutor.is_playing(), "comeca parado")
	prova.call("_input", _toque())
	assert_eq(reprodutor.current_animation, "andar", "modo 2 toca andar")
	prova.call("_input", _toque())
	assert_eq(reprodutor.current_animation, "golpe", "modo 3 toca golpe")
	assert_true(jogo.current, "modo 3 ainda na camera do jogo")
	prova.call("_input", _toque())
	assert_true(close.current, "modo 4 usa a camera close")
	assert_eq(reprodutor.current_animation, "andar", "modo 4 toca andar")
	prova.call("_input", _toque())
	prova.call("_input", _toque())
	assert_eq(prova.get("modo"), PROVA_SCRIPT.Modo.JOGO_PARADO, "5 toques depois de 4 voltam ao primeiro modo")
	assert_true(jogo.current, "volta a camera do jogo")
	assert_false(reprodutor.is_playing(), "volta parado")


func test_toque_solto_e_mouse_emulado_nao_avancam_o_modo() -> void:
	var prova: Node = _nova_prova()
	var solto: InputEventScreenTouch = InputEventScreenTouch.new()
	solto.pressed = false
	prova.call("_input", solto)
	var emulado: InputEventMouseButton = InputEventMouseButton.new()
	emulado.pressed = true
	emulado.button_index = MOUSE_BUTTON_LEFT
	emulado.device = InputEvent.DEVICE_ID_EMULATION
	prova.call("_input", emulado)
	assert_eq(prova.get("modo"), PROVA_SCRIPT.Modo.JOGO_PARADO, "soltar o toque e o mouse emulado nao avancam")
	var real: InputEventMouseButton = InputEventMouseButton.new()
	real.pressed = true
	real.button_index = MOUSE_BUTTON_LEFT
	prova.call("_input", real)
	assert_eq(prova.get("modo"), PROVA_SCRIPT.Modo.JOGO_ANDAR, "clique real avanca")


func test_prova_publica_a_fase_prova_na_ponte() -> void:
	_nova_prova()
	assert_eq(GameState.fase, PonteEstado.FASE_PROVA, "a Prova publica a fase prova")
	assert_eq(GameState.ultimo_estado["fase"], "prova", "a fase prova chega ao estado publicado")
	var fps: Dictionary = GameState.ultimo_estado["fps"] as Dictionary
	assert_true(fps.has("atual") and fps.has("minimo"), "fps.atual e fps.minimo estao no estado da prova")


func test_captura_ampliar_multiplica_o_tamanho_sem_mudar_a_original() -> void:
	var original: Image = Image.create(4, 3, false, Image.FORMAT_RGBA8)
	var duas_vezes: Image = CAPTURA.ampliar(original, 2)
	var quatro_vezes: Image = CAPTURA.ampliar(original, 4)
	assert_eq(duas_vezes.get_size(), Vector2i(8, 6), "ampliada 2x")
	assert_eq(quatro_vezes.get_size(), Vector2i(16, 12), "ampliada 4x")
	assert_eq(original.get_size(), Vector2i(4, 3), "original intacta")


func test_captura_argumento_saida_le_o_valor_e_vazio_sem_o_argumento() -> void:
	assert_eq(CAPTURA.argumento_saida(PackedStringArray(["--x", "--saida=D:/a/b"])), "D:/a/b", "le o valor")
	assert_eq(CAPTURA.argumento_saida(PackedStringArray()), "", "sem argumentos")
	assert_eq(CAPTURA.argumento_saida(PackedStringArray(["--outra=1"])), "", "sem --saida")
