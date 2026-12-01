extends GutTest

# Exclusao da pasta prova/ do export (f678 T6): le export_presets.cfg e confere a carga da cena.

const CFG: String = "res://export_presets.cfg"
const CENA: String = "res://prova/Prova.tscn"


func _carregar_cfg() -> ConfigFile:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load(CFG), OK, "nao leu export_presets.cfg")
	return cfg


func _itens_do_filtro(cfg: ConfigFile, secao: String) -> Array:
	var valor: String = str(cfg.get_value(secao, "exclude_filter", ""))
	var itens: Array = []
	for parte in valor.split(","):
		itens.append(parte.strip_edges())
	return itens


func test_C156_exclude_filter_do_web_mantem_existentes_e_inclui_prova() -> void:
	var itens: Array = _itens_do_filtro(_carregar_cfg(), "preset.0")
	assert_true(itens.has("prova/*"), "exclude_filter do Web sem prova/*")
	assert_true(itens.has("export/*"), "exclude_filter do Web perdeu export/*")
	assert_true(itens.has("test/*"), "exclude_filter do Web perdeu test/*")


func test_C157_todo_preset_exclui_prova() -> void:
	var cfg: ConfigFile = _carregar_cfg()
	var presets: int = 0
	for secao in cfg.get_sections():
		if secao.begins_with("preset.") and not secao.ends_with(".options"):
			presets += 1
			var itens: Array = _itens_do_filtro(cfg, secao)
			assert_true(itens.has("prova/*"), "preset %s sem prova/* no exclude_filter" % secao)
	assert_gte(presets, 1, "nenhum preset lido do export_presets.cfg")


func test_C158_cena_prova_carrega_e_libera_sem_erro() -> void:
	var cena: PackedScene = load(CENA) as PackedScene
	assert_not_null(cena, "Prova.tscn nao carregou")
	var no: Node = cena.instantiate()
	add_child(no)
	await wait_process_frames(2)
	no.queue_free()
	await wait_process_frames(2)
	assert_false(is_instance_valid(no), "Prova nao foi liberada")
