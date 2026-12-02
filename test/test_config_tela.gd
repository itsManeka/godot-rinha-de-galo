extends GutTest
# f683 T1: configuracao de tela (project.godot) e preset Web (export_presets.cfg).
# Le os valores reais do projeto: nao recalcula nada, so confere o que foi gravado.

const CAMINHO_PRESETS := "res://export_presets.cfg"


func _carregar_presets() -> ConfigFile:
	var cfg := ConfigFile.new()
	var erro := cfg.load(CAMINHO_PRESETS)
	assert_eq(erro, OK, "export_presets.cfg deve carregar")
	return cfg


func test_c173_project_godot_escala_integer_e_inalterados() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode", ""), "integer", "scale_mode deve ser integer")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode", ""), "canvas_items", "mode deve seguir canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect", ""), "keep", "aspect deve seguir keep")
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width", 0), 320, "viewport largura 320")
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height", 0), 180, "viewport altura 180")
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1), 0, "filtro Nearest (0) inalterado")


func test_c174_preset_web_viewport_fit_e_orientacao() -> void:
	var cfg := _carregar_presets()
	var head := str(cfg.get_value("preset.0.options", "html/head_include", ""))
	assert_true(head.contains("viewport-fit=cover"), "head_include deve conter viewport-fit=cover")
	assert_true(head.contains("name=\"viewport\""), "head_include deve ser a meta viewport")
	# Godot 4.7.2, export PWA: 0 = Any, 1 = Landscape, 2 = Portrait.
	assert_eq(cfg.get_value("preset.0.options", "progressive_web_app/orientation", -1), 1, "PWA orientation = Landscape (1)")


func test_c175_so_preset_web_e_handheld_paisagem() -> void:
	var cfg := _carregar_presets()
	var nomes: Array = []
	var plataformas: Array = []
	for secao in cfg.get_sections():
		var s := str(secao)
		if s.begins_with("preset.") and s.count(".") == 1:
			nomes.append(str(cfg.get_value(s, "name", "")))
			plataformas.append(cfg.get_value(s, "platform", ""))
	# f680 T5: o preset do jogo (Web) e o da prova 3D (Web prova); nada de Android/iOS/desktop.
	nomes.sort()
	assert_eq(nomes, ["Web", "Web prova"], "so os presets Web e Web prova devem existir")
	assert_eq(plataformas, ["Web", "Web"], "todos os presets devem ser da plataforma Web")
	# ProjectSettings registra o padrao da engine (has_setting sempre verdadeiro): confere a linha gravada no arquivo.
	var gravado := false
	for linha in FileAccess.get_file_as_string("res://project.godot").split("\n"):
		if linha.strip_edges() == "window/handheld/orientation=0":
			gravado = true
	assert_true(gravado, "project.godot deve gravar window/handheld/orientation=0 na secao [display]")
	assert_eq(
		ProjectSettings.get_setting("display/window/handheld/orientation", -1),
		DisplayServer.SCREEN_LANDSCAPE,
		"handheld/orientation = paisagem (enum SCREEN_LANDSCAPE)"
	)
