extends GutTest

# f855 T5 (achado T9b): a luta troca a cor do `body` da pagina web (`#8a6a48`) e os menus restauram `#3c2214`. Decisor puro
# testado aqui; fora da web `aplicar` e no-op.


func test_cor_da_luta_e_a_do_cenario_e_a_dos_menus_e_a_do_head_include() -> void:
	assert_eq(FundoWeb.cor_para(true), "#8a6a48", "luta: cor do cenario")
	assert_eq(FundoWeb.cor_para(false), "#3c2214", "menus: cor do head_include")
	var preset: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(preset.find("background-color:%s" % FundoWeb.cor_para(false)) >= 0, "a cor dos menus e a do <style> do head_include")


func test_cor_do_style_do_head_include_do_preset_web_e_a_cor_dos_menus() -> void:
	var preset: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	var linha: String = ""
	for candidata: String in preset.split("\n"):
		if candidata.begins_with("html/head_include="):
			linha = candidata
			break
	assert_ne(linha, "", "fixture: o preset tem a linha html/head_include")
	var cores: RegEx = RegEx.new()
	cores.compile("<style>[^<]*background-color:(#[0-9a-fA-F]{6})[;}]")
	var achado: RegExMatch = cores.search(linha)
	assert_not_null(achado, "o <style> do head_include declara background-color com cor #rrggbb")
	if achado != null:
		assert_eq(achado.get_string(1), FundoWeb.COR_MENUS, "a cor do <style> do head_include e FundoWeb.COR_MENUS (#3c2214)")


func test_script_aplica_a_cor_ao_body_e_ao_html() -> void:
	var codigo: String = FundoWeb.script_para(true)
	assert_true(codigo.find("document.body.style.backgroundColor='#8a6a48'") >= 0, "body na cor da luta")
	assert_true(codigo.find("document.documentElement.style.backgroundColor='#8a6a48'") >= 0, "html na cor da luta")
	assert_true(FundoWeb.script_para(false).find("#3c2214") >= 0, "restaura a cor dos menus")


func test_fora_da_web_nao_chama_o_js() -> void:
	var chamadas: Array[String] = []
	var avaliar: Callable = func(codigo: String) -> void: chamadas.append(codigo)
	assert_false(FundoWeb.aplicar(true, false, avaliar), "sem web: nada aplicado")
	assert_eq(chamadas.size(), 0, "sem web: o JS nao e chamado")
	assert_false(FundoWeb.aplicar(true), "o editor/headless nao e web: no-op")


# A guarda vale onde a string chega ao eval (`aplicar`): cor fora de `#rrggbb` = o `avaliar` nao e chamado
func _aplicar_com_cor(cor: Variant) -> Array:
	var chamadas: Array[String] = []
	var avaliar: Callable = func(codigo: String) -> void: chamadas.append(codigo)
	var chamou: bool = FundoWeb.aplicar(true, true, avaliar, cor)
	return [chamou, chamadas]


func _assert_recusada(cor: Variant, rotulo: String) -> void:
	var r: Array = _aplicar_com_cor(cor)
	assert_false(r[0], "%s: aplicar devolve false" % rotulo)
	assert_eq((r[1] as Array).size(), 0, "%s: o avaliar (eval) nao e chamado" % rotulo)
	assert_eq(FundoWeb.script_para(true, cor), "", "%s: script_para nao monta script" % rotulo)


func test_cor_com_injecao_de_js_e_recusada() -> void:
	_assert_recusada("#fff';alert(1);//", "injecao JS")


func test_cor_com_fechamento_de_style_e_recusada() -> void:
	_assert_recusada("red;}</style>", "fecha style")


func test_cor_vazia_e_recusada() -> void:
	_assert_recusada("", "string vazia")


func test_cor_com_espaco_no_fim_e_recusada() -> void:
	_assert_recusada("#3c2214 ", "espaco no fim")


func test_cor_com_cinco_digitos_e_recusada() -> void:
	_assert_recusada("#3c221", "5 digitos")


func test_cor_com_unicode_e_recusada() -> void:
	_assert_recusada("#３c2214", "digito unicode fullwidth")


func test_cores_reais_da_luta_e_dos_menus_chegam_ao_avaliar() -> void:
	for cor: String in [FundoWeb.COR_LUTA, FundoWeb.COR_MENUS]:
		var r: Array = _aplicar_com_cor(cor)
		assert_true(r[0], "%s: aplicar devolve true" % cor)
		assert_eq((r[1] as Array).size(), 1, "%s: o avaliar e chamado 1x" % cor)
		assert_true(((r[1] as Array)[0] as String).contains("backgroundColor='%s'" % cor), "%s: o script leva a cor" % cor)
	var chamadas: Array[String] = []
	var avaliar: Callable = func(codigo: String) -> void: chamadas.append(codigo)
	FundoWeb.aplicar(true, true, avaliar)
	FundoWeb.aplicar(false, true, avaliar)
	assert_eq(chamadas.size(), 2, "o fio de producao (sem cor injetada) chega duas vezes ao avaliar")


func test_na_web_chama_o_js_com_a_cor_da_luta_e_depois_a_dos_menus() -> void:
	var chamadas: Array[String] = []
	var avaliar: Callable = func(codigo: String) -> void: chamadas.append(codigo)
	assert_true(FundoWeb.aplicar(true, true, avaliar), "web: aplica ao entrar na luta")
	assert_true(FundoWeb.aplicar(false, true, avaliar), "web: restaura ao sair")
	assert_eq(chamadas.size(), 2, "duas chamadas")
	assert_eq(chamadas[0], FundoWeb.script_para(true), "entrar: cor da luta")
	assert_eq(chamadas[1], FundoWeb.script_para(false), "sair: cor dos menus")
