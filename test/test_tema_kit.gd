extends GutTest

# Tema do kit de interface (f684 T1): 9-slice por `margens` do ui.json e fonte ArkPixel 10.

const UI_JSON: String = "res://assets/ui/ui.json"
const TEMA: String = "res://tema.tres"
const ESTADOS_BOTAO: Array[String] = ["normal", "hover", "pressed", "focus", "disabled"]


func _ui() -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(UI_JSON))
	assert_true(dados is Dictionary, "ui.json e um objeto JSON")
	return dados as Dictionary


func _tema() -> Theme:
	var tema: Theme = load(TEMA) as Theme
	assert_not_null(tema, "tema.tres carrega como Theme")
	return tema


func _peca_da_textura(sb: StyleBoxTexture) -> String:
	var arquivo: String = sb.texture.resource_path.get_file().get_basename()
	return arquivo.substr(0, arquivo.rfind("-"))


func test_C298_margens_do_stylebox_iguais_as_margens_da_peca_no_ui_json() -> void:
	var pecas: Dictionary = _ui()["pecas"]
	var tema: Theme = _tema()
	var conferidos: int = 0
	for tipo: String in tema.get_type_list():
		for nome: String in tema.get_stylebox_list(tipo):
			var sb: StyleBox = tema.get_stylebox(nome, tipo)
			if not sb is StyleBoxTexture:
				continue
			var st: StyleBoxTexture = sb as StyleBoxTexture
			var peca: String = _peca_da_textura(st)
			assert_true(pecas.has(peca), "%s/%s usa peca '%s' que existe no ui.json" % [tipo, nome, peca])
			if not pecas.has(peca):
				continue
			var m: Dictionary = pecas[peca]["margens"]
			var rotulo: String = "%s/%s (%s)" % [tipo, nome, peca]
			assert_eq(st.texture_margin_left, float(m["esquerda"]), "margem esquerda de " + rotulo)
			assert_eq(st.texture_margin_right, float(m["direita"]), "margem direita de " + rotulo)
			assert_eq(st.texture_margin_top, float(m["cima"]), "margem cima de " + rotulo)
			assert_eq(st.texture_margin_bottom, float(m["baixo"]), "margem baixo de " + rotulo)
			conferidos += 1
	assert_gt(conferidos, 0, "o tema tem StyleBoxTexture para conferir")


func test_C299_button_tem_5_estilos_e_fonte_arkpixel_10() -> void:
	var tema: Theme = _tema()
	for estado: String in ESTADOS_BOTAO:
		assert_true(tema.has_stylebox(estado, "Button"), "Button tem o estilo " + estado)
		assert_true(tema.get_stylebox(estado, "Button") is StyleBoxTexture, "Button/%s e StyleBoxTexture" % estado)
	var fonte: Dictionary = _ui()["fontes"]["pixel"]
	assert_not_null(tema.default_font, "tema define a fonte padrao")
	assert_eq(tema.default_font.resource_path.get_file(), "ArkPixel10-Latin.ttf", "fonte do tema = ArkPixel10-Latin.ttf")
	assert_eq(String(fonte["arquivo"]), "ArkPixel10-Latin.ttf", "ui.json aponta a mesma fonte")
	assert_eq(tema.default_font_size, 10, "tamanho da fonte do tema = 10")
	assert_eq(tema.default_font_size, int(fonte["nativo"]), "tamanho = nativo do ui.json")


func test_degenerado_estado_inexistente_nao_existe_no_button() -> void:
	assert_false(_tema().has_stylebox("estado_que_nao_existe", "Button"), "estilo inexistente nao aparece")
