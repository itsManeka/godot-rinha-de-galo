extends GutTest

# f855 T5 (achado T9b): a luta troca a cor do `body` da pagina web (`#8a6a48`) e os menus restauram `#3c2214`. Decisor puro
# testado aqui; fora da web `aplicar` e no-op.


func test_cor_da_luta_e_a_do_cenario_e_a_dos_menus_e_a_do_head_include() -> void:
	assert_eq(FundoWeb.cor_para(true), "#8a6a48", "luta: cor do cenario")
	assert_eq(FundoWeb.cor_para(false), "#3c2214", "menus: cor do head_include")
	var preset: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(preset.find("background-color:%s" % FundoWeb.cor_para(false)) >= 0, "a cor dos menus e a do <style> do head_include")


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


func test_na_web_chama_o_js_com_a_cor_da_luta_e_depois_a_dos_menus() -> void:
	var chamadas: Array[String] = []
	var avaliar: Callable = func(codigo: String) -> void: chamadas.append(codigo)
	assert_true(FundoWeb.aplicar(true, true, avaliar), "web: aplica ao entrar na luta")
	assert_true(FundoWeb.aplicar(false, true, avaliar), "web: restaura ao sair")
	assert_eq(chamadas.size(), 2, "duas chamadas")
	assert_eq(chamadas[0], FundoWeb.script_para(true), "entrar: cor da luta")
	assert_eq(chamadas[1], FundoWeb.script_para(false), "sair: cor dos menus")
