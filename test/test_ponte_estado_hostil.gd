extends GutTest

# Nome hostil na ponte de estado (C71, C72, C73). `campeao_nome` e `galo` levam aspas, barra invertida, quebra de
# linha e `</script>`. O payload vai ao `JavaScriptBridge.eval` como uma unica atribuicao: o trecho depois do prefixo
# tem de ser um JSON so (sem sobra) e devolver os textos exatos. O eval nao passa por HTML, entao o `</script>` que
# sobra no JSON fica dentro de uma string JS e nao encerra nada; o teste confere que ele esta la e que a string volta
# inteira. PonteEstado.gd nao muda: JSON.stringify ja escapa aspas, barra e quebra de linha.

const PREFIXO := "window.__GAME_STATE__ = "
const HOSTIL := "Wen\"del\\x\ny</script><b>z"


# Trecho do payload depois do prefixo (vazio se o prefixo nao estiver la; o assert de prefixo acusa)
func _trecho_json(payload: String) -> String:
	if not payload.begins_with(PREFIXO):
		return ""
	return payload.substr(PREFIXO.length())


func test_C71_campeao_nome_hostil_volta_igual_e_o_payload_e_json_unico() -> void:
	var estado: Dictionary = PonteEstado.build("luta", 0.0, 0, HOSTIL, "", 0.0, 0.0, 0, 0.0, 0.0, "", "rei")
	var payload: String = PonteEstado.payload_js(estado)
	assert_true(payload.begins_with(PREFIXO), "C71: payload comeca com a atribuicao unica")
	assert_eq(payload.count(PREFIXO), 1, "C71: uma unica atribuicao no payload")
	var parser := JSON.new()
	assert_eq(parser.parse(_trecho_json(payload)), OK, "C71: o trecho depois do prefixo e um JSON so, sem sobra")
	assert_eq(payload.count("</script>"), 1, "C71: </script> aparece uma vez, dentro da string JSON")
	assert_false(payload.contains("\n"), "C71: payload sem quebra de linha crua")
	var lido: Variant = parser.data
	assert_typeof(lido, TYPE_DICTIONARY, "C71: o trecho e um objeto")
	if not (lido is Dictionary):
		return
	assert_eq((lido as Dictionary)["campeao_nome"], HOSTIL, "C71: campeao_nome volta exatamente igual")


func test_C72_galo_e_campeao_hostis_no_mesmo_payload_mantem_atribuicao_e_textos() -> void:
	var estado: Dictionary = PonteEstado.build("luta", 0.0, 0, HOSTIL, HOSTIL, 0.0, 0.0, 0, 0.0, 0.0, "", "rei")
	var payload: String = PonteEstado.payload_js(estado)
	assert_true(payload.begins_with(PREFIXO), "C72: payload comeca com a atribuicao unica")
	assert_eq(payload.count(PREFIXO), 1, "C72: uma unica atribuicao no payload")
	var parser := JSON.new()
	assert_eq(parser.parse(_trecho_json(payload)), OK, "C72: o trecho e um JSON so, sem sobra depois do objeto")
	assert_eq(payload.count("</script>"), 2, "C72: </script> aparece uma vez em cada campo hostil, dentro de string JSON")
	assert_false(payload.contains("\n"), "C72: payload sem quebra de linha crua")
	var lido: Variant = parser.data
	assert_typeof(lido, TYPE_DICTIONARY, "C72: o trecho e um objeto")
	if not (lido is Dictionary):
		return
	var d: Dictionary = lido as Dictionary
	assert_eq(d["galo"], HOSTIL, "C72: galo volta exatamente igual")
	assert_eq(d["campeao_nome"], HOSTIL, "C72: campeao_nome volta exatamente igual no mesmo payload")
	assert_eq(d["fase"], "luta", "C72: fase depois dos campos hostis continua correta")
	assert_eq(d["tipo_luta"], "rei", "C72: tipo_luta depois dos campos hostis continua correto")


# U+2028/U+2029: separadores de linha que o JS anterior ao ES2019 recusava dentro de string literal. O eval roda em JS
# moderno, entao basta o payload continuar um JSON so e o texto voltar inteiro.
func test_C73_separadores_de_linha_unicode_voltam_iguais_no_payload() -> void:
	var separadores := "a b c"
	var estado: Dictionary = PonteEstado.build("luta", 0.0, 0, separadores, separadores, 0.0, 0.0, 0, 0.0, 0.0, "", "rei")
	var payload: String = PonteEstado.payload_js(estado)
	assert_eq(payload.count(PREFIXO), 1, "C73: uma unica atribuicao no payload")
	var parser := JSON.new()
	assert_eq(parser.parse(_trecho_json(payload)), OK, "C73: o trecho com U+2028/U+2029 e um JSON so")
	var lido: Variant = parser.data
	assert_typeof(lido, TYPE_DICTIONARY, "C73: o trecho e um objeto")
	if not (lido is Dictionary):
		return
	assert_eq((lido as Dictionary)["galo"], separadores, "C73: galo com U+2028/U+2029 volta exatamente igual")
	assert_eq((lido as Dictionary)["campeao_nome"], separadores, "C73: campeao_nome com U+2028/U+2029 volta igual")
