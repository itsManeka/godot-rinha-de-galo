extends GutTest

## Fiacao do ramo release (f687 T2). Os decisores puros (`DebugArgs.param_de`, `PonteEstado.deve_publicar`,
## `FpsOverlay.ligado_por_flag`, `Loja.aplica_visibilidade_cheats`) ja tem teste com `is_debug=false` (test_tela_debug,
## test_game_state, test_hud_f770, test_cheats_loja). O GUT roda em build debug, entao um teste de release nao ve a
## fiacao: se o call site trocar `OS.is_debug_build()` por outra coisa, nenhum teste vermelho. Aqui a leitura do fonte
## trava os call sites; o `param_de` agregado cobre o caminho de query com is_debug=false.

const LOJA := "res://menus/Loja.gd"
const DEBUG_ARGS := "res://DebugArgs.gd"
const PONTE := "res://PonteEstado.gd"
const RINGUE := "res://Ringue.gd"


func test_C393_loja_debugargs_e_ponte_passam_is_debug_build_aos_decisores() -> void:
	assert_true(
		FileAccess.get_file_as_string(LOJA).contains("aplica_visibilidade_cheats(OS.is_debug_build())"),
		"C393: a Loja passa OS.is_debug_build() a aplica_visibilidade_cheats"
	)
	assert_true(
		FileAccess.get_file_as_string(DEBUG_ARGS).contains("param_de(OS.has_feature(\"web\"), OS.is_debug_build(),"),
		"C393: DebugArgs.param passa OS.is_debug_build() a param_de"
	)
	assert_true(
		FileAccess.get_file_as_string(PONTE).contains("deve_publicar(OS.has_feature(\"web\"), OS.is_debug_build())"),
		"C393: PonteEstado.publish passa OS.is_debug_build() a deve_publicar"
	)


func test_C394_ringue_passa_is_debug_build_ao_deve_publicar() -> void:
	assert_true(
		FileAccess.get_file_as_string(RINGUE).contains("deve_publicar(OS.has_feature(\"web\"), OS.is_debug_build())"),
		"C394: o Ringue liga o physics da ponte pelo deve_publicar com o flag de build debug"
	)


func test_C395_param_de_com_query_web_devolve_null_em_release() -> void:
	assert_null(
		DebugArgs.param_de(true, false, PackedStringArray(), "hud_ko", "tela"),
		"C395: ?tela=hud_ko em web release devolve null"
	)
	assert_null(
		DebugArgs.param_de(true, false, PackedStringArray(), "1", "fps"),
		"C395: ?fps=1 em web release devolve null"
	)
	assert_null(
		DebugArgs.param_de(true, false, PackedStringArray(), "1", "semderrota"),
		"C426: ?semderrota=1 em web release devolve null"
	)
	assert_null(
		DebugArgs.param_de(true, false, PackedStringArray(), "1", "iaparada"),
		"C433: ?iaparada=1 em web release devolve null"
	)
