extends GutTest

## Isolamento e reprodutibilidade da prova de rota Blender (f679 T9): `prova/` fora do export Web, LEIAME com os comandos
## de geracao e de captura, `.glb` regenerado do zero igual ao versionado e carga headless da `Prova.tscn`.

const PRESETS: String = "res://export_presets.cfg"
const PROJETO: String = "res://project.godot"
const LEIAME: String = "res://prova/LEIAME.md"
const GDIGNORE: String = "res://tools/blender/.gdignore"
const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const GALO_TRELLIS_PY: String = "res://tools/blender/galo_trellis.py"
const FILTRO_PROVA: String = "prova/*"
const FILTROS_ANTIGOS: Array[String] = ["export/*", "test/*"]
const VARIANTES: Dictionary = {
	"comum": "res://prova/modelos/galo.glb",
	"alto": "res://prova/modelos/galo_alto.glb",
	"pesado": "res://prova/modelos/galo_pesado.glb"
}


## Filtros de exclusao do preset de nome `nome_preset` em `texto_cfg` (vazio se nao ha o preset).
func _filtros_do_preset(texto_cfg: String, nome_preset: String) -> PackedStringArray:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.parse(texto_cfg) != OK:
		return PackedStringArray()
	for secao: String in cfg.get_sections():
		if cfg.get_value(secao, "name", "") == nome_preset:
			var bruto: String = cfg.get_value(secao, "exclude_filter", "")
			var filtros: PackedStringArray = PackedStringArray()
			for filtro: String in bruto.split(","):
				filtros.append(filtro.strip_edges())
			return filtros
	return PackedStringArray()


## Linha do LEIAME que roda `galo_trellis.py` com `--variante <variante>`; vazia se nao ha.
func _comando_da_variante(texto: String, variante: String) -> String:
	for linha: String in texto.split("\n"):
		if linha.contains("galo_trellis.py") and linha.ends_with("--variante " + variante):
			return linha
	return ""


func test_C163_preset_web_exclui_prova_do_export_sem_tirar_os_filtros_antigos() -> void:
	var filtros: PackedStringArray = _filtros_do_preset(FileAccess.get_file_as_string(PRESETS), "Web")
	assert_true(filtros.has(FILTRO_PROVA), "exclude_filter do preset Web sem '%s': %s" % [FILTRO_PROVA, filtros])
	for antigo: String in FILTROS_ANTIGOS:
		assert_true(filtros.has(antigo), "filtro '%s' sumiu do preset Web: %s" % [antigo, filtros])


## Quantos presets de `texto_cfg` tem o nome `nome_preset`.
func _presets_com_nome(texto_cfg: String, nome_preset: String) -> int:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.parse(texto_cfg) != OK:
		return 0
	var total: int = 0
	for secao: String in cfg.get_sections():
		if cfg.get_value(secao, "name", "") == nome_preset:
			total += 1
	return total


func test_C227_preset_web_exclui_prova_e_web_prova_nao_com_nomes_distintos() -> void:
	var texto: String = FileAccess.get_file_as_string(PRESETS)
	assert_eq(_presets_com_nome(texto, "Web"), 1, "deve haver exatamente 1 preset de nome Web")
	assert_eq(_presets_com_nome(texto, "Web prova"), 1, "deve haver exatamente 1 preset de nome Web prova")
	var web: PackedStringArray = _filtros_do_preset(texto, "Web")
	assert_true(web.has(FILTRO_PROVA), "Web deve manter '%s' no exclude_filter: %s" % [FILTRO_PROVA, web])
	var prova: PackedStringArray = _filtros_do_preset(texto, "Web prova")
	assert_false(prova.has(FILTRO_PROVA), "Web prova nao pode excluir '%s': %s" % [FILTRO_PROVA, prova])
	for antigo: String in FILTROS_ANTIGOS:
		assert_true(prova.has(antigo), "Web prova deve manter '%s' no exclude_filter: %s" % [antigo, prova])


func test_C227_contador_de_presets_acusa_nome_duplicado_ausente_e_texto_vazio() -> void:
	var duplicado: String = "[preset.0]\nname=\"Web\"\n[preset.1]\nname=\"Web\"\n"
	assert_eq(_presets_com_nome(duplicado, "Web"), 2, "nome duplicado contado 2x")
	assert_eq(_presets_com_nome(duplicado, "Web prova"), 0, "nome ausente = 0")
	assert_eq(_presets_com_nome("", "Web"), 0, "texto vazio = 0")


func test_C163_leitor_de_filtros_acusa_filtro_ausente_preset_inexistente_e_texto_vazio() -> void:
	var sem_prova: String = "[preset.0]\nname=\"Web\"\nexclude_filter=\"export/*, test/*\"\n"
	assert_false(_filtros_do_preset(sem_prova, "Web").has(FILTRO_PROVA), "sem a linha, a prova nao e excluida")
	assert_eq(_filtros_do_preset(sem_prova, "Android").size(), 0, "preset inexistente = sem filtros")
	assert_eq(_filtros_do_preset("", "Web").size(), 0, "texto vazio = sem filtros")


## Linhas de `texto` que citam `res://prova` (aparadas).
func _linhas_que_citam_a_prova(texto: String) -> PackedStringArray:
	var achadas: PackedStringArray = PackedStringArray()
	for linha: String in texto.split("\n"):
		if linha.contains("res://prova"):
			achadas.append(linha.strip_edges())
	return achadas


## `custom_features` (lista separada por virgula) do preset de nome `nome_preset`; vazia se nao ha.
func _features_do_preset(texto_cfg: String, nome_preset: String) -> PackedStringArray:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.parse(texto_cfg) != OK:
		return PackedStringArray()
	for secao: String in cfg.get_sections():
		if cfg.get_value(secao, "name", "") == nome_preset:
			var features: PackedStringArray = PackedStringArray()
			for feature: String in (cfg.get_value(secao, "custom_features", "") as String).split(","):
				if feature.strip_edges() != "":
					features.append(feature.strip_edges())
			return features
	return PackedStringArray()


func test_C163_project_godot_so_aponta_para_a_prova_pelo_override_prova_e_so_o_preset_web_prova_tem_a_tag() -> void:
	var projeto: String = FileAccess.get_file_as_string(PROJETO)
	assert_gt(projeto.length(), 0, "project.godot lido")
	assert_true(
		projeto.contains("\nrun/main_scene=\"res://menus/MenuIniciar.tscn\""),
		"run/main_scene base deve seguir apontando para o menu"
	)
	var citam: PackedStringArray = _linhas_que_citam_a_prova(projeto)
	assert_eq(citam.size(), 1, "project.godot cita res://prova em %d linhas: %s" % [citam.size(), citam])
	assert_true(
		citam[0].begins_with("run/main_scene.prova="),
		"o unico override para prova/ deve ser o sufixo .prova: %s" % citam[0]
	)
	var presets: String = FileAccess.get_file_as_string(PRESETS)
	assert_true(_features_do_preset(presets, "Web prova").has("prova"), "preset Web prova sem a feature prova")
	assert_false(_features_do_preset(presets, "Web").has("prova"), "preset Web nao pode ter a feature prova")


func test_C163_leitores_do_project_godot_e_das_features_acusam_desvio_e_texto_vazio() -> void:
	assert_eq(_linhas_que_citam_a_prova("run/main_scene=\"res://prova/P.tscn\"\n").size(), 1, "main scene na prova acusada")
	assert_eq(_linhas_que_citam_a_prova("").size(), 0, "texto vazio nao cita")
	var cfg: String = "[preset.0]\nname=\"Web\"\ncustom_features=\"a, prova\"\n"
	assert_true(_features_do_preset(cfg, "Web").has("prova"), "feature presente lida")
	assert_eq(_features_do_preset(cfg, "Outro").size(), 0, "preset inexistente = sem features")
	assert_eq(_features_do_preset("", "Web").size(), 0, "texto vazio = sem features")


func test_C164_leiame_cita_o_comando_de_geracao_e_o_de_captura_e_tools_blender_tem_gdignore() -> void:
	var texto: String = FileAccess.get_file_as_string(LEIAME)
	assert_true(texto.contains("-b --python-exit-code 1 -P tools/blender/galo_trellis.py"), "LEIAME sem o comando blender -b -P")
	for variante: String in VARIANTES:
		assert_ne(_comando_da_variante(texto, variante), "", "LEIAME sem o comando da variante %s" % variante)
		assert_true(texto.contains(VARIANTES[variante].trim_prefix("res://")), "LEIAME sem a saida da variante %s" % variante)
	assert_true(texto.contains("res://prova/Captura.tscn"), "LEIAME sem o comando de captura")
	assert_true(texto.contains("--saida="), "LEIAME sem o argumento --saida do comando de captura")
	assert_true(texto.contains("--headless") and texto.contains("nunca `--headless`"), "LEIAME deve proibir captura headless")
	assert_true(FileAccess.file_exists(GDIGNORE), "tools/blender/.gdignore existe")


func test_C164_busca_do_comando_acha_a_variante_e_nao_confunde_nem_aceita_vazio() -> void:
	var texto: String = "\"$B\" -b -P tools/blender/galo_trellis.py -- --variante alto\n\"$B\" -P x.py -- --variante pesado\n"
	assert_ne(_comando_da_variante(texto, "alto"), "", "acha a variante presente")
	assert_eq(_comando_da_variante(texto, "pesado"), "", "so linha de galo_trellis.py conta")
	assert_eq(_comando_da_variante(texto, "comum"), "", "variante ausente")
	assert_eq(_comando_da_variante("", "alto"), "", "texto vazio")


## C165: so com `BLENDER_PATH` (o Blender nao roda no CI nem em GUT sem ele). Segue o LEIAME: o comando de cada variante
## (acrescido de `--out` para nao tocar o repo) roda 2x e as duas saidas tem o sha256 do `.glb` versionado.
func test_C165_regenerar_cada_glb_pelo_leiame_duas_vezes_da_o_sha256_versionado() -> void:
	var texto: String = FileAccess.get_file_as_string(LEIAME)
	for variante: String in VARIANTES:
		assert_ne(_comando_da_variante(texto, variante), "", "LEIAME sem o comando da variante %s" % variante)
	var blender: String = OS.get_environment("BLENDER_PATH")
	if blender == "":
		pending("BLENDER_PATH ausente: so a presenca dos comandos no LEIAME foi conferida")
		return
	var script_abs: String = ProjectSettings.globalize_path(GALO_TRELLIS_PY)
	var pasta: String = OS.get_user_data_dir().path_join("t9_reprodutibilidade")
	DirAccess.make_dir_recursive_absolute(pasta)
	for variante: String in VARIANTES:
		var versionado: String = FileAccess.get_sha256(ProjectSettings.globalize_path(VARIANTES[variante] as String))
		for rodada: int in 2:
			var arquivo: String = pasta.path_join("%s_%d.glb" % [variante, rodada])
			var saida: Array = []
			var codigo: int = OS.execute(
				blender,
				["-b", "--python-exit-code", "1", "-P", script_abs, "--", "--variante", variante, "--out", arquivo],
				saida
			)
			assert_eq(codigo, 0, "blender saiu com %d (%s, rodada %d)" % [codigo, variante, rodada + 1])
			assert_eq(
				FileAccess.get_sha256(arquivo),
				versionado,
				"sha256 de %s na rodada %d difere do .glb versionado (regenere ou o script mudou)" % [variante, rodada + 1]
			)
			DirAccess.remove_absolute(arquivo)
	DirAccess.remove_absolute(pasta)


func test_C166_prova_tscn_carrega_headless_e_instancia_sem_erro() -> void:
	assert_not_null(PROVA, "Prova.tscn carregou")
	assert_true(PROVA.can_instantiate(), "Prova.tscn instanciavel")
	var prova: Node = PROVA.instantiate()
	add_child_autofree(prova)
	assert_not_null(prova.get_node_or_null("Mundo"), "SubViewport do mundo na cena")
	assert_not_null(prova.get("galo"), "galo.glb instanciado na cena")
