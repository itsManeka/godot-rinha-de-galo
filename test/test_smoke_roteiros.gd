extends GutTest

# Validacao estatica dos roteiros de smoke (test/smoke/*.smoke.json): seed no path, chaves e fases da ponte
# `PonteEstado`, operadores do runner, coordenadas dos toques (`tap`; menu nunca usa `click`), ordem dos `expect` e
# orcamento de tempo da luta (empate de 60 s). Nao sobe export nem navegador; a rodada real e do game-smoke/game-bot.

const PASTA: String = "res://test/smoke/"
const ROTEIROS: Array[String] = ["rinha", "rei-dos-galos", "toque-luta", "loja", "aviario"]
const OPERADORES: Array[String] = ["eq", "ne", "gt", "gte", "lt", "lte"]
const ACOES_RUNNER: Array[String] = [
	"down", "up", "press", "click", "tap", "hold", "drag", "touches", "wait", "shots", "expect", "reload", "blur", "hidden"
]

# Quadro 480x270 (ADR 0011), viewport do roteiro 960x540 (fator 2). As cenas legadas (320x180) ficam centralizadas no
# quadro, deslocadas de (80,45) logicos = (160,90) no viewport: cada TAP_* e o centro do no alvo (coordenada de antes
# do quadro novo + (160,90)); o C482 mede cada um em `get_global_rect()` da cena. MenuIniciar (f852 T5): ocupa o quadro
# sem deslocamento; fileira de botoes de modo 88x69 (granja fechada) em x 52/148/244/340, y 170, centro logico
# x 96/192/288/384, y 204,5, x2 = TAP_RINHA/MESTRE/AVIARIO/LOJA;
# SelecionarGalo/Aviario/ReiDosGalos `Voltar` e `Batalhar`/`Lutar`; `Racao` da Loja: 3a linha da lista, visivel sem
# rolar, depois da animacao de entrada. Stick, ataque e pausa NAO deslocam: ficam nas bordas do quadro (C456).
const TAP_AVIARIO: Array[float] = [576.0, 409.0]
const TAP_LOJA: Array[float] = [768.0, 409.0]
const TAP_RINHA: Array[float] = [192.0, 409.0]
const TAP_MESTRE: Array[float] = [384.0, 409.0]
const TAP_BATALHAR: Array[float] = [816.0, 472.0]
const TAP_LUTAR: Array[float] = [816.0, 484.0]
# Banca (M3): a Racao na prateleira (64x88, 2a fileira, 4a coluna) e o Comprar da ficha, x2 do centro
const TAP_RACAO: Array[float] = [860.0, 310.0]
const TAP_COMPRAR: Array[float] = [644.0, 358.0]
const NO_RACAO: String = "ItemList/Racao"
const NO_COMPRAR: String = "Comprar"
# Selecao/Aviario no quadro novo (f853 T3): Voltar (24,214,72x44) e Batalhar cta (360,214,96x44), sem deslocamento: x2 do centro
const TAP_VOLTAR: Array[float] = [120.0, 472.0]
# Rei dos Galos no quadro novo (f854 T7; f857 T8 corr. 2): Voltar (24,220,72x44) e Lutar cta (360,220,96x44), descidos 6 px
# so no Rei para dar respiro a placa (base 214). Y = 2 x centro (242). A Selecao segue em y 214 (TAP_VOLTAR/TAP_BATALHAR).
const TAP_VOLTAR_REI: Array[float] = [120.0, 484.0]
# Pausa da luta: centro de regiao_pausa() na borda direita do quadro; Retomar do overlay: centrado no quadro, no
# conteudo centralizado (y = PAUSA_BOTAO_Y + deslocamento vertical)
const TAP_PAUSA: Array[float] = [906.0, 130.0]
const TAP_RETOMAR: Array[float] = [480.0, 242.0]
# Caminho novo (f-menu-campanha): o menu so tem "Novo jogo"/"Continuar" (Campanha, retangulo 56,118,230x46 do quadro) e
# "Configuracoes" (56,172,230x38); os modos antigos moram na Cidade do mapa (botao 8,30,84x34; destinos da painel
# 14,70/102/134 de 120x30) e na granja (Poleiro, Banca e chocadeira). Centros x2 dos retangulos do script
const TAP_MENU_CAMPANHA: Array[float] = [342.0, 282.0]
const TAP_MENU_CONFIGURACOES: Array[float] = [342.0, 382.0]
const TAP_CIDADE: Array[float] = [100.0, 94.0]
const TAP_CIDADE_LOJA: Array[float] = [148.0, 170.0]
const TAP_CIDADE_LUTA_DE_RUA: Array[float] = [148.0, 234.0]
const TAP_CIDADE_FLIPERAMA: Array[float] = [148.0, 298.0]
# Granja: Poleiro (alvo da construcao no quintal, medido na cena) e o "Ver galos" do painel dele (painel em x 236, y 45,
# botao 10,110,216x36 dentro dele); chocadeira e Recolher medidos na cena
const TAP_ALVO_POLEIRO: Array[float] = [308.0, 209.0]
const TAP_VER_GALOS: Array[float] = [708.0, 346.0]
const TAP_ALVO_CHOCADEIRA: Array[float] = [480.0, 345.0]
const TAP_RECOLHER: Array[float] = [708.0, 424.0]
# Notificacao do tigrinho: DOBRAR! (30,210,130x40) e Recusar (300,206,150x46), x2
const TAP_DOBRAR: Array[float] = [190.0, 460.0]
const TAP_RECUSAR: Array[float] = [750.0, 458.0]
# Stick (centro) e ataque (centro) do `toque-luta`, nas bordas do quadro
const TOQUE_STICK: Array[float] = [88.0, 452.0]
const TOQUE_ATAQUE: Array[float] = [880.0, 460.0]
# Viewport do roteiro de paisagem e de retrato
const VIEWPORT_PAISAGEM: Array[float] = [960.0, 540.0]
const VIEWPORT_RETRATO: Array[float] = [360.0, 640.0]
# Deslocamento do conteudo legado (320x180) no quadro 480x270, em px do viewport (fator 2)
const DESLOCAMENTO_LEGADO: Vector2 = Vector2(160.0, 90.0)

# Botoes de modo do menu inicial na yaml aprovada (esteira-sprites/jogos/rinha-de-galo/telas/menu_inicial.yaml:16-22),
# em px logicos do quadro 480x270: x de cada modo, y 170, 88x69. Literais do layout, nunca lidos da cena (C2229/C2230)
const YAML_MODOS_X: Dictionary = {"aviario": 244.0, "loja": 340.0, "rinha": 52.0, "mestre": 148.0}
const YAML_MODOS_Y: float = 170.0
const YAML_MODOS_TAMANHO: Vector2 = Vector2(88.0, 69.0)
# Retrato 360x640 (variante A): escala x 0,75, escala y 640/853, quadro seguro com origem y logico 291 (LEIAME.md,
# `test_smoke_roteiros_tela.gd`): tela = (x * 0,75, (y + 291) * 640 / 853)
const ESCALA_RETRATO_X: float = 0.75
const ESCALA_RETRATO_Y: float = 640.0 / 853.0
const SEGURO_RETRATO_Y: float = 291.0
# Alvos de toque que nao sao modo do menu (px logicos do quadro), para separar os `tap` de modo dos demais
const LOGICOS_NAO_MODO: Array[Vector2] = [
	Vector2(408.0, 236.0), Vector2(60.0, 236.0), Vector2(328.0, 138.0), Vector2(453.0, 65.0), Vector2(240.0, 121.0),
	# f857 T8 (corr. 2): Voltar/Lutar do Rei (y 220-264, centro 242)
	Vector2(60.0, 242.0), Vector2(408.0, 242.0)
]

const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
const CENA_OPCOES: String = "res://menus/Opcoes.tscn"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_LOJA: String = "res://menus/Loja.tscn"
const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const ESCALA_ROTEIRO: float = 2.0
# Tolerancia do centro medido x o tap, em px do viewport do roteiro (960x540)
const TOLERANCIA_TAP: float = 1.0

# Roteiros de entrada direta (`?tela=<alvo>`): roteiro -> [alvo de TelaDebug, fase da ponte]
const ROTEIROS_TELA_DIRETA: Dictionary = {
	"tela-campanha_sarjeta": ["campanha_sarjeta", "campanha"],
	"tela-campanha_mapa": ["campanha_mapa", "campanha"],
	"tela-granja_chocando": ["granja_chocando", "granja"],
	"tela-granja_pronta": ["granja_pronta", "granja"],
	"tela-notificacao": ["notificacao", "dialogo"],
	"tela-luta_campanha_sarjeta_rei": ["luta_campanha_sarjeta_rei", "luta"],
	"tela-luta_campanha_granja_lenora": ["luta_campanha_granja_lenora", "luta"],
	"tela-hud-ko": ["hud_ko", "luta"],
	"tela-rei-laerte": ["rei_laerte", "rei"],
	"tela-rei-maneka": ["rei_maneka", "rei"],
	"tela-rei-viniboy": ["rei_viniboy", "rei"],
	"tela-rei-wilk": ["rei_wilk", "rei"],
	"tela-selecao-galos": ["selecao_3", "selecao"],
	"tela-aviario-galos": ["aviario_3", "aviario"],
	"tela-selecao-descricao-longa": ["selecao_3", "selecao"],
}

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0
var _insets: Dictionary = {}

# 60 s do empate + 1,5 s do TimerTerminou
const ESPERA_EMPATE_MS: int = 65000
const TIMEOUT_EMPATE_MS: int = 70000


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	_insets = GameState.safe_insets
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.reseta_campeao()


func after_each() -> void:
	get_tree().paused = false
	for acao: String in ControlesToque.ACOES_JOGO + ControlesToque.ACOES_PRIVADAS:
		# As privadas (toque_*) so existem no InputMap depois que um ControlesToque as registra; sem ele, soltar da ERROR
		if InputMap.has_action(acao):
			Input.action_release(acao)
	ControlesToque.esquecer_toque_real()
	GameState.safe_insets = _insets
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro


# Retangulo do no alvo no viewport do roteiro (coordenadas globais do quadro x2, com a cena legada ja centralizada e
# sem o deslocamento da animacao de entrada)
func _rect_do_no(caminho: String, no_caminho: String, modo_rei: bool = false) -> Rect2:
	if modo_rei:
		Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
		Global.proximo_campeao()
	var cena: PackedScene = load(caminho) as PackedScene
	var raiz: Control = cena.instantiate() as Control
	add_child_autofree(raiz)
	# O Comprar so existe com a ficha da Racao aberta
	if no_caminho == NO_COMPRAR:
		raiz.call("abrir_ficha", "racao")
	# Mesma espera do roteiro entre o toque e o `expect` (1500 ms): animacoes de entrada ja assentaram
	await wait_seconds(1.5)
	var no: Control = raiz.get_node_or_null(no_caminho) as Control
	if no_caminho == NO_COMPRAR:
		no = raiz.find_child(NO_COMPRAR, true, false) as Control
	if no == null:
		return Rect2()
	var global: Rect2 = no.get_global_rect()
	return Rect2(global.position * ESCALA_ROTEIRO, global.size * ESCALA_ROTEIRO)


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


# Indice do 1o `tap` nas coordenadas dadas; -1 se nao houver
func _indice_tap(nome: String, alvo: Array[float]) -> int:
	var passos: Array = _passos(nome)
	for i in passos.size():
		var passo: Dictionary = passos[i]
		if not passo.has("tap"):
			continue
		var ponto: Array = passo["tap"]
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


# Problemas da `fase` de um `expect`: so vale fase de `PonteEstado.FASES` (comparacao `eq` ou valor literal)
func _problemas_fase(exigencia: Dictionary) -> Array[String]:
	var ruins: Array[String] = []
	if not exigencia.has("fase"):
		return ruins
	var valor: Variant = exigencia["fase"]
	if typeof(valor) == TYPE_DICTIONARY and not (valor as Dictionary).has("eq"):
		return ruins
	var fase: Variant = _literal(valor)
	if typeof(fase) != TYPE_STRING or not PonteEstado.FASES.has(str(fase)):
		ruins.append("fase fora de PonteEstado.FASES: %s" % str(fase))
	return ruins


# Problemas dos passos: `click` (menu so recebe `tap`) e `expect` sem `wait` imediatamente antes
func _problemas_passos(passos: Array) -> Array[String]:
	var ruins: Array[String] = []
	for i in passos.size():
		var passo: Dictionary = passos[i]
		if passo.has("click"):
			ruins.append("steps[%d]: click em menu (so tap)" % i)
		if passo.has("expect") and (i == 0 or not (passos[i - 1] as Dictionary).has("wait")):
			ruins.append("steps[%d]: expect de transicao sem wait antes" % i)
	return ruins


func test_C26_cada_roteiro_existe_parseia_com_seed_e_viewport_960x540() -> void:
	for nome in ROTEIROS:
		var spec: Dictionary = _carregar(nome)
		assert_gt(spec.size(), 0, "%s: o roteiro deve existir e parsear como objeto JSON" % nome)
		var caminho: String = str(spec.get("path", ""))
		assert_true(caminho.begins_with("index.html?"), "%s: path e index.html com query" % nome)
		assert_true("seed=" in caminho, "%s: o path deve carregar seed=" % nome)
		assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "%s: viewport 960x540" % nome)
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
		"rinha": [TAP_CIDADE, TAP_CIDADE_LUTA_DE_RUA, TAP_BATALHAR],
		"rei-dos-galos": [TAP_CIDADE, TAP_CIDADE_FLIPERAMA, TAP_BATALHAR, TAP_LUTAR],
		"toque-luta": [TAP_CIDADE, TAP_CIDADE_LUTA_DE_RUA, TAP_BATALHAR, TAP_PAUSA, TAP_RETOMAR],
		"loja": [TAP_CIDADE, TAP_CIDADE_LOJA, TAP_RACAO, TAP_COMPRAR],
		"aviario": [TAP_ALVO_POLEIRO, TAP_VER_GALOS, TAP_VOLTAR],
	}
	for nome in ROTEIROS:
		var toques: Array = []
		for passo: Dictionary in _passos(nome):
			if passo.has("tap"):
				toques.append(passo["tap"])
		var alvos: Array = esperados[nome]
		assert_eq(toques.size(), alvos.size(), "%s: numero de toques" % nome)
		for k in mini(toques.size(), alvos.size()):
			var ponto: Array = toques[k]
			var alvo: Array = alvos[k]
			assert_true(float(ponto[0]) >= 0.0 and float(ponto[0]) < VIEWPORT_PAISAGEM[0],"%s: toque %d com x fora do viewport" % [nome, k])
			assert_true(float(ponto[1]) >= 0.0 and float(ponto[1]) < VIEWPORT_PAISAGEM[1],"%s: toque %d com y fora do viewport" % [nome, k])
			assert_eq(float(ponto[0]), float(alvo[0]), "%s: toque %d com x diferente do centro do botao" % [nome, k])
			assert_eq(float(ponto[1]), float(alvo[1]), "%s: toque %d com y diferente do centro do botao" % [nome, k])


func test_C28_cada_roteiro_termina_em_expect_de_fase_final() -> void:
	var rinha: Array[int] = _indices_expect("rinha")
	var exigencia_rinha: Dictionary = _exigencia("rinha", rinha[rinha.size() - 1])
	assert_eq(_literal(exigencia_rinha.get("fase", null)), "resultado", "rinha: o ultimo expect e fase resultado")
	var rei: Array[int] = _indices_expect("rei-dos-galos")
	var exigencia_rei: Dictionary = _exigencia("rei-dos-galos", rei[rei.size() - 1])
	assert_eq(_literal(exigencia_rei.get("fase", null)), "luta", "rei: o ultimo expect e fase luta")
	assert_eq(_literal(exigencia_rei.get("tipo_luta", null)), "rei", "rei: o ultimo expect e tipo_luta rei")


func test_C136_loja_valida_passos_expect_de_dinheiro_e_esta_no_leiame() -> void:
	var nome: String = "loja"
	var spec: Dictionary = _carregar(nome)
	assert_gt(spec.size(), 0, "loja: o roteiro deve existir e parsear como objeto JSON")
	assert_true("seed=" in str(spec.get("path", "")), "loja: o path deve carregar seed=")
	assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "loja: viewport 960x540")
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
	var indices: Array[int] = _indices_expect(nome)
	var i_final: int = indices[indices.size() - 1]
	assert_gt(i_final, i_loja, "loja: o ultimo expect vem depois do expect de abertura")
	assert_eq(_operador(_exigencia(nome, i_final).get("dinheiro", null), "eq"), 60.0, "loja: dinheiro eq 60 depois da compra da Racao")
	assert_gt(_indice_tap(nome, TAP_RACAO), i_loja, "loja: toque na Racao depois de abrir a Loja")
	assert_gt(_indice_tap(nome, TAP_COMPRAR), _indice_tap(nome, TAP_RACAO), "loja: o Comprar vem depois de abrir a ficha")
	assert_lt(_indice_tap(nome, TAP_COMPRAR), i_final, "loja: toque no Comprar antes do expect de 60")
	var leiame: String = FileAccess.get_file_as_string(PASTA + "LEIAME.md")
	assert_true("loja.smoke.json" in leiame, "loja: o roteiro esta listado no LEIAME.md")


func test_C29_rinha_afirma_dinheiro_160_na_selecao_antes_de_batalhar() -> void:
	var i_selecao: int = _indice_expect_fase("rinha", "selecao")
	assert_gte(i_selecao, 0, "rinha: ha expect fase selecao")
	var i_batalhar: int = _indice_tap("rinha", TAP_BATALHAR)
	assert_gte(i_batalhar, 0, "rinha: ha toque em Batalhar")
	assert_lt(i_selecao, i_batalhar, "rinha: expect da selecao antes do toque em Batalhar (depois o saldo e 140)")
	var dinheiro: Variant = _exigencia("rinha", i_selecao).get("dinheiro", null)
	assert_eq(typeof(dinheiro), TYPE_DICTIONARY, "rinha: dinheiro e comparacao")
	assert_eq(_operador(dinheiro, "eq"), 160.0, "rinha: dinheiro eq 160 (saldo inicial de Dados.gd)")
	assert_eq(_literal(_exigencia("rinha", i_selecao).get("tipo_luta", null)), "rinha", "rinha: selecao com tipo_luta rinha")


func test_C30_rei_campeao_menos_1_na_selecao_e_0_wendel_no_rei() -> void:
	var nome: String = "rei-dos-galos"
	var i_selecao: int = _indice_expect_fase(nome, "selecao")
	var i_rei: int = _indice_expect_fase(nome, "rei")
	var i_batalhar: int = _indice_tap(nome, TAP_BATALHAR)
	assert_gte(i_selecao, 0, "rei: ha expect fase selecao")
	assert_gte(i_rei, 0, "rei: ha expect fase rei")
	assert_gte(i_batalhar, 0, "rei: ha toque em Batalhar")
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
# trecho de golpes tem teto explicito (6 x (60 + 470) = 3180 ms; teto 3500 ms)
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


# C432 (f778 T9) [mutacao]: numero de golpes e teto mudam juntos (7 golpes -> soma <= 4000 ms; 6 golpes -> 6 x (60 +
# 470) = 3180 ms, <= 3500 ms), cada toque dura no maximo metade de `golpe_preparo` (segurar alem dele vira golpe
# carregado) e o `path` mantem semderrota=1
func test_C432_golpes_do_rinha_coerentes_com_o_teto_de_wait_e_semderrota() -> void:
	var nome: String = "rinha"
	var passos: Array = _passos(nome)
	var i_inicio: int = _indice_down(nome, "Space")
	var i_fim: int = _indice_down(nome, "ArrowRight")
	assert_gte(i_inicio, 0, "C432: ha golpe (down Space)")
	assert_gt(i_fim, i_inicio, "C432: a seta vem depois dos golpes")
	var golpes: int = 0
	var soma_wait: int = 0
	for i in range(i_inicio, i_fim):
		var passo: Dictionary = passos[i]
		if passo.get("down", "") == "Space":
			golpes += 1
			var segurado: int = int((passos[i + 1] as Dictionary).get("wait", 0))
			var teto_toque: int = int(Balanceamento.padrao().golpe_preparo * 1000.0 / 2.0)
			assert_between(segurado, 1, teto_toque, "C432 steps[%d]: toque curto (golpe leve)" % i)
		if passo.has("wait"):
			soma_wait += int(passo["wait"])
	# teto atual do C251 = 3500 ms; 7 golpes somam 3710 ms e so cabiam no teto antigo de 4000 ms
	assert_eq(golpes, 6, "C432: o rinha tem 6 golpes com teto 3500 ms (7 golpes pedem teto 4000 ms), tem %d" % golpes)
	assert_eq(soma_wait, 3180, "C432: 6 golpes somam 3180 ms de wait, soma %d ms" % soma_wait)
	assert_true(soma_wait <= 3500, "C432: soma dos wait (%d ms) passa do teto de 3500 ms" % soma_wait)
	var caminho: String = str(_carregar(nome).get("path", ""))
	assert_true("semderrota=1" in caminho, "C432: path do rinha mantem semderrota=1: %s" % caminho)


# C254: o roteiro de toque usa viewport 960x540 e `?seed=42` exatos, entra na luta pelos centros de TAP_*
func test_C254_toque_luta_viewport_seed_42_e_cliques_pelos_centros() -> void:
	var nome: String = "toque-luta"
	var spec: Dictionary = _carregar(nome)
	assert_true(ROTEIROS.has(nome), "C254: toque-luta esta em ROTEIROS")
	assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "C254: viewport exatamente 960x540")
	assert_eq(str(spec.get("path", "")), "index.html?seed=42&semderrota=1&iaparada=1&tela=campanha_mapa", "C254: path exatamente index.html?seed=42&semderrota=1&iaparada=1&tela=campanha_mapa")
	assert_gte(_indice_tap(nome, TAP_CIDADE_LUTA_DE_RUA), 0, "C254: toca no centro de Luta de rua (Cidade)")
	assert_gt(_indice_tap(nome, TAP_BATALHAR), _indice_tap(nome, TAP_CIDADE_LUTA_DE_RUA), "C254: Batalhar depois de Luta de rua")
	assert_gte(_indice_expect_fase(nome, "luta"), 0, "C254: ha expect fase luta")
	assert_true("toque-luta.smoke.json" in FileAccess.get_file_as_string(PASTA + "LEIAME.md"), "C254: roteiro listado no LEIAME")


# C430/C431 (f778 T8) e C435 (f778 T10): so os roteiros de luta longa (toque-luta e rinha) ligam `semderrota` e
# `iaparada` (adversario passivo); os demais nao
func test_C435_toque_luta_e_rinha_carregam_seed_42_semderrota_1_e_iaparada_1() -> void:
	for nome: String in ["toque-luta", "rinha"]:
		var caminho: String = str(_carregar(nome).get("path", ""))
		assert_eq(caminho, "index.html?seed=42&semderrota=1&iaparada=1&tela=campanha_mapa", "C430/C435: %s com seed=42, semderrota=1, iaparada=1 e entrada pelo mapa no path" % nome)


func test_C431_demais_roteiros_nao_carregam_semderrota() -> void:
	var nomes: Array[String] = ["loja", "rei-dos-galos", "aviario", "tela-menu-inicial"]
	nomes.append_array(ROTEIROS_TELA_DIRETA.keys())
	assert_eq(nomes.size(), 19, "C431: 3 roteiros de menu + 1 de tela do menu inicial + 15 de tela direta")
	for nome: String in nomes:
		var spec: Dictionary = _carregar(nome)
		assert_gt(spec.size(), 0, "C431: %s existe" % nome)
		assert_false("semderrota" in str(spec.get("path", "")), "C431: %s sem semderrota no path" % nome)
		assert_false("iaparada" in str(spec.get("path", "")), "C435: %s sem iaparada no path" % nome)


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


# C329: a `fase` de todo expect e uma de PonteEstado.FASES (inclui `aviario`), lida da ponte e nao copiada aqui
func test_C329_fase_dos_expect_pertence_a_ponte_estado_fases_e_inclui_aviario() -> void:
	assert_true(PonteEstado.FASES.has("aviario"), "C329: PonteEstado.FASES inclui aviario")
	var com_fase: int = 0
	for nome in ROTEIROS:
		for i in _indices_expect(nome):
			var exigencia: Dictionary = _exigencia(nome, i)
			var problemas: Array[String] = _problemas_fase(exigencia)
			assert_eq(problemas.size(), 0, "C329: %s steps[%d]: %s" % [nome, i, str(problemas)])
			if exigencia.has("fase"):
				com_fase += 1
	assert_gt(com_fase, 0, "C329: os roteiros tem expect de fase")
	assert_gte(_indice_expect_fase("aviario", "aviario"), 0, "C329: o roteiro aviario afirma fase aviario")


# C329: o validador reprova fase fora da ponte, `click` em menu e `expect` de transicao sem `wait` antes
func test_C329_validador_reprova_fase_desconhecida_click_e_expect_sem_wait() -> void:
	assert_eq(_problemas_fase({"fase": {"eq": "opcoes"}}).size(), 1, "C329: fase opcoes (fora de FASES) reprova")
	assert_eq(_problemas_fase({"fase": "aviario"}).size(), 0, "C329: fase aviario passa")
	assert_eq(_problemas_fase({"fase": {"eq": "luta"}, "tipo_luta": "rinha"}).size(), 0, "C329: fase luta passa")
	assert_eq(_problemas_passos([{"wait": 1000}, {"click": [1, 1]}]).size(), 1, "C329: click em menu reprova")
	assert_eq(_problemas_passos([{"wait": 1000}, {"tap": [1, 1]}, {"expect": {"fase": "menu"}}]).size(), 1, "C329: expect sem wait antes reprova")
	assert_eq(_problemas_passos([{"expect": {"fase": "menu"}}]).size(), 1, "C329: expect como 1o passo reprova")
	assert_eq(_problemas_passos([{"wait": 1000}, {"tap": [1, 1]}, {"wait": 1500}, {"expect": {"fase": "loja"}}]).size(), 0, "C329: tap + wait + expect passa")


# C329: nenhum roteiro de menu usa `click` (so `tap`) e todo expect tem wait imediatamente antes
func test_C329_roteiros_de_menu_so_usam_tap_e_todo_expect_tem_wait_antes() -> void:
	for nome in ROTEIROS:
		var problemas: Array[String] = _problemas_passos(_passos(nome))
		assert_eq(problemas.size(), 0, "C329: %s: %s" % [nome, str(problemas)])
		var toques: int = 0
		for passo: Dictionary in _passos(nome):
			if passo.has("tap"):
				toques += 1
		assert_gt(toques, 0, "C329: %s navega o menu por tap" % nome)


# C252: o wait do empate (65000) e o timeout_ms do resultado (70000) seguem exatos no roteiro
func test_C252_empate_wait_65000_e_timeout_70000_exatos() -> void:
	var i_resultado: int = _indice_expect_fase("rinha", "resultado")
	assert_gt(i_resultado, 0, "rinha: ha expect fase resultado")
	var passos: Array = _passos("rinha")
	var anterior: Dictionary = passos[i_resultado - 1]
	assert_eq(int(anterior.get("wait", 0)), ESPERA_EMPATE_MS, "C252: wait do empate exatamente 65000 ms")
	assert_eq(int((passos[i_resultado] as Dictionary).get("timeout_ms", 0)), TIMEOUT_EMPATE_MS, "C252: timeout_ms do resultado exatamente 70000")


# C455: os 19 roteiros de paisagem declaram viewport 960x540 (quadro 480x270 x fator 2); o de retrato mantem 360x640
func test_C455_roteiros_de_paisagem_960x540_e_o_de_retrato_360x640() -> void:
	var dir: DirAccess = DirAccess.open(PASTA)
	assert_not_null(dir, "C455: a pasta de roteiros abre")
	var nomes: Array[String] = []
	for arquivo: String in dir.get_files():
		if arquivo.ends_with(".smoke.json"):
			nomes.append(arquivo.trim_suffix(".smoke.json"))
	assert_eq(nomes.size(), 28, "C455: 28 roteiros (27 de paisagem + 1 de retrato): %s" % str(nomes))
	var paisagem: int = 0
	for nome: String in nomes:
		var viewport: Variant = _carregar(nome).get("viewport", null)
		if nome == "tela-safe-area-retrato":
			assert_eq(viewport, VIEWPORT_RETRATO, "C455: %s mantem viewport 360x640" % nome)
		else:
			paisagem += 1
			assert_eq(viewport, VIEWPORT_PAISAGEM, "C455: %s viewport 960x540 (quadro 480x270 x fator 2)" % nome)
	assert_eq(paisagem, 27, "C455: 27 roteiros de paisagem")


# C2447 (f975 T6) [mutacao]: o roteiro do Ruan percorre carga, revanche e saida da luta; usa os flags de luta longa e por
# isso fica fora de ROTEIROS_TELA_DIRETA (o C431 os proibe la)
func test_C2447_roteiro_da_arena_do_ruan_faz_revanche_antes_de_continuar() -> void:
	var nome: String = "tela-luta_campanha_arena_ruan"
	var spec: Dictionary = _carregar(nome)
	assert_gt(spec.size(), 0, "C2447: o roteiro existe e parseia")
	var caminho: String = str(spec.get("path", ""))
	assert_true("tela=luta_campanha_arena_ruan" in caminho, "C2447: entrada direta na arena do Ruan: %s" % caminho)
	assert_true("semderrota=1" in caminho, "C2447: path com semderrota=1: %s" % caminho)
	assert_true("iaparada=1" in caminho, "C2447: path com iaparada=1: %s" % caminho)
	assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "C2447: viewport 960x540")
	assert_true("derrota" in str(spec.get("notes", "")), "C2447: notes cita derrota")
	var i_revanche: int = _indice_tap(nome, [328.0, 464.0] as Array[float])
	var i_continuar: int = _indice_tap(nome, [632.0, 464.0] as Array[float])
	assert_gte(i_revanche, 0, "C2447: toca na Revanche")
	assert_gt(i_continuar, i_revanche, "C2447: Continuar depois da Revanche")
	assert_false(ROTEIROS_TELA_DIRETA.has(nome), "C2447: fora de ROTEIROS_TELA_DIRETA")
	var problemas: Array[String] = _problemas_passos(_passos(nome))
	for i in _indices_expect(nome):
		problemas.append_array(_problemas_expect(_exigencia(nome, i)))
		problemas.append_array(_problemas_fase(_exigencia(nome, i)))
	assert_eq(problemas.size(), 0, "C2447: %s" % str(problemas))


func _ringue_para_pausa() -> Ringue:
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	GameState.safe_insets = {}
	var ringue: Ringue = (load("res://Ringue.tscn") as PackedScene).instantiate() as Ringue
	ringue.trocar_cena = func(_destino: String) -> void: pass
	add_child_autofree(ringue)
	return ringue


# C456: pausa, stick e ataque do `toque-luta` ficam nas BORDAS do quadro 480x270 (sem o deslocamento do legado) e
# batem com o layout de ControlesToqueConfig x o fator do viewport; o esperado sai do codigo, nao do JSON
func test_C456_toques_de_pausa_stick_e_ataque_batem_com_o_quadro_novo() -> void:
	var nome: String = "toque-luta"
	var logico: Vector2 = ControlesToqueConfig.logico()
	var viewport: Array = _carregar(nome).get("viewport", [])
	assert_eq(float(viewport[0]), logico.x * ESCALA_ROTEIRO, "C456: largura do viewport = quadro x fator")
	assert_eq(float(viewport[1]), logico.y * ESCALA_ROTEIRO, "C456: altura do viewport = quadro x fator")
	var layout: Dictionary = ControlesToqueConfig.layout_dp({})
	var stick: Vector2 = (layout["stick"] as Rect2).get_center() * ESCALA_ROTEIRO
	var ataque: Vector2 = (layout["ataque"] as Rect2).get_center() * ESCALA_ROTEIRO
	var ringue: Ringue = _ringue_para_pausa()
	var pausa: Vector2 = ringue.regiao_pausa().get_center() * ESCALA_ROTEIRO
	assert_eq(Vector2(TOQUE_STICK[0], TOQUE_STICK[1]), stick, "C456: constante do stick = centro do layout x fator")
	assert_eq(Vector2(TOQUE_ATAQUE[0], TOQUE_ATAQUE[1]), ataque, "C456: constante do ataque = centro do layout x fator")
	assert_eq(Vector2(TAP_PAUSA[0], TAP_PAUSA[1]), pausa, "C456: constante da pausa = centro de regiao_pausa x fator")
	var passos: Array = _passos(nome)
	var achou_touches: bool = false
	var achou_pausa: bool = false
	for passo: Dictionary in passos:
		if passo.has("touches"):
			achou_touches = true
			var dedos: Array = passo["touches"]
			var de: Array = (dedos[0] as Dictionary)["from"]
			var para: Array = (dedos[0] as Dictionary)["to"]
			assert_eq(Vector2(float(de[0]), float(de[1])), stick, "C456: toque do stick comeca no centro do stick do quadro novo")
			assert_eq(float(para[1]), stick.y, "C456: arraste do stick na horizontal (y do stick)")
			for k in range(1, dedos.size()):
				var origem: Array = (dedos[k] as Dictionary)["from"]
				assert_eq(Vector2(float(origem[0]), float(origem[1])), ataque, "C456: toque %d do ataque no centro do ataque do quadro novo" % k)
		elif passo.has("tap"):
			var ponto: Array = passo["tap"]
			if Vector2(float(ponto[0]), float(ponto[1])) == pausa:
				achou_pausa = true
	assert_true(achou_touches, "C456: o roteiro tem o passo touches")
	assert_true(achou_pausa, "C456: o roteiro toca a pausa em %s" % str(pausa))
	assert_eq(_indice_tap("rinha", TAP_PAUSA), -1, "C456: o roteiro rinha nao toca a pausa (so teclado na luta)")


# C2284 (f854 T5) [mutacao]: TAP_RACAO = 2 x centro do no Racao medido na Loja do quadro novo (sem deslocamento legado) e o
# roteiro `loja` toca exatamente esse ponto; tap deslocado do centro reprova.
func test_C2284_tap_racao_e_2x_o_centro_do_no_racao_no_quadro_novo_e_o_roteiro_loja_toca_nele() -> void:
	var rect: Rect2 = await _rect_do_no(CENA_LOJA, NO_RACAO)
	assert_gt(rect.size.x, 0.0, "C2284: Racao existe e tem largura")
	var centro: Vector2 = rect.get_center()
	var comprar: Rect2 = await _rect_do_no(CENA_LOJA, NO_COMPRAR)
	assert_lte(comprar.get_center().distance_to(Vector2(TAP_COMPRAR[0], TAP_COMPRAR[1])), TOLERANCIA_TAP, "C2284: TAP_COMPRAR no centro medido %s" % comprar.get_center())
	assert_almost_eq(TAP_RACAO[0], centro.x, TOLERANCIA_TAP, "C2284: TAP_RACAO x = 2 x centro medido do Racao (%s)" % centro.x)
	assert_almost_eq(TAP_RACAO[1], centro.y, TOLERANCIA_TAP, "C2284: TAP_RACAO y = 2 x centro medido do Racao (%s)" % centro.y)
	var i_tap: int = _indice_tap("loja", TAP_RACAO)
	assert_gte(i_tap, 0, "C2284: o roteiro loja toca em TAP_RACAO")
	# So os toques depois de abrir a Loja sao compra: o caminho Cidade -> Loja -> Racao tem taps antes dela (Cidade, Loja),
	# que o C482 mede no no proprio.
	var i_abre_loja: int = _indice_expect_fase("loja", "loja")
	var passos_loja: Array = _passos("loja")
	for i_passo: int in range(i_abre_loja + 1, passos_loja.size()):
		var passo: Dictionary = passos_loja[i_passo]
		if passo.has("tap"):
			var ponto: Vector2 = Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1]))
			assert_true(_casa_algum_centro(ponto, [centro, comprar.get_center()]), "C2284: o tap %s do roteiro loja depois de abrir a Loja cai no centro da Racao %s ou do Comprar %s" % [ponto, centro, comprar.get_center()])


# C482 (f851 T1b) [mutacao]: cada TAP_* de cena legada e o centro do no alvo medido no quadro 480x270 x fator 2 e o toque
# cai dentro dele (cena centralizada: coordenada de antes + (160,90)); a Loja (f854 T5) e o Rei (f854 T7) ja estao no quadro novo, sem deslocamento
func test_C482_cada_tap_de_cena_legada_cai_no_centro_do_no_no_quadro_novo() -> void:
	assert_eq(ControlesToqueConfig.logico() * ESCALA_ROTEIRO, Vector2(VIEWPORT_PAISAGEM[0], VIEWPORT_PAISAGEM[1]), "C482: o quadro x fator e o viewport do roteiro")
	var alvos: Array = [
		[CENA_SELECAO, "Batalhar", TAP_BATALHAR, false],
		[CENA_SELECAO, "Voltar", TAP_VOLTAR, false],
		[CENA_AVIARIO, "Voltar", TAP_VOLTAR, false],
		[CENA_LOJA, NO_RACAO, TAP_RACAO, false],
		[CENA_LOJA, NO_COMPRAR, TAP_COMPRAR, false],
		[CENA_REI, "Lutar", TAP_LUTAR, true],
		[CENA_REI, "Voltar", TAP_VOLTAR_REI, true],
	]
	var centros: Array[Vector2] = []
	for alvo: Array in alvos:
		var caminho: String = alvo[0]
		var no_caminho: String = alvo[1]
		var tap: Array[float] = alvo[2]
		var rotulo: String = "%s/%s" % [caminho.get_file(), no_caminho]
		var rect: Rect2 = await _rect_do_no(caminho, no_caminho, alvo[3])
		assert_gt(rect.size.x, 0.0, "C482: %s existe e tem largura" % rotulo)
		var ponto: Vector2 = Vector2(tap[0], tap[1])
		assert_true(rect.has_point(ponto), "C482: tap %s fora do retangulo %s de %s" % [str(ponto), str(rect), rotulo])
		centros.append(rect.get_center())
		var centro: Vector2 = rect.get_center()
		assert_almost_eq(centro.x, tap[0], TOLERANCIA_TAP, "C482: %s tap x %s != centro x %s" % [rotulo, tap[0], centro.x])
		assert_almost_eq(centro.y, tap[1], TOLERANCIA_TAP, "C482: %s tap y %s != centro y %s" % [rotulo, tap[1], centro.y])
	# Nos das telas novas (menu, Cidade, granja, notificacao): medidos com o estado que o roteiro semeia
	centros.append_array(await _centros_novos())
	# Todo `tap` dos roteiros de menu e o centro de algum no medido (ou a pausa/Retomar do overlay): coordenada antiga reprova
	var pausa_retomar: Array = [Vector2(TAP_PAUSA[0], TAP_PAUSA[1]), Vector2(TAP_RETOMAR[0], TAP_RETOMAR[1])]
	var nomes: Array[String] = ROTEIROS.duplicate()
	nomes.append("tela-safe-area-paisagem")
	for nome: String in nomes:
		for passo: Dictionary in _passos(nome):
			if not passo.has("tap"):
				continue
			var ponto_roteiro: Vector2 = Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1]))
			var casa: bool = pausa_retomar.has(ponto_roteiro)
			for centro: Vector2 in centros:
				casa = casa or centro.distance_to(ponto_roteiro) <= TOLERANCIA_TAP
			assert_true(casa, "C482: %s: tap %s nao e o centro de nenhum alvo medido no quadro novo" % [nome, str(ponto_roteiro)])
	# Retomar nasce por codigo no Ringue: mede-se o no do overlay aberto pelo toque na pausa, no quadro x fator
	var ringue: Ringue = _ringue_para_pausa()
	var toque_pausa: InputEventScreenTouch = InputEventScreenTouch.new()
	toque_pausa.index = 0
	toque_pausa.position = ringue.regiao_pausa().get_center()
	toque_pausa.pressed = true
	ringue.botao_pausa.gui_input.emit(toque_pausa)
	assert_true(ringue.overlay_pausa.visible, "C482: o toque na pausa abre o overlay com Retomar")
	var centro_retomar: Vector2 = ringue.botao_retomar.get_global_rect().get_center() * ESCALA_ROTEIRO
	assert_almost_eq(centro_retomar.x, TAP_RETOMAR[0], TOLERANCIA_TAP, "C482: TAP_RETOMAR x e o centro medido do botao Retomar")
	assert_almost_eq(centro_retomar.y, TAP_RETOMAR[1], TOLERANCIA_TAP, "C482: TAP_RETOMAR y e o centro medido do botao Retomar")
	assert_gte(_indice_tap("toque-luta", TAP_RETOMAR), 0, "C482: o roteiro toque-luta toca o centro do Retomar")


# Centros medidos (viewport do roteiro) de todo no alvo de `tap` das cenas de menu (Selecao/Aviario/Loja/Rei no quadro novo)
func _centros_medidos() -> Array[Vector2]:
	var alvos: Array = [
		[CENA_SELECAO, "Batalhar", false],
		[CENA_SELECAO, "Voltar", false],
		[CENA_AVIARIO, "Voltar", false],
		[CENA_LOJA, NO_RACAO, false],
		[CENA_LOJA, NO_COMPRAR, false],
		[CENA_REI, "Lutar", true],
		[CENA_REI, "Voltar", true],
	]
	var centros: Array[Vector2] = []
	for alvo: Array in alvos:
		var rect: Rect2 = await _rect_do_no(alvo[0], alvo[1], alvo[2])
		centros.append(rect.get_center())
	return centros


func _casa_algum_centro(ponto: Vector2, centros: Array[Vector2]) -> bool:
	for centro: Vector2 in centros:
		if centro.distance_to(ponto) <= TOLERANCIA_TAP:
			return true
	return false


# C2278 (f853 T6): TAP_BATALHAR e TAP_VOLTAR da Selecao e do Aviario = 2 x centro do no no quadro novo (sem deslocamento)
func test_C2278_tap_batalhar_e_voltar_sao_o_centro_do_no_medido_no_quadro_novo() -> void:
	var alvos: Array = [
		[CENA_SELECAO, "Batalhar", TAP_BATALHAR],
		[CENA_SELECAO, "Voltar", TAP_VOLTAR],
		[CENA_AVIARIO, "Voltar", TAP_VOLTAR],
	]
	for alvo: Array in alvos:
		var tap: Array[float] = alvo[2]
		var rotulo: String = "%s/%s" % [(alvo[0] as String).get_file(), alvo[1]]
		var rect: Rect2 = await _rect_do_no(alvo[0], alvo[1])
		assert_gt(rect.size.x, 0.0, "C2278: %s existe e tem largura" % rotulo)
		assert_almost_eq(rect.get_center().x, tap[0], TOLERANCIA_TAP, "C2278: %s tap x %s != centro x %s" % [rotulo, tap[0], rect.get_center().x])
		assert_almost_eq(rect.get_center().y, tap[1], TOLERANCIA_TAP, "C2278: %s tap y %s != centro y %s" % [rotulo, tap[1], rect.get_center().y])


# C2279 (f853 T6, reescrito na f854 T7 e na f857 T8 corr. 2): o Voltar do Rei tem o tamanho e a coluna do Voltar da
# Selecao, com y proprio (desceu 6 px pelo respiro da placa; TAP_VOLTAR_REI volta a ser separado do TAP_VOLTAR), e cada
# `tap` do rei-dos-galos aponta a cena certa (Selecao x Rei): Batalhar so na Selecao, Voltar so no Rei
func test_C2279_voltar_do_rei_tem_tamanho_e_coluna_do_voltar_da_selecao_e_cada_tap_do_rei_aponta_a_cena_certa() -> void:
	var rect: Rect2 = await _rect_do_no(CENA_REI, "Voltar", true)
	assert_gt(rect.size.x, 0.0, "C2279: Voltar do Rei existe e tem largura")
	var selecao: Rect2 = await _rect_do_no(CENA_SELECAO, "Voltar")
	# f857 T8 (corr. 2): o Voltar do Rei desceu 6 px (respiro da placa): mesmo tamanho e mesmo x da Selecao, y proprio
	assert_eq(rect.size, selecao.size, "C2279: Voltar do Rei com o tamanho do Voltar da Selecao")
	assert_almost_eq(rect.position.x, selecao.position.x, TOLERANCIA_TAP, "C2279: Voltar do Rei na mesma coluna do Voltar da Selecao")
	assert_almost_eq(rect.get_center().x, TAP_VOLTAR_REI[0], TOLERANCIA_TAP, "C2279: TAP_VOLTAR_REI x e o centro do Voltar do Rei")
	assert_almost_eq(rect.get_center().y, TAP_VOLTAR_REI[1], TOLERANCIA_TAP, "C2279: TAP_VOLTAR_REI y e o centro do Voltar do Rei")
	var esperado: Array = [TAP_CIDADE, TAP_CIDADE_FLIPERAMA, TAP_BATALHAR, TAP_LUTAR]
	var toques: Array = []
	for passo: Dictionary in _passos("rei-dos-galos"):
		if passo.has("tap"):
			toques.append(passo["tap"])
	assert_eq(toques.size(), esperado.size(), "C2279: rei-dos-galos tem %d toques" % esperado.size())
	for k in mini(toques.size(), esperado.size()):
		var ponto: Array = toques[k]
		var alvo: Array = esperado[k]
		assert_eq(Vector2(float(ponto[0]), float(ponto[1])), Vector2(alvo[0], alvo[1]), "C2279: rei-dos-galos tap %d aponta a cena errada" % k)


# C2290 (f854 T7) [mutacao]: o Rei dos Galos no quadro novo: TAP_LUTAR = 2 x centro do `Lutar`, TAP_VOLTAR_REI = 2 x centro do
# `Voltar` do Rei (f857 T8 corr. 2), e o roteiro rei-dos-galos toca nos dois (mais nenhuma coordenada do Rei deslocado)
func test_C2290_tap_lutar_e_tap_voltar_sao_2x_o_centro_dos_botoes_do_rei_no_quadro_novo() -> void:
	var lutar: Rect2 = await _rect_do_no(CENA_REI, "Lutar", true)
	assert_gt(lutar.size.x, 0.0, "C2290: Lutar do Rei existe e tem largura")
	assert_almost_eq(lutar.get_center().x, TAP_LUTAR[0], TOLERANCIA_TAP, "C2290: TAP_LUTAR x = 2 x centro do Lutar (%s)" % lutar.get_center().x)
	assert_almost_eq(lutar.get_center().y, TAP_LUTAR[1], TOLERANCIA_TAP, "C2290: TAP_LUTAR y = 2 x centro do Lutar (%s)" % lutar.get_center().y)
	var voltar: Rect2 = await _rect_do_no(CENA_REI, "Voltar", true)
	assert_gt(voltar.size.x, 0.0, "C2290: Voltar do Rei existe e tem largura")
	assert_almost_eq(voltar.get_center().x, TAP_VOLTAR_REI[0], TOLERANCIA_TAP, "C2290: TAP_VOLTAR_REI x = 2 x centro do Voltar do Rei (%s)" % voltar.get_center().x)
	assert_almost_eq(voltar.get_center().y, TAP_VOLTAR_REI[1], TOLERANCIA_TAP, "C2290: TAP_VOLTAR_REI y = 2 x centro do Voltar do Rei (%s)" % voltar.get_center().y)
	assert_gte(_indice_tap("rei-dos-galos", TAP_LUTAR), 0, "C2290: o roteiro rei-dos-galos toca o centro do Lutar")


# C2280 (f853 T6): todo `tap` dos roteiros de menu/luta e o centro de um no medido (ou pausa/Retomar); tap deslocado reprova
func test_C2280_tap_fora_do_centro_de_algum_no_medido_reprova() -> void:
	var centros: Array[Vector2] = await _centros_medidos()
	centros.append_array(await _centros_novos())
	assert_gt(centros.size(), 0, "C2280: ha nos medidos")
	var fixos: Array[Vector2] = [Vector2(TAP_PAUSA[0], TAP_PAUSA[1]), Vector2(TAP_RETOMAR[0], TAP_RETOMAR[1])]
	centros.append_array(fixos)
	assert_false(_casa_algum_centro(Vector2(TAP_BATALHAR[0] + 5.0, TAP_BATALHAR[1]), centros), "C2280: tap deslocado 5 px do centro nao casa")
	assert_false(_casa_algum_centro(Vector2(680.0, 382.0), centros), "C2280: coordenada antiga de Batalhar nao casa")
	for nome: String in ["rinha", "aviario", "rei-dos-galos", "toque-luta", "tela-safe-area-paisagem"]:
		var toques: int = 0
		for passo: Dictionary in _passos(nome):
			if not passo.has("tap"):
				continue
			toques += 1
			var ponto: Vector2 = Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1]))
			assert_true(_casa_algum_centro(ponto, centros), "C2280: %s: tap %s fora do centro de todo no medido" % [nome, str(ponto)])
		assert_gt(toques, 0, "C2280: %s tem tap" % nome)


# Retangulo logico do botao de modo na yaml aprovada (`menu_inicial.yaml:16-22`)
func _rect_modo_yaml(modo: String) -> Rect2:
	return Rect2(Vector2(float(YAML_MODOS_X[modo]), YAML_MODOS_Y), YAML_MODOS_TAMANHO)


# C2229 (f852 T5b) [mutacao]: TAP_AVIARIO/LOJA/RINHA/MESTRE = 2 x centro do botao de modo da yaml aprovada (sem
# deslocamento), e o LEIAME.md cita cada um; o C482 mede o mesmo contra o no real da cena
func test_C2229_taps_de_modo_sao_2x_o_centro_do_botao_da_yaml_sem_deslocamento() -> void:
	var taps: Dictionary = {"aviario": TAP_AVIARIO, "loja": TAP_LOJA, "rinha": TAP_RINHA, "mestre": TAP_MESTRE}
	var leiame: String = FileAccess.get_file_as_string(PASTA + "LEIAME.md")
	for modo: String in taps.keys():
		var centro: Vector2 = _rect_modo_yaml(modo).get_center() * ESCALA_ROTEIRO
		var tap: Array[float] = taps[modo]
		assert_eq(Vector2(tap[0], tap[1]), centro, "C2229: TAP do modo %s deve ser 2 x centro do botao da yaml (%s), sem deslocamento" % [modo, str(centro)])
		var citado: String = "(%d, %d)" % [int(centro.x), int(centro.y)]
		assert_true(citado in leiame, "C2229: LEIAME.md cita o centro %s do modo %s" % [citado, modo])


# C2231 (f852 T8): `tela-menu-inicial` segue o formato do runner (so operadores do game-smoke, fase da ponte, wait antes
# de cada expect, tap e nunca click) e cada tap cai no centro de um botao real (Opcoes na MenuIniciar; Voltar na
# Opcoes), medido na cena
func test_C2231_roteiro_tela_menu_inicial_no_formato_e_com_taps_dentro_de_botao_real() -> void:
	var nome: String = "tela-menu-inicial"
	var spec: Dictionary = _carregar(nome)
	assert_gt(spec.size(), 0, "C2231: %s existe e parseia como objeto JSON" % nome)
	assert_true("seed=" in str(spec.get("path", "")), "C2231: %s com seed= no path" % nome)
	assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "C2231: %s viewport 960x540" % nome)
	var passos: Array = _passos(nome)
	assert_gt(passos.size(), 0, "C2231: %s tem passos" % nome)
	for passo: Dictionary in passos:
		var acoes: int = 0
		for acao in ACOES_RUNNER:
			if passo.has(acao):
				acoes += 1
		assert_eq(acoes, 1, "C2231: %s: cada passo declara exatamente uma acao do runner" % nome)
	var problemas: Array[String] = _problemas_passos(passos)
	for i in _indices_expect(nome):
		problemas.append_array(_problemas_expect(_exigencia(nome, i)))
		problemas.append_array(_problemas_fase(_exigencia(nome, i)))
	assert_eq(problemas.size(), 0, "C2231: %s: %s" % [nome, str(problemas)])
	assert_gte(_indice_expect_fase(nome, "menu"), 0, "C2231: %s afirma fase menu" % nome)
	var alvos: Array = [
		[CENA_MENU, "Configuracoes"],
		[CENA_OPCOES, "Voltar"],
	]
	var toques: Array[Vector2] = []
	for passo: Dictionary in passos:
		if passo.has("tap"):
			toques.append(Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1])))
	assert_eq(toques.size(), alvos.size(), "C2231: %s: um tap por botao (Opcoes, Voltar)" % nome)
	for k in mini(toques.size(), alvos.size()):
		var alvo: Array = alvos[k]
		var rotulo: String = "%s/%s" % [(alvo[0] as String).get_file(), alvo[1]]
		var rect: Rect2 = await _rect_do_no(alvo[0], alvo[1])
		assert_gt(rect.size.x, 0.0, "C2231: %s existe e tem largura" % rotulo)
		assert_true(rect.has_point(toques[k]), "C2231: tap %s fora do botao %s %s" % [str(toques[k]), rotulo, str(rect)])
		assert_lte(rect.get_center().distance_to(toques[k]), TOLERANCIA_TAP, "C2231: tap %s longe do centro %s de %s" % [str(toques[k]), str(rect.get_center()), rotulo])
	assert_true((nome + ".smoke.json") in FileAccess.get_file_as_string(PASTA + "LEIAME.md"), "C2231: %s listado no LEIAME.md" % nome)


# C496 (f855 T5): os roteiros de luta casam com o centro novo (240,133): todo tap de `rinha` e `tela-hud-ko` e um alvo medido
# (menu, pausa ou Retomar) e a posicao do jogador esperada depois da seta parte da entrada do jogador (184,133), nao da antiga
func test_C496_taps_e_posicao_dos_roteiros_de_luta_casam_com_o_centro_novo() -> void:
	var conhecidos: Array[Vector2] = []
	for tap: Array[float] in [TAP_MENU_CAMPANHA, TAP_MENU_CONFIGURACOES, TAP_CIDADE, TAP_CIDADE_LOJA, TAP_CIDADE_LUTA_DE_RUA, TAP_CIDADE_FLIPERAMA, TAP_ALVO_POLEIRO, TAP_VER_GALOS, TAP_BATALHAR, TAP_LUTAR, TAP_RACAO, TAP_COMPRAR, TAP_VOLTAR, TAP_PAUSA, TAP_RETOMAR]:
		conhecidos.append(Vector2(tap[0], tap[1]))
	for nome: String in ["rinha", "tela-hud-ko"]:
		assert_gt(_carregar(nome).size(), 0, "C496: %s existe" % nome)
		for passo: Dictionary in _passos(nome):
			if passo.has("tap"):
				var ponto: Vector2 = Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1]))
				assert_true(conhecidos.has(ponto), "C496: %s: tap %s nao e um alvo medido do quadro novo" % [nome, str(ponto)])
	# Todo roteiro de paisagem/retrato: so `rinha` e `toque-luta` afirmam posicao de galo (x/y absolutos do quadro)
	var com_posicao: Array[String] = []
	var dir: DirAccess = DirAccess.open(PASTA)
	for arquivo: String in dir.get_files():
		if not arquivo.ends_with(".smoke.json"):
			continue
		var nome_roteiro: String = arquivo.trim_suffix(".smoke.json")
		for passo: Dictionary in _passos(nome_roteiro):
			if not passo.has("expect"):
				continue
			for chave: Variant in (passo["expect"] as Dictionary).keys():
				if str(chave) in ["jogador.x", "jogador.y", "inimigo.x", "inimigo.y"] and not com_posicao.has(nome_roteiro):
					com_posicao.append(nome_roteiro)
	com_posicao.sort()
	assert_eq(com_posicao, ["rinha", "toque-luta"] as Array[String], "C496: roteiros com posicao absoluta de galo: %s" % str(com_posicao))
	var entrada: Vector2 = GeometriaRingue.entrada_jogador()
	assert_eq(entrada, Vector2(184, 133), "C496: entrada do jogador no centro novo")
	for nome: String in ["rinha", "toque-luta"]:
		var achou: bool = false
		for passo: Dictionary in _passos(nome):
			if passo.has("expect") and (passo["expect"] as Dictionary).has("jogador.x"):
				achou = true
				var limite: float = float(_operador((passo["expect"] as Dictionary)["jogador.x"], "gt"))
				assert_gte(limite, entrada.x, "C496: %s: jogador.x gt %s parte da entrada %s" % [nome, limite, entrada.x])
				assert_lt(limite, entrada.x + 20.0, "C496: %s: jogador.x gt %s fica perto da entrada (andou a direita)" % [nome, limite])
		assert_true(achou, "C496: %s afirma jogador.x" % nome)


# C383 (f770 T13): hud_ko, as 4 variantes do Rei e a lista com mais de 1 galo rodam por `?tela=` com `expect` de fase
func test_C383_roteiros_de_tela_direta_usam_tela_e_expect_de_fase() -> void:
	var leiame: String = FileAccess.get_file_as_string(PASTA + "LEIAME.md")
	var campeoes: Array[int] = []
	for nome: String in ROTEIROS_TELA_DIRETA.keys():
		var par: Array = ROTEIROS_TELA_DIRETA[nome]
		var alvo_texto: String = par[0]
		var fase_esperada: String = par[1]
		var spec: Dictionary = _carregar(nome)
		assert_gt(spec.size(), 0, "C383: %s deve existir e parsear como objeto JSON" % nome)
		var caminho: String = str(spec.get("path", ""))
		assert_true("seed=" in caminho, "C383: %s com seed=" % nome)
		assert_true(caminho.ends_with("tela=" + alvo_texto) or ("tela=%s&" % alvo_texto) in caminho, "C383: %s com tela=%s no path" % [nome, alvo_texto])
		assert_eq(spec.get("viewport", null), VIEWPORT_PAISAGEM, "C383: %s viewport 960x540" % nome)
		var alvo: Dictionary = TelaDebug.decide(alvo_texto, true)
		assert_false(alvo.is_empty(), "C383: %s alvo %s aceito pelo TelaDebug" % [nome, alvo_texto])
		assert_ne(TelaDebug.cena_do_alvo(alvo), "", "C383: %s alvo tem cena" % nome)
		var i_fase: int = _indice_expect_fase(nome, fase_esperada)
		assert_gte(i_fase, 0, "C383: %s tem expect fase %s" % [nome, fase_esperada])
		var problemas: Array[String] = _problemas_passos(_passos(nome))
		for i in _indices_expect(nome):
			problemas.append_array(_problemas_expect(_exigencia(nome, i)))
			problemas.append_array(_problemas_fase(_exigencia(nome, i)))
		assert_eq(problemas.size(), 0, "C383: %s: %s" % [nome, str(problemas)])
		assert_true((nome + ".smoke.json") in leiame, "C383: %s listado no LEIAME.md" % nome)
		if alvo["tipo"] == TelaDebug.TIPO_REI:
			var campeao: int = int(alvo["campeao"])
			campeoes.append(campeao)
			assert_eq(_operador(_exigencia(nome, i_fase).get("campeao", null), "eq"), float(campeao), "C383: %s expect campeao eq %d" % [nome, campeao])
		if alvo["tipo"] == TelaDebug.TIPO_SELECAO or alvo["tipo"] == TelaDebug.TIPO_AVIARIO:
			assert_gt(int(alvo["galos"]), 1, "C383: %s semeia mais de 1 galo" % nome)
		for passo: Dictionary in _passos(nome):
			if passo.has("shots") and fase_esperada == "luta":
				var print_nome: String = str(passo.get("name", ""))
				assert_true(print_nome.begins_with("luta-") and print_nome in leiame, "C383: %s print de luta com prefixo e no LEIAME: %s" % [nome, print_nome])
	campeoes.sort()
	assert_eq(campeoes, [1, 2, 3, 4] as Array[int], "C383: as 4 variantes do Rei (viniboy, wilk, maneka, laerte) tem roteiro")


# f853 T8: o roteiro de descricao longa semeia racas validas (`racas=` do TelaDebug), toca os 3 itens da lista (centros 2x
# do quadro: x 104, y 82/218/354) e tira um print por galo
func test_roteiro_descricao_longa_semeia_racas_validas_e_toca_cada_item() -> void:
	var nome: String = "tela-selecao-descricao-longa"
	var caminho: String = str(_carregar(nome).get("path", ""))
	assert_true("&racas=" in caminho, "path com racas=")
	var racas: Array[String] = TelaDebug.racas_de(caminho.split("&racas=")[1], true)
	assert_eq(racas.size(), 3, "3 racas validas no path: %s" % str(racas))
	var toques: Array = []
	var qtd_shots: int = 0
	for passo: Dictionary in _passos(nome):
		if passo.has("tap"):
			toques.append(passo["tap"])
		if passo.has("shots"):
			qtd_shots += 1
	var ys: Array[float] = [82.0, 218.0, 354.0]
	assert_eq(toques.size(), ys.size(), "um toque por item da lista")
	for k in mini(toques.size(), ys.size()):
		assert_eq(float((toques[k] as Array)[0]), 104.0, "toque %d no x do item" % k)
		assert_eq(float((toques[k] as Array)[1]), ys[k], "toque %d no y do item" % k)
	assert_eq(qtd_shots, 3, "um print por galo")


# C2237: `tela-menu-inicial` so le chave publicada; o toque em Opcoes leva `menu.sub` a `opcoes`, e nenhum expect
# do roteiro pede a subtela `sobre` (o painel Sobre saiu do menu)
func test_C2237_menu_inicial_le_opcoes_pela_chave_publicada_e_nao_pede_sobre() -> void:
	var nome: String = "tela-menu-inicial"
	var passos: Array = _passos(nome)
	var tap_opcoes: Array[float] = TAP_MENU_CONFIGURACOES
	var i_opcoes: int = _indice_tap(nome, tap_opcoes)
	assert_gte(i_opcoes, 0, "C2237: o roteiro toca Opcoes")
	for i in _indices_expect(nome):
		var exigido: Dictionary = _exigencia(nome, i)
		for chave: Variant in exigido.keys():
			assert_true(PonteEstado.CHAVES_PUBLICADAS.has(str(chave)), "C2237: steps[%d] usa chave fora de CHAVES_PUBLICADAS: %s" % [i, str(chave)])
		assert_ne(_literal(exigido.get("menu.sub", null)), "sobre", "C2237: steps[%d] nao pede a subtela sobre (saiu com o painel)" % i)
	var pos_opcoes: Dictionary = {}
	for i in range(i_opcoes + 1, passos.size()):
		if (passos[i] as Dictionary).has("expect"):
			pos_opcoes = _exigencia(nome, i)
			break
	assert_eq(_literal(pos_opcoes.get("menu.sub", null)), PonteEstado.SUB_OPCOES, "C2237: expect pos-Opcoes le menu.sub opcoes")


# Medida de um no de cena com o estado que o alvo do TelaDebug semeia (`alvo_texto` vazio = sem estado). `abrir` abre o
# painel antes de medir: "chocadeira" (Granja.abrir_chocadeira) ou o id de uma estrutura (Granja.abrir_painel).
func _rect_de_tela(alvo_texto: String, cena: String, no_nome: String, abrir: String = "") -> Rect2:
	if alvo_texto != "":
		TelaDebug.aplicar(TelaDebug.decide(alvo_texto, true), func(_destino: String) -> void: pass)
	var raiz: Control = (load(cena) as PackedScene).instantiate() as Control
	add_child_autofree(raiz)
	await wait_seconds(1.5)
	if abrir == "chocadeira":
		raiz.call("abrir_chocadeira")
		await wait_seconds(0.3)
	elif abrir != "":
		raiz.call("abrir_painel", abrir)
		await wait_seconds(0.3)
	var no: Node = raiz.find_child(no_nome, true, false)
	if no == null or not (no is Control):
		return Rect2()
	var global: Rect2 = (no as Control).get_global_rect()
	return Rect2(global.position * ESCALA_ROTEIRO, global.size * ESCALA_ROTEIRO)


# Centros x2 dos nos das telas novas: menu (Campanha, Configuracoes), Cidade e o painel dela (Loja, LutaDeRua, Fliperama),
# granja (Alvo_poleiro, Ver galos do painel do Poleiro, Alvo_chocadeira, Recolher do painel da chocadeira) e a oferta
# (DOBRAR! = Aceitar, Recusar). Cada no e medido na cena; no ausente ou sem largura reprova.
func _centros_novos() -> Array[Vector2]:
	var medidas: Array = [
		["", CENA_MENU, "Campanha", ""],
		["", CENA_MENU, "Configuracoes", ""],
		["campanha_fim", Global.CENA_CAMPANHA, "Cidade", ""],
		["campanha_fim", Global.CENA_CAMPANHA, "Loja", ""],
		["campanha_fim", Global.CENA_CAMPANHA, "LutaDeRua", ""],
		["campanha_fim", Global.CENA_CAMPANHA, "Fliperama", ""],
		["granja", Global.CENA_GRANJA, "Alvo_poleiro", ""],
		["granja", Global.CENA_GRANJA, "Poleiro", "poleiro"],
		["granja_chocando", Global.CENA_GRANJA, "Alvo_chocadeira", ""],
		["granja_pronta", Global.CENA_GRANJA, "Recolher", "chocadeira"],
		["notificacao", Global.CENA_NOTIFICACAO, "Aceitar", ""],
		["notificacao", Global.CENA_NOTIFICACAO, "Recusar", ""],
	]
	var centros: Array[Vector2] = []
	for medida: Array in medidas:
		var rect: Rect2 = await _rect_de_tela(str(medida[0]), str(medida[1]), str(medida[2]), str(medida[3]))
		assert_gt(rect.size.x, 0.0, "medida %s/%s: no existe e tem largura" % [str(medida[1]).get_file(), str(medida[2])])
		centros.append(rect.get_center())
	return centros


# Os toques dos roteiros de tela nova caem no centro de um no medido (`_centros_novos`); os 2 toques de fuga do DOBRAR!
# sao as posicoes do botao depois de cada fuga (`Notificacao.FUGAS` x encolhimento 0,78), fora do centro medido de antes
func test_roteiros_de_tela_nova_tocam_no_centro_do_no_medido() -> void:
	var centros: Array[Vector2] = await _centros_novos()
	var fugas: Array[Vector2] = [Vector2(829.0, 143.0), Vector2(111.0, 272.0)]
	for nome: String in ["tela-campanha_mapa", "tela-granja_chocando", "tela-granja_pronta", "tela-notificacao"]:
		var toques: int = 0
		for passo: Dictionary in _passos(nome):
			if not passo.has("tap"):
				continue
			toques += 1
			var ponto: Vector2 = Vector2(float((passo["tap"] as Array)[0]), float((passo["tap"] as Array)[1]))
			assert_true(_casa_algum_centro(ponto, centros) or fugas.has(ponto), "%s: tap %s fora do centro de todo no novo" % [nome, str(ponto)])
		assert_gt(toques, 0, "%s tem tap" % nome)
