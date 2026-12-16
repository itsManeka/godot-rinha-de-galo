extends GutTest

# Validacao estatica dos roteiros de captura em 2 janelas (tela-safe-area-*.smoke.json): seed e override de safe area
# no path, viewport, `expect` de tela/safe, chaves da ponte e toques (`tap`) do retrato. A rodada real e do game-smoke.

const PASTA: String = "res://test/smoke/"
const PAISAGEM: String = "tela-safe-area-paisagem"
const RETRATO: String = "tela-safe-area-retrato"
const ROTEIROS: Array[String] = [PAISAGEM, RETRATO]
const OPERADORES: Array[String] = ["eq", "ne", "gt", "gte", "lt", "lte"]

# Retrato 360x640 sob a variante A (padrao, sem barras): o raiz em `expand` com escala fracionaria 360/480 = 0,75 (x) e
# 640/853 (y; a area visivel tem 480x853 px logicos, o motor trunca). O quadro 480x270 e o retangulo seguro centrado na
# vertical: origem em y = (853 - 270) / 2 = 291 (piso). Os cliques da rinha de paisagem estao em px do viewport 960x540
# (escala 2): px logicos do quadro = clique / 2; tela do retrato = (x * 0,75, (y + 291) * 640 / 853).
const ESCALA_RETRATO_X: float = 0.75
const ESCALA_RETRATO_Y: float = 640.0 / 853.0
const SEGURO_RETRATO_Y: float = 291.0
const VIEWPORT_PAISAGEM: Array[float] = [960.0, 540.0]
const SAFE_OVERRIDE: Dictionary = {"safe.esq": 24.0, "safe.topo": 0.0, "safe.dir": 24.0, "safe.base": 12.0}


func _carregar(nome: String) -> Dictionary:
	var arquivo := FileAccess.open(PASTA + nome + ".smoke.json", FileAccess.READ)
	if arquivo == null:
		return {}
	var parsed: Variant = JSON.parse_string(arquivo.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


func _passos(nome: String) -> Array:
	return _carregar(nome).get("steps", [])


func _cliques(nome: String) -> Array:
	var out: Array = []
	for passo: Dictionary in _passos(nome):
		if passo.has("tap"):
			out.append(passo["tap"])
	return out


# Valor do operador `eq` de uma chave no 1o expect que a traz; null se nao houver
func _eq(nome: String, chave: String) -> Variant:
	for passo: Dictionary in _passos(nome):
		if passo.has("expect") and (passo["expect"] as Dictionary).has(chave):
			var valor: Variant = (passo["expect"] as Dictionary)[chave]
			if typeof(valor) == TYPE_DICTIONARY:
				return (valor as Dictionary).get("eq", null)
			return null
	return null


func _problemas_expect(exigencia: Dictionary) -> Array[String]:
	var ruins: Array[String] = []
	if exigencia.is_empty():
		ruins.append("expect vazio")
	for chave: Variant in exigencia.keys():
		if not PonteEstado.chave_publicada(str(chave)):
			ruins.append("chave fora da ponte: %s" % str(chave))
		var valor: Variant = exigencia[chave]
		if typeof(valor) == TYPE_DICTIONARY:
			var comparacao: Dictionary = valor
			if comparacao.size() != 1:
				ruins.append("%s: exatamente um operador" % str(chave))
			for operador: Variant in comparacao.keys():
				if not OPERADORES.has(str(operador)):
					ruins.append("%s: operador invalido %s" % [str(chave), str(operador)])
	return ruins


func _confere_seed_safe_viewport(nome: String, viewport: Array) -> void:
	var spec: Dictionary = _carregar(nome)
	assert_gt(spec.size(), 0, "%s: o roteiro deve existir e parsear como objeto JSON" % nome)
	var caminho: String = str(spec.get("path", ""))
	assert_true("seed=42" in caminho, "%s: path com seed=42" % nome)
	assert_true("safe=24,0,24,12" in caminho, "%s: path com o override safe=24,0,24,12" % nome)
	assert_eq(spec.get("viewport", null), viewport, "%s: viewport %s" % [nome, str(viewport)])


func test_C215_roteiro_paisagem_tem_seed_42_safe_e_viewport_960x540() -> void:
	_confere_seed_safe_viewport(PAISAGEM, VIEWPORT_PAISAGEM)


func test_C216_roteiro_retrato_tem_seed_42_safe_e_viewport_360x640() -> void:
	_confere_seed_safe_viewport(RETRATO, [360.0, 640.0])


func test_C217_expect_de_escala_e_safe_iguais_ao_override() -> void:
	assert_eq(_eq(PAISAGEM, "tela.escala"), 2.0, "paisagem: tela.escala eq 2")
	assert_eq(_eq(RETRATO, "tela.escala"), 1.0, "retrato: tela.escala eq 1")
	for nome in ROTEIROS:
		for chave: String in SAFE_OVERRIDE.keys():
			assert_eq(_eq(nome, chave), SAFE_OVERRIDE[chave], "%s: %s eq %s (override)" % [nome, chave, str(SAFE_OVERRIDE[chave])])


func test_C218_chaves_e_operadores_dos_expect_sao_validos() -> void:
	assert_eq(_problemas_expect({"tela.altura": {"contem": 1}, "campeo": 1}).size(), 2, "validador reprova operador e chave invalidos")
	for nome in ROTEIROS:
		var expects: int = 0
		for i in _passos(nome).size():
			var passo: Dictionary = _passos(nome)[i]
			if passo.has("expect"):
				expects += 1
				var problemas: Array[String] = _problemas_expect(passo["expect"])
				assert_eq(problemas.size(), 0, "%s steps[%d]: %s" % [nome, i, str(problemas)])
		assert_gt(expects, 0, "%s: tem expect" % nome)


func test_C219_cliques_do_retrato_sao_centro_logico_da_rinha_mais_a_barra() -> void:
	var origem: Array = _cliques("rinha")
	var retrato: Array = _cliques(RETRATO)
	var paisagem: Array = _cliques(PAISAGEM)
	assert_gt(origem.size(), 0, "rinha: tem cliques de origem")
	assert_eq(retrato.size(), origem.size(), "retrato: mesmo numero de cliques da rinha")
	assert_eq(paisagem.size(), origem.size(), "paisagem: mesmo numero de cliques da rinha")
	for k in mini(mini(retrato.size(), origem.size()), paisagem.size()):
		var base: Array = origem[k]
		var ponto: Array = retrato[k]
		var esperado_x: float = float(base[0]) / 2.0 * ESCALA_RETRATO_X
		var esperado_y: float = (float(base[1]) / 2.0 + SEGURO_RETRATO_Y) * ESCALA_RETRATO_Y
		assert_almost_eq(float(ponto[0]), esperado_x, 1.0, "retrato: clique %d com x diferente de centro logico no quadro seguro" % k)
		assert_almost_eq(float(ponto[1]), esperado_y, 1.0, "retrato: clique %d com y diferente de centro logico no quadro seguro" % k)
		assert_true(float(ponto[0]) >= 0.0 and float(ponto[0]) < 360.0, "retrato: clique %d com x fora de 360" % k)
		assert_true(float(ponto[1]) >= 0.0 and float(ponto[1]) < 640.0, "retrato: clique %d com y fora de 640" % k)
		var par: Array = paisagem[k]
		assert_eq(float(par[0]), float(base[0]), "paisagem: clique %d com x diferente da rinha" % k)
		assert_eq(float(par[1]), float(base[1]), "paisagem: clique %d com y diferente da rinha" % k)


func test_C220_roteiros_estao_no_leiame() -> void:
	var leiame: String = FileAccess.get_file_as_string(PASTA + "LEIAME.md")
	for nome in ROTEIROS:
		assert_true((nome + ".smoke.json") in leiame, "%s: roteiro listado na tabela do LEIAME.md" % nome)
