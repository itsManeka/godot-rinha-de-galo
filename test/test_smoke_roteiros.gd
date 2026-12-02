extends GutTest

# Validacao estatica dos roteiros de smoke (test/smoke/*.smoke.json): seed no path, chaves da ponte `PonteEstado`,
# operadores do runner, coordenadas dos cliques, ordem dos `expect` e orcamento de tempo da luta (empate de 60 s).
# Nao sobe export nem navegador; a rodada real e do game-smoke/game-bot.

const PASTA: String = "res://test/smoke/"
const ROTEIROS: Array[String] = ["rinha", "rei-dos-galos", "toque-luta"]
const OPERADORES: Array[String] = ["eq", "ne", "gt", "gte", "lt", "lte"]
const ACOES_RUNNER: Array[String] = [
	"down", "up", "press", "click", "tap", "hold", "drag", "touches", "wait", "shots", "expect", "reload", "blur", "hidden"
]

# Centro logico (320x180) dos `.tscn` x2 (viewport 640x360)
const CLIQUE_RINHA: Array[float] = [360.0, 162.0]
const CLIQUE_MESTRE: Array[float] = [508.0, 162.0]
const CLIQUE_BATALHAR: Array[float] = [558.0, 316.0]
const CLIQUE_LUTAR: Array[float] = [566.0, 316.0]

# 60 s do empate + 1,5 s do TimerTerminou
const ESPERA_EMPATE_MS: int = 65000
const TIMEOUT_EMPATE_MS: int = 70000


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


func _indices_expect(nome: String) -> Array[int]:
	var out: Array[int] = []
	var passos: Array = _passos(nome)
	for i in passos.size():
		var passo: Dictionary = passos[i]
		if passo.has("expect"):
			out.append(i)
	return out


# Valor literal de uma exigencia: o proprio valor ou o `eq` do objeto de comparacao (null se for outro operador)
func _literal(valor: Variant) -> Variant:
	if typeof(valor) == TYPE_DICTIONARY:
		var comparacao: Dictionary = valor
		return comparacao.get("eq", null)
	return valor


func _operador(valor: Variant, operador: String) -> Variant:
	if typeof(valor) == TYPE_DICTIONARY:
		var comparacao: Dictionary = valor
		return comparacao.get(operador, null)
	return null


func _exigencia(nome: String, indice: int) -> Dictionary:
	var passos: Array = _passos(nome)
	var passo: Dictionary = passos[indice]
	return passo["expect"]


# Indice do 1o expect cuja `fase` (literal) e `fase`; -1 se nao houver
func _indice_expect_fase(nome: String, fase: String) -> int:
	for i in _indices_expect(nome):
		if _literal(_exigencia(nome, i).get("fase", null)) == fase:
			return i
	return -1


# Indice do 1o `click` nas coordenadas dadas; -1 se nao houver
func _indice_click(nome: String, alvo: Array[float]) -> int:
	var passos: Array = _passos(nome)
	for i in passos.size():
		var passo: Dictionary = passos[i]
		if not passo.has("click"):
			continue
		var ponto: Array = passo["click"]
		if ponto.size() == 2 and float(ponto[0]) == alvo[0] and float(ponto[1]) == alvo[1]:
			return i
	return -1


func _indice_down(nome: String, tecla: String) -> int:
	var passos: Array = _passos(nome)
	for i in passos.size():
		var passo: Dictionary = passos[i]
		if passo.get("down", "") == tecla:
			return i
	return -1


# Problemas de um `expect`: chave fora da ponte, comparacao com mais de um operador ou operador desconhecido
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


func test_C26_cada_roteiro_existe_parseia_com_seed_e_viewport_640x360() -> void:
	for nome in ROTEIROS:
		var spec: Dictionary = _carregar(nome)
		assert_gt(spec.size(), 0, "%s: o roteiro deve existir e parsear como objeto JSON" % nome)
		var caminho: String = str(spec.get("path", ""))
		assert_true(caminho.begins_with("index.html?"), "%s: path e index.html com query" % nome)
		assert_true("seed=" in caminho, "%s: o path deve carregar seed=" % nome)
		assert_eq(spec.get("viewport", null), [640.0, 360.0], "%s: viewport 640x360" % nome)
		assert_gt(_passos(nome).size(), 0, "%s: tem passos" % nome)
		for passo: Dictionary in _passos(nome):
			var acoes: int = 0
			for acao in ACOES_RUNNER:
				if passo.has(acao):
					acoes += 1
			assert_eq(acoes, 1, "%s: cada passo declara exatamente uma acao do runner" % nome)


func test_C25_todo_expect_usa_chave_da_ponte_e_operador_valido() -> void:
	for nome in ROTEIROS:
		var indices: Array[int] = _indices_expect(nome)
		assert_gt(indices.size(), 0, "%s: tem ao menos um expect" % nome)
		for i in indices:
			var problemas: Array[String] = _problemas_expect(_exigencia(nome, i))
			assert_eq(problemas.size(), 0, "%s steps[%d]: %s" % [nome, i, str(problemas)])


func test_C25_validador_reprova_chave_fora_da_ponte_e_operador_invalido() -> void:
	assert_eq(_problemas_expect({"campeo": {"eq": -1}}).size(), 1, "chave campeo (fora da ponte) deve reprovar")
	assert_eq(_problemas_expect({"jogador.x": {"gt": 1}, "inimigo.y": 3}).size(), 0, "chaves com ponto da ponte passam")
	assert_eq(_problemas_expect({"fase": {"contem": "lu"}}).size(), 1, "operador fora de eq/ne/gt/gte/lt/lte reprova")
	assert_eq(_problemas_expect({"fase": {"eq": "luta", "ne": "menu"}}).size(), 1, "dois operadores reprovam")


func test_C27_cliques_dentro_do_viewport_e_no_centro_dos_botoes() -> void:
	var esperados: Dictionary = {
		"rinha": [CLIQUE_RINHA, CLIQUE_BATALHAR],
		"rei-dos-galos": [CLIQUE_MESTRE, CLIQUE_BATALHAR, CLIQUE_LUTAR],
		"toque-luta": [CLIQUE_RINHA, CLIQUE_BATALHAR],
	}
	for nome in ROTEIROS:
		var cliques: Array = []
		for passo: Dictionary in _passos(nome):
			if passo.has("click"):
				cliques.append(passo["click"])
		var alvos: Array = esperados[nome]
		assert_eq(cliques.size(), alvos.size(), "%s: numero de cliques" % nome)
		for k in mini(cliques.size(), alvos.size()):
			var ponto: Array = cliques[k]
			var alvo: Array = alvos[k]
			assert_true(float(ponto[0]) >= 0.0 and float(ponto[0]) < 640.0, "%s: clique %d com x fora do viewport" % [nome, k])
			assert_true(float(ponto[1]) >= 0.0 and float(ponto[1]) < 360.0, "%s: clique %d com y fora do viewport" % [nome, k])
			assert_eq(float(ponto[0]), float(alvo[0]), "%s: clique %d com x diferente do centro do botao" % [nome, k])
			assert_eq(float(ponto[1]), float(alvo[1]), "%s: clique %d com y diferente do centro do botao" % [nome, k])


func test_C28_cada_roteiro_termina_em_expect_de_fase_final() -> void:
	var rinha: Array[int] = _indices_expect("rinha")
	var exigencia_rinha: Dictionary = _exigencia("rinha", rinha[rinha.size() - 1])
	assert_eq(_literal(exigencia_rinha.get("fase", null)), "resultado", "rinha: o ultimo expect e fase resultado")
	var rei: Array[int] = _indices_expect("rei-dos-galos")
	var exigencia_rei: Dictionary = _exigencia("rei-dos-galos", rei[rei.size() - 1])
	assert_eq(_literal(exigencia_rei.get("fase", null)), "luta", "rei: o ultimo expect e fase luta")
	assert_eq(_literal(exigencia_rei.get("tipo_luta", null)), "rei", "rei: o ultimo expect e tipo_luta rei")


func test_C229_prova_3d_so_tem_passos_suportados_e_expect_de_chave_publicada() -> void:
	# O roteiro mora em prova/smoke/ (fora de test/smoke/, que o smoke automatico joga sobre o preset `Web`)
	var nome: String = "prova-3d"
	var spec: Dictionary = {}
	var arquivo := FileAccess.open("res://prova/smoke/prova-3d.smoke.json", FileAccess.READ)
	if arquivo != null:
		var parsed: Variant = JSON.parse_string(arquivo.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			spec = parsed
	assert_gt(spec.size(), 0, "prova-3d: o roteiro deve existir e parsear como objeto JSON")
	assert_eq(str(spec.get("path", "")), "index.html", "prova-3d: path e index.html (a feature tag escolhe a cena)")
	var passos: Array = spec.get("steps", [])
	assert_gt(passos.size(), 0, "prova-3d: tem passos")
	var toques: int = 0
	var com_fps: int = 0
	for i in passos.size():
		var passo: Dictionary = passos[i]
		var acoes: int = 0
		for acao in ACOES_RUNNER:
			if passo.has(acao):
				acoes += 1
		assert_eq(acoes, 1, "prova-3d steps[%d]: exatamente uma acao do runner" % i)
		assert_false(passo.has("click") or passo.has("down") or passo.has("press"), "prova-3d steps[%d]: so toque, sem mouse nem tecla" % i)
		if passo.has("tap"):
			toques += 1
		if passo.has("expect"):
			var exigencia: Dictionary = passo["expect"]
			assert_eq(_problemas_expect(exigencia).size(), 0, "prova-3d steps[%d]: %s" % [i, str(_problemas_expect(exigencia))])
			assert_gt(i, 0, "prova-3d: o expect nao pode ser o 1o passo")
			if i > 0:
				assert_true((passos[i - 1] as Dictionary).has("wait"), "prova-3d steps[%d]: wait imediatamente antes do expect" % i)
			if exigencia.has("fps.atual"):
				com_fps += 1
				assert_eq(_operador(exigencia["fps.atual"], "gt"), 0.0, "prova-3d steps[%d]: fps.atual com gt 0" % i)
	var com_fase_prova: int = 0
	for passo: Dictionary in passos:
		if passo.has("expect") and _literal((passo["expect"] as Dictionary).get("fase", null)) == "prova":
			com_fase_prova += 1
	assert_gte(com_fase_prova, 1, "prova-3d: ha expect fase prova")
	assert_eq(toques, 4, "prova-3d: 4 toques percorrem os 5 modos")
	assert_eq(com_fps, 5, "prova-3d: um expect de fps.atual por modo")
	assert_eq(_problemas_expect({"fps.fora": {"gt": 0}}).size(), 1, "chave fora de CHAVES_PUBLICADAS reprova")


func test_C136_loja_valida_passos_expect_de_dinheiro_e_esta_no_leiame() -> void:
	var nome: String = "loja"
	var spec: Dictionary = _carregar(nome)
	assert_gt(spec.size(), 0, "loja: o roteiro deve existir e parsear como objeto JSON")
	assert_true("seed=" in str(spec.get("path", "")), "loja: o path deve carregar seed=")
	assert_eq(spec.get("viewport", null), [640.0, 360.0], "loja: viewport 640x360")
	var passos: Array = _passos(nome)
	assert_gt(passos.size(), 0, "loja: tem passos")
	for passo: Dictionary in passos:
		var acoes: int = 0
		for acao in ACOES_RUNNER:
			if passo.has(acao):
				acoes += 1
		assert_eq(acoes, 1, "loja: cada passo declara exatamente uma acao do runner")
	var com_dinheiro: int = 0
	for i in _indices_expect(nome):
		assert_eq(_problemas_expect(_exigencia(nome, i)).size(), 0, "loja steps[%d]: chave da ponte e operador validos" % i)
		assert_gt(i, 0, "loja: o expect nao pode ser o 1o passo")
		if i > 0:
			assert_true((passos[i - 1] as Dictionary).has("wait"), "loja steps[%d]: wait imediatamente antes do expect" % i)
		var exigencia: Dictionary = _exigencia(nome, i)
		if _literal(exigencia.get("fase", null)) == "loja" and exigencia.has("dinheiro"):
			com_dinheiro += 1
	assert_gte(com_dinheiro, 1, "loja: ha expect de fase loja com dinheiro")
	var i_loja: int = _indice_expect_fase(nome, "loja")
	assert_gte(i_loja, 0, "loja: ha expect fase loja")
	assert_eq(_operador(_exigencia(nome, i_loja).get("dinheiro", null), "eq"), 160.0, "loja: dinheiro eq 160 ao abrir")
	var leiame: String = FileAccess.get_file_as_string(PASTA + "LEIAME.md")
	assert_true("loja.smoke.json" in leiame, "loja: o roteiro esta listado no LEIAME.md")


func test_C29_rinha_afirma_dinheiro_160_na_selecao_antes_de_batalhar() -> void:
	var i_selecao: int = _indice_expect_fase("rinha", "selecao")
	assert_gte(i_selecao, 0, "rinha: ha expect fase selecao")
	var i_batalhar: int = _indice_click("rinha", CLIQUE_BATALHAR)
	assert_gte(i_batalhar, 0, "rinha: ha clique em Batalhar")
	assert_lt(i_selecao, i_batalhar, "rinha: expect da selecao antes do clique em Batalhar (depois o saldo e 140)")
	var dinheiro: Variant = _exigencia("rinha", i_selecao).get("dinheiro", null)
	assert_eq(typeof(dinheiro), TYPE_DICTIONARY, "rinha: dinheiro e comparacao")
	assert_eq(_operador(dinheiro, "eq"), 160.0, "rinha: dinheiro eq 160 (saldo inicial de Dados.gd)")
	assert_eq(_literal(_exigencia("rinha", i_selecao).get("tipo_luta", null)), "rinha", "rinha: selecao com tipo_luta rinha")


func test_C30_rei_campeao_menos_1_na_selecao_e_0_wendel_no_rei() -> void:
	var nome: String = "rei-dos-galos"
	var i_selecao: int = _indice_expect_fase(nome, "selecao")
	var i_rei: int = _indice_expect_fase(nome, "rei")
	var i_batalhar: int = _indice_click(nome, CLIQUE_BATALHAR)
	assert_gte(i_selecao, 0, "rei: ha expect fase selecao")
	assert_gte(i_rei, 0, "rei: ha expect fase rei")
	assert_gte(i_batalhar, 0, "rei: ha clique em Batalhar")
	assert_lt(i_selecao, i_batalhar, "rei: campeao -1 so antes de Batalhar")
	assert_gt(i_rei, i_batalhar, "rei: campeao 0 so depois de Batalhar")
	assert_eq(_literal(_exigencia(nome, i_selecao).get("tipo_luta", null)), "rei", "rei: selecao com tipo_luta rei")
	assert_eq(_operador(_exigencia(nome, i_selecao).get("campeao", null), "eq"), -1.0, "rei: selecao com campeao eq -1")
	assert_eq(_operador(_exigencia(nome, i_rei).get("campeao", null), "eq"), 0.0, "rei: fase rei com campeao eq 0")
	assert_eq(_literal(_exigencia(nome, i_rei).get("campeao_nome", null)), "Wendel", "rei: fase rei com campeao_nome Wendel")


func test_C31_janela_de_60s_do_empate_wait_e_timeout_cobrem_a_luta() -> void:
	var i_resultado: int = _indice_expect_fase("rinha", "resultado")
	assert_gt(i_resultado, 0, "rinha: ha expect fase resultado")
	var passos: Array = _passos("rinha")
	var anterior: Dictionary = passos[i_resultado - 1]
	assert_gte(int(anterior.get("wait", 0)), ESPERA_EMPATE_MS, "rinha: wait antes do resultado cobre os 60 s do empate")
	var passo: Dictionary = passos[i_resultado]
	assert_gte(int(passo.get("timeout_ms", 0)), TIMEOUT_EMPATE_MS, "rinha: timeout_ms do resultado cobre 60 s + 1,5 s")


func test_C32_expect_tem_wait_antes_e_down_up_pareados() -> void:
	for nome in ROTEIROS:
		var passos: Array = _passos(nome)
		for i in _indices_expect(nome):
			assert_gt(i, 0, "%s: o expect nao pode ser o 1o passo" % nome)
			if i > 0:
				var anterior: Dictionary = passos[i - 1]
				assert_true(anterior.has("wait"), "%s steps[%d]: wait imediatamente antes do expect" % [nome, i])
		var abertas: Dictionary = {}
		for passo: Dictionary in passos:
			if passo.has("down"):
				assert_false(abertas.has(passo["down"]), "%s: down duplicado sem up: %s" % [nome, str(passo["down"])])
				abertas[passo["down"]] = true
			if passo.has("up"):
				assert_true(abertas.has(passo["up"]), "%s: up sem down: %s" % [nome, str(passo["up"])])
				abertas.erase(passo["up"])
		assert_eq(abertas.size(), 0, "%s: tecla ainda segurada no fim: %s" % [nome, str(abertas.keys())])


func test_C33_prints_de_luta_e_resultado_tem_prefixo_e_nomes_sem_colisao() -> void:
	var vistos: Dictionary = {}
	var leiame: String = ""
	var arquivo := FileAccess.open(PASTA + "LEIAME.md", FileAccess.READ)
	assert_not_null(arquivo, "LEIAME.md existe")
	if arquivo != null:
		leiame = arquivo.get_as_text()
	assert_true("esperado diferir" in leiame.to_lower() or "se espera diferir" in leiame.to_lower(), "LEIAME traz a lista de prints que diferem")
	for nome in ROTEIROS:
		var fase_atual: String = ""
		for passo: Dictionary in _passos(nome):
			if passo.has("expect"):
				var fase: Variant = _literal((passo["expect"] as Dictionary).get("fase", null))
				if typeof(fase) == TYPE_STRING:
					fase_atual = fase
			if not passo.has("shots"):
				continue
			var print_nome: String = str(passo.get("name", ""))
			assert_ne(print_nome, "", "%s: todo print tem name" % nome)
			assert_false(vistos.has(print_nome), "%s: nome de print repetido: %s" % [nome, print_nome])
			vistos[print_nome] = true
			if fase_atual == "luta" or fase_atual == "resultado":
				assert_true(print_nome.begins_with(fase_atual + "-"), "%s: print de %s sem prefixo %s-: %s" % [nome, fase_atual, fase_atual, print_nome])
				assert_true(print_nome in leiame, "%s: print %s fora da lista 'esperado diferir' do LEIAME" % [nome, print_nome])
			else:
				assert_false(print_nome.begins_with("luta-") or print_nome.begins_with("resultado-"), "%s: prefixo de luta/resultado fora da fase: %s" % [nome, print_nome])


func test_C34_rinha_afirma_ataque_depois_de_space_e_movimento_depois_da_seta() -> void:
	var nome: String = "rinha"
	var i_space: int = _indice_down(nome, "Space")
	var i_seta: int = _indice_down(nome, "ArrowRight")
	assert_gte(i_space, 0, "rinha: segura Space")
	assert_gte(i_seta, 0, "rinha: segura a seta")
	var i_ataque: int = -1
	var i_movimento: int = -1
	for i in _indices_expect(nome):
		var exigencia: Dictionary = _exigencia(nome, i)
		if i_ataque < 0 and i > i_space and _operador(exigencia.get("jogador.ataques", null), "gte") == 1.0:
			i_ataque = i
		if i_movimento < 0 and i > i_seta and (exigencia.has("jogador.x") or exigencia.has("jogador.y")):
			i_movimento = i
	assert_gt(i_ataque, i_space, "rinha: expect jogador.ataques gte 1 depois do Space")
	assert_gt(i_movimento, i_seta, "rinha: expect de jogador.x/jogador.y depois da seta")
	# Reforco do 1o golpe: ao menos 2 down Space antes do 1o expect gte 1
	var golpes_antes: int = 0
	for i in i_ataque:
		if (_passos(nome)[i] as Dictionary).get("down", "") == "Space":
			golpes_antes += 1
	assert_gte(golpes_antes, 2, "rinha: 1o golpe repetido (>= 2 down Space antes do 1o expect gte 1)")


# C251: o 1o golpe e repetido antes do 1o expect de ataques, os gte seguintes sao monotonicos e a soma dos wait do
# trecho de golpes tem teto explicito (6 x (150 + 380) = 3180 ms; teto 3500 ms)
func test_C251_primeiro_golpe_repetido_gte_monotonico_e_teto_de_wait() -> void:
	var nome: String = "rinha"
	var passos: Array = _passos(nome)
	var i_inicio: int = _indice_down(nome, "Space")
	var i_fim: int = _indice_down(nome, "ArrowRight")
	assert_gte(i_inicio, 0, "rinha: ha golpe (down Space)")
	assert_gt(i_fim, i_inicio, "rinha: a seta vem depois dos golpes")
	var soma_wait: int = 0
	var golpes: int = 0
	var golpes_antes_do_1o_expect: int = -1
	var ultimo_gte: float = 0.0
	for i in range(i_inicio, i_fim):
		var passo: Dictionary = passos[i]
		if passo.has("wait"):
			var espera: int = int(passo["wait"])
			assert_ne(espera, 400, "C251: nenhum wait fixo de 400 ms entre golpes (steps[%d])" % i)
			soma_wait += espera
		if passo.get("down", "") == "Space":
			golpes += 1
		if passo.has("expect") and (passo["expect"] as Dictionary).has("jogador.ataques"):
			var gte: Variant = _operador((passo["expect"] as Dictionary)["jogador.ataques"], "gte")
			assert_not_null(gte, "C251 steps[%d]: expect de ataques usa gte" % i)
			if gte != null:
				if golpes_antes_do_1o_expect < 0:
					golpes_antes_do_1o_expect = golpes
					assert_eq(float(gte), 1.0, "C251: o 1o expect de ataques e gte 1")
				assert_gt(float(gte), ultimo_gte - 0.5, "C251 steps[%d]: gte monotonico (nao decresce)" % i)
				ultimo_gte = maxf(ultimo_gte, float(gte))
	assert_gte(golpes_antes_do_1o_expect, 2, "C251: >= 2 down Space antes do 1o expect jogador.ataques gte 1")
	assert_true(soma_wait <= 3500, "C251: soma dos wait dos golpes (%d ms) nao passa de 3500 ms" % soma_wait)
	assert_gte(ultimo_gte, 5.0, "C251: a rajada termina afirmando gte 5")


# C254: o roteiro de toque usa viewport 640x360 e `?seed=42` exatos, entra na luta pelos centros de CLIQUE_*
func test_C254_toque_luta_viewport_seed_42_e_cliques_pelos_centros() -> void:
	var nome: String = "toque-luta"
	var spec: Dictionary = _carregar(nome)
	assert_true(ROTEIROS.has(nome), "C254: toque-luta esta em ROTEIROS")
	assert_eq(spec.get("viewport", null), [640.0, 360.0], "C254: viewport exatamente 640x360")
	assert_eq(str(spec.get("path", "")), "index.html?seed=42", "C254: path exatamente index.html?seed=42")
	assert_gte(_indice_click(nome, CLIQUE_RINHA), 0, "C254: clica no centro de Rinha")
	assert_gt(_indice_click(nome, CLIQUE_BATALHAR), _indice_click(nome, CLIQUE_RINHA), "C254: Batalhar depois de Rinha")
	assert_gte(_indice_expect_fase(nome, "luta"), 0, "C254: ha expect fase luta")
	assert_true("toque-luta.smoke.json" in FileAccess.get_file_as_string(PASTA + "LEIAME.md"), "C254: roteiro listado no LEIAME")


# C255: na luta so ha `touches` (stick e ataque ao mesmo tempo), sem tecla nem mouse, e expect de movimento e ataque
func test_C255_toque_luta_usa_so_touches_com_stick_e_ataque_simultaneos() -> void:
	var nome: String = "toque-luta"
	var passos: Array = _passos(nome)
	var i_luta: int = _indice_expect_fase(nome, "luta")
	assert_gte(i_luta, 0, "C255: ha expect fase luta")
	var i_toque: int = -1
	for i in range(maxi(i_luta, 0) + 1, passos.size()):
		var passo: Dictionary = passos[i]
		assert_false(passo.has("down") or passo.has("up") or passo.has("press") or passo.has("click"), "C255 steps[%d]: na luta so touches, sem tecla nem click" % i)
		if i_toque < 0 and passo.has("touches"):
			i_toque = i
	assert_gt(i_toque, i_luta, "C255: ha passo touches depois da fase luta")
	var dedos: Array = (passos[i_toque] as Dictionary)["touches"]
	var stick: Dictionary = dedos[0]
	assert_true(stick.has("from") and stick.has("to") and stick.has("ms"), "C255: dedo do stick com from, to e ms")
	var de: Array = stick["from"]
	var para: Array = stick["to"]
	assert_gt(float(para[0]), float(de[0]), "C255: arraste do stick para a direita")
	var ataques_sobrepostos: int = 0
	for k in range(1, dedos.size()):
		var dedo: Dictionary = dedos[k]
		var inicio: float = float(dedo.get("at", 0))
		if inicio >= float(stick.get("at", 0)) and inicio + float(dedo["ms"]) <= float(stick["ms"]) + float(stick.get("at", 0)):
			ataques_sobrepostos += 1
	assert_gte(ataques_sobrepostos, 1, "C255: ao menos um dedo de ataque durante o arraste do stick")
	var i_expect: int = -1
	for i in range(i_toque + 1, passos.size()):
		if (passos[i] as Dictionary).has("expect"):
			i_expect = i
			break
	assert_gt(i_expect, i_toque, "C255: expect depois do touches")
	assert_true((passos[i_expect - 1] as Dictionary).has("wait"), "C255: wait antes do expect")
	var exigencia: Dictionary = _exigencia(nome, i_expect)
	assert_not_null(_operador(exigencia.get("jogador.x", null), "gt"), "C255: expect de jogador.x na direcao do arraste (gt)")
	assert_eq(_operador(exigencia.get("jogador.ataques", null), "gte"), 1.0, "C255: expect jogador.ataques gte 1")


# C252: o wait do empate (65000) e o timeout_ms do resultado (70000) seguem exatos no roteiro
func test_C252_empate_wait_65000_e_timeout_70000_exatos() -> void:
	var i_resultado: int = _indice_expect_fase("rinha", "resultado")
	assert_gt(i_resultado, 0, "rinha: ha expect fase resultado")
	var passos: Array = _passos("rinha")
	var anterior: Dictionary = passos[i_resultado - 1]
	assert_eq(int(anterior.get("wait", 0)), ESPERA_EMPATE_MS, "C252: wait do empate exatamente 65000 ms")
	assert_eq(int((passos[i_resultado] as Dictionary).get("timeout_ms", 0)), TIMEOUT_EMPATE_MS, "C252: timeout_ms do resultado exatamente 70000")
