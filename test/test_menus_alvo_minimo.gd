extends GutTest

# f684 T10: varredura de alvo minimo (C327), separacao e area segura (C328) em cada cena de `menus/`.
# Mede `size` dos nos instanciados (nao captura) em coordenadas da cena (descontando o deslocamento da animacao de
# entrada do no raiz). Limiares vem de `ControlesToqueConfig`; nenhum literal de tamanho aqui.

const CENAS: Array[String] = [
	"res://menus/MenuIniciar.tscn",
	"res://menus/SelecionarGalo.tscn",
	"res://menus/Aviario.tscn",
	"res://menus/Loja.tscn",
	"res://menus/ReiDosGalos.tscn",
	"res://menus/LutaConcluida.tscn",
	"res://menus/Opcoes.tscn",
	"res://menus/Apostas.tscn",
	"res://menus/PainelGalo.tscn",
]

# Area segura da UI (ADR 0006 d6): x 24-296, y 0-168.
const AREA_X_MIN: float = 24.0
const AREA_X_MAX: float = 296.0
const AREA_Y_MIN: float = 0.0
const AREA_Y_MAX: float = 168.0
# Tolerancia de ponto flutuante das medidas (com janela o raiz em stretch fracionario sai com ~1e-5 de erro); bem abaixo
# de qualquer violacao real (3,9 px de separacao continua reprovando).
const EPS: float = 0.001
# f852 D4 (docs/design/resolucao-logica/index.md:126, ADR 0011 itens 6-8): o MenuIniciar esta no quadro 480x270 inteiro (area
# 0-480 x 0-270, sem a area segura legada) com alvo fixo de 34 px (48 dp no pior caso) e 8 px entre vizinhos. Nunca
# `ControlesToqueConfig.ALVO` (24) para ele: passaria com botao de 30 px. Opcoes (T6) segue a mesma regra (`_quadro_novo`); SelecionarGalo e Aviario entram na f853 T3 (`CENAS_F853`); a Loja (T5), a LutaConcluida (T6) e o ReiDosGalos (T7) entram na f854 (`CENAS_F854`); as demais ficam na regra antiga.
const MENU_NOVO: String = "res://menus/MenuIniciar.tscn"
const OPCOES_NOVA: String = "res://menus/Opcoes.tscn"
# f853 T3: SelecionarGalo e Aviario tambem no quadro novo (a lista de galos e o rodape seguem alvo 34 / separacao 8).
const CENAS_F853: Array[String] = ["res://menus/SelecionarGalo.tscn", "res://menus/Aviario.tscn"]
# f854 T5/T6/T7: a Loja (linhas 240x40, Voltar 72x44, campo e Ok 38 de altura), a LutaConcluida (Inicio 144x48) e o ReiDosGalos (Voltar 72x44, Lutar 96x44) tambem no quadro novo.
const CENAS_F854: Array[String] = ["res://menus/Loja.tscn", "res://menus/LutaConcluida.tscn", "res://menus/ReiDosGalos.tscn"]
const ALVO_TELA_FIXA: float = 34.0
const SEPARACAO_TELA_FIXA: float = 8.0
const QUADRO_X_MAX: float = 480.0
const QUADRO_Y_MAX: float = 270.0

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.reseta_campeao()


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro


func _prepara_estado(caminho: String) -> void:
	if caminho.ends_with("ReiDosGalos.tscn"):
		Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
		Global.proximo_campeao()
	if caminho.ends_with("LutaConcluida.tscn"):
		Global.set_dados_luta(Global.resultado.GANHOU, 100.0)


func _cena(caminho: String) -> Control:
	_prepara_estado(caminho)
	var cena: PackedScene = load(caminho) as PackedScene
	assert_not_null(cena, "%s carrega" % caminho)
	var no: Control = cena.instantiate() as Control
	add_child_autofree(no)
	# Painel de Infos do MenuIniciar nasce fechado: abre para medir os botoes dele.
	var infos: Control = no.get_node_or_null("Infos") as Control
	if infos != null:
		infos.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	return no


func _interativo(no: Node) -> bool:
	return no is BaseButton or no is LineEdit or no is ItemList


func _interativos(raiz: Node) -> Array[Control]:
	var achados: Array[Control] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		if atual != raiz and _interativo(atual) and (atual as Control).is_visible_in_tree():
			achados.append(atual as Control)
		for filho: Node in atual.get_children():
			pilha.append(filho)
	return achados


func _dentro_de_rolagem(no: Node) -> bool:
	var pai: Node = no.get_parent()
	while pai != null:
		if pai is ScrollContainer:
			return true
		pai = pai.get_parent()
	return false


## Retangulo do controle em coordenadas da cena (sem o deslocamento da animacao de entrada da raiz).
func _rect_na_cena(no: Control, raiz: Control) -> Rect2:
	var global: Rect2 = no.get_global_rect()
	return Rect2(global.position - raiz.global_position, global.size)


## Regra do quadro novo (alvo 34 / separacao 8): MenuIniciar, Opcoes, Selecao, Aviario, Loja, ReiDosGalos e LutaConcluida. Unica fonte para alvo e separacao.
func _quadro_novo(caminho: String) -> bool:
	return caminho == MENU_NOVO or caminho == OPCOES_NOVA or CENAS_F853.has(caminho) or CENAS_F854.has(caminho)


func _alvo_minimo(caminho: String) -> float:
	return ALVO_TELA_FIXA if _quadro_novo(caminho) else ControlesToqueConfig.ALVO


func _atende_alvo_tela_fixa(tamanho: Vector2) -> bool:
	return tamanho.x >= ALVO_TELA_FIXA - EPS and tamanho.y >= ALVO_TELA_FIXA - EPS


func test_C327_todo_botao_campo_e_item_de_lista_tem_alvo_minimo() -> void:
	var total: int = 0
	for caminho: String in CENAS:
		var raiz: Control = await _cena(caminho)
		var alvo: float = _alvo_minimo(caminho)
		for no: Control in _interativos(raiz):
			total += 1
			var rotulo: String = "%s/%s" % [caminho.get_file(), raiz.get_path_to(no)]
			assert_gte(no.size.x, alvo - EPS, "C327: %s largura %s >= alvo %s" % [rotulo, no.size.x, alvo])
			assert_gte(no.size.y, alvo - EPS, "C327: %s altura %s >= alvo %s" % [rotulo, no.size.y, alvo])
	assert_gt(total, 0, "C327: a varredura encontrou controles interativos")


# C2224 (f852 D4): controle negativo do alvo fixo de 34 px. Um botao de 30 px (o Voltar de antes) reprova; 34 passa. So a
# constante de 34 prova o criterio de 48 dp no pior caso (o ALVO de 24 aprovaria os dois).
func test_C2224_alvo_de_34_reprova_botao_de_30_e_aprova_botao_de_34() -> void:
	assert_eq(ALVO_TELA_FIXA, 34.0, "C2224: alvo fixo da tela e 34 px (48 dp no pior caso 480x270)")
	assert_false(_atende_alvo_tela_fixa(Vector2(30, 30)), "C2224: botao de 30x30 reprova com ALVO_TELA_FIXA = 34")
	assert_true(_atende_alvo_tela_fixa(Vector2(34, 34)), "C2224: botao de 34x34 passa")
	assert_gte(30.0, ControlesToqueConfig.ALVO, "C2224: o ALVO legado (24) aprovaria o botao de 30: nao serve de criterio da tela fixa")
	var raiz: Control = await _cena(MENU_NOVO)
	for nome: String in ["Sobre", "Opcoes"]:
		var no: Control = raiz.get_node(nome) as Control
		assert_true(_atende_alvo_tela_fixa(no.size), "C2224: %s do MenuIniciar atende o alvo de 34 (%s)" % [nome, no.size])


# C2267 (f853 T3): nenhum no interativo de Selecao/Aviario sai do quadro 0-480 x 0-270; botao >= 34 de lado e >= 8 px entre irmaos.
func test_c2267_selecao_e_aviario_no_quadro_com_alvo_34_e_separacao_8() -> void:
	for caminho: String in CENAS_F853:
		var raiz: Control = await _cena(caminho)
		var controles: Array[Control] = _interativos(raiz)
		assert_gt(controles.size(), 0, "C2267: %s tem controles interativos" % caminho.get_file())
		for no: Control in controles:
			var rotulo: String = "%s/%s" % [caminho.get_file(), raiz.get_path_to(no)]
			var r: Rect2 = _rect_na_cena(no, raiz)
			assert_true(_atende_alvo_tela_fixa(no.size), "C2267: %s alvo %s >= 34" % [rotulo, no.size])
			assert_gte(r.position.x, -EPS, "C2267: %s x >= 0" % rotulo)
			assert_gte(r.position.y, -EPS, "C2267: %s y >= 0" % rotulo)
			assert_lte(r.end.x, QUADRO_X_MAX + EPS, "C2267: %s x fim <= 480" % rotulo)
			assert_lte(r.end.y, QUADRO_Y_MAX + EPS, "C2267: %s y fim <= 270" % rotulo)
		for i: int in range(controles.size()):
			for j: int in range(i + 1, controles.size()):
				if controles[i].get_parent() != controles[j].get_parent():
					continue
				var dist: float = ControlesToqueConfig.distancia_entre(_rect_na_cena(controles[i], raiz), _rect_na_cena(controles[j], raiz))
				assert_gte(dist, SEPARACAO_TELA_FIXA - EPS, "C2267: %s e %s separados %s >= 8" % [controles[i].name, controles[j].name, dist])
		raiz.queue_free()
		await get_tree().process_frame


# Retangulo DESENHADO do botao: o do Control acrescido das margens de expansao do StyleBox (normal ou focus).
func _retangulo_desenhado(botao: Control, raiz: Control, estado: String) -> Rect2:
	var estilo: StyleBox = botao.get_theme_stylebox(estado)
	return _rect_na_cena(botao, raiz).grow_individual(
		estilo.get_expand_margin(SIDE_LEFT),
		estilo.get_expand_margin(SIDE_TOP),
		estilo.get_expand_margin(SIDE_RIGHT),
		estilo.get_expand_margin(SIDE_BOTTOM)
	)


# C2378 [mutacao] (f857 T5, f862c): Voltar da Loja, Voltar de Opcoes e X (Fechar) do Sobre tem o mesmo tamanho e a mesma
# posicao na tela (1 px logico) e alvo >= 34 (ADR 0011). Compara o Control e o retangulo desenhado (normal e focus).
func test_C2378_voltar_da_loja_voltar_de_opcoes_e_fechar_do_sobre_tem_mesmo_retangulo_e_alvo_minimo() -> void:
	var alvos: Array[Array] = [
		["res://menus/Loja.tscn", "Voltar"],
		["res://menus/Opcoes.tscn", "Voltar"],
		["res://menus/MenuIniciar.tscn", "Infos/Fechar"],
	]
	var controles: Array[Rect2] = []
	var desenhados_normal: Array[Rect2] = []
	var desenhados_foco: Array[Rect2] = []
	for alvo: Array in alvos:
		var raiz: Control = await _cena(alvo[0] as String)
		var botao: Control = raiz.get_node(alvo[1] as String) as Control
		controles.append(_rect_na_cena(botao, raiz))
		desenhados_normal.append(_retangulo_desenhado(botao, raiz, "normal"))
		desenhados_foco.append(_retangulo_desenhado(botao, raiz, "focus"))
		assert_true(_atende_alvo_tela_fixa(botao.size), "C2378: %s/%s alvo %s >= 34" % [(alvo[0] as String).get_file(), alvo[1], botao.size])
		raiz.queue_free()
		await get_tree().process_frame
	for i: int in range(1, alvos.size()):
		var nome: String = "%s/%s" % [(alvos[i][0] as String).get_file(), alvos[i][1]]
		assert_almost_eq(controles[i].position.x, controles[0].position.x, 1.0, "C2378: x do Control de %s %s = x do Voltar da Loja %s" % [nome, controles[i].position.x, controles[0].position.x])
		assert_almost_eq(controles[i].position.y, controles[0].position.y, 1.0, "C2378: y do Control de %s %s = y do Voltar da Loja %s" % [nome, controles[i].position.y, controles[0].position.y])
		assert_almost_eq(controles[i].size.x, controles[0].size.x, 1.0, "C2378: largura do Control de %s %s = a do Voltar da Loja %s" % [nome, controles[i].size.x, controles[0].size.x])
		assert_almost_eq(controles[i].size.y, controles[0].size.y, 1.0, "C2378: altura do Control de %s %s = a do Voltar da Loja %s" % [nome, controles[i].size.y, controles[0].size.y])
		assert_almost_eq(desenhados_normal[i].position.x, desenhados_normal[0].position.x, 1.0, "C2378: x desenhado (normal) de %s %s = %s" % [nome, desenhados_normal[i].position.x, desenhados_normal[0].position.x])
		assert_almost_eq(desenhados_normal[i].position.y, desenhados_normal[0].position.y, 1.0, "C2378: y desenhado (normal) de %s %s = %s" % [nome, desenhados_normal[i].position.y, desenhados_normal[0].position.y])
		assert_almost_eq(desenhados_normal[i].size.x, desenhados_normal[0].size.x, 1.0, "C2378: largura desenhada (normal) de %s %s = %s" % [nome, desenhados_normal[i].size.x, desenhados_normal[0].size.x])
		assert_almost_eq(desenhados_normal[i].size.y, desenhados_normal[0].size.y, 1.0, "C2378: altura desenhada (normal) de %s %s = %s" % [nome, desenhados_normal[i].size.y, desenhados_normal[0].size.y])
		assert_almost_eq(desenhados_foco[i].size.x, desenhados_foco[0].size.x, 1.0, "C2378: largura desenhada (focus) de %s %s = %s" % [nome, desenhados_foco[i].size.x, desenhados_foco[0].size.x])
		assert_almost_eq(desenhados_foco[i].size.y, desenhados_foco[0].size.y, 1.0, "C2378: altura desenhada (focus) de %s %s = %s" % [nome, desenhados_foco[i].size.y, desenhados_foco[0].size.y])


# f857 T5 (correcao 1, item 2): o X (Fechar) do Sobre fica inteiro dentro ou inteiro fora do papel (Infos); nunca cruza a borda.
func test_x_do_sobre_fica_inteiro_dentro_do_papel_e_nao_cruza_a_borda() -> void:
	var raiz: Control = await _cena("res://menus/MenuIniciar.tscn")
	var papel: Rect2 = _rect_na_cena(raiz.get_node("Infos") as Control, raiz)
	var x: Rect2 = _retangulo_desenhado(raiz.get_node("Infos/Fechar") as Control, raiz, "normal")
	assert_true(papel.encloses(x) or not papel.intersects(x), "X do Sobre %s cruza a borda do papel %s" % [x, papel])


# f857 T5 (correcao 3, item 08-game-retest-1): o X do Sobre tem a mesma folga desenhada a esquerda e embaixo ate a borda
# interna do papel (Infos), e essa folga e >= 4 px. Papel alargado 4 px a esquerda; filhos compensados para nao mudar de lugar.
func test_f857_c2_folga_esquerda_e_inferior_do_x_do_sobre_sao_iguais_e_ao_menos_4() -> void:
	var raiz: Control = await _cena("res://menus/MenuIniciar.tscn")
	var papel: Rect2 = _rect_na_cena(raiz.get_node("Infos") as Control, raiz)
	var x: Rect2 = _retangulo_desenhado(raiz.get_node("Infos/Fechar") as Control, raiz, "normal")
	var folga_esquerda: float = x.position.x - papel.position.x
	var folga_inferior: float = papel.end.y - x.end.y
	assert_gte(folga_esquerda, 4.0 - EPS, "folga esquerda do X %s >= 4 (papel %s, X %s)" % [folga_esquerda, papel, x])
	assert_gte(folga_inferior, 4.0 - EPS, "folga inferior do X %s >= 4 (papel %s, X %s)" % [folga_inferior, papel, x])
	assert_almost_eq(folga_esquerda, folga_inferior, EPS, "folga esquerda %s = folga inferior %s do X do Sobre" % [folga_esquerda, folga_inferior])
	# O X continua no lugar comum do Voltar das irmas (24,214): o papel alargou, o X nao andou.
	assert_almost_eq(x.position.x, 24.0, EPS, "X do Sobre x %s = 24 (lugar comum do Voltar)" % x.position.x)
	assert_almost_eq(x.position.y, 214.0, EPS, "X do Sobre y %s = 214 (lugar comum do Voltar)" % x.position.y)


# C382 (f770 T13): cena nova ou alterada de `menus/` entra em CENAS; sem isso o C327 nao a varre
func test_C382_toda_cena_de_menus_esta_em_CENAS() -> void:
	var achadas: int = 0
	for arquivo: String in DirAccess.get_files_at("res://menus/"):
		if not arquivo.ends_with(".tscn"):
			continue
		achadas += 1
		assert_true(CENAS.has("res://menus/" + arquivo), "C382: res://menus/%s fora de CENAS (o C327 nao a varre)" % arquivo)
	assert_gt(achadas, 0, "C382: a pasta menus/ tem cenas")


# C382 (f770 T13): a luta (Ringue, Node2D) nao cabe em CENAS (Control); o HUD de pausa montado por codigo tem alvo minimo
func test_C382_hud_de_pausa_da_luta_tem_alvo_minimo() -> void:
	Global.set_galo_selecionado(Dados.galos[0])
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca(TelaDebug.RACA_INIMIGO))
	var ringue: Ringue = (load("res://Ringue.tscn") as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	await get_tree().process_frame
	await get_tree().process_frame
	ringue.overlay_pausa.visible = true
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_gte(regiao.size.x, ControlesToqueConfig.ALVO - EPS, "C382: area da pausa largura >= ALVO")
	assert_gte(regiao.size.y, ControlesToqueConfig.ALVO - EPS, "C382: area da pausa altura >= ALVO")
	for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
		assert_gte(botao.size.x, ControlesToqueConfig.ALVO - EPS, "C382: %s largura >= ALVO" % botao.text)
		assert_gte(botao.size.y, ControlesToqueConfig.ALVO - EPS, "C382: %s altura >= ALVO" % botao.text)
	ringue.overlay_pausa.visible = false


func test_C328_irmaos_interativos_separados_e_dentro_da_area_segura() -> void:
	var total: int = 0
	for caminho: String in CENAS:
		var raiz: Control = await _cena(caminho)
		var controles: Array[Control] = _interativos(raiz)
		for no: Control in controles:
			total += 1
			# Isento: item dentro de ScrollContainer (lista da Loja) rola para dentro da area visivel; so o
			# alvo minimo (C327) vale para ele, a posicao depende do scroll.
			if _dentro_de_rolagem(no):
				continue
			var rotulo: String = "%s/%s" % [caminho.get_file(), raiz.get_path_to(no)]
			var r: Rect2 = _rect_na_cena(no, raiz)
			# MenuIniciar (f852): quadro 480x270 inteiro; as demais seguem a area segura legada.
			var x_min: float = 0.0 if _quadro_novo(caminho) else AREA_X_MIN
			var x_max: float = QUADRO_X_MAX if _quadro_novo(caminho) else AREA_X_MAX
			var y_max: float = QUADRO_Y_MAX if _quadro_novo(caminho) else AREA_Y_MAX
			assert_gte(r.position.x, x_min - EPS, "C328: %s x >= %s" % [rotulo, x_min])
			assert_lte(r.end.x, x_max + EPS, "C328: %s x fim <= %s" % [rotulo, x_max])
			assert_gte(r.position.y, AREA_Y_MIN - EPS, "C328: %s y >= %s" % [rotulo, AREA_Y_MIN])
			assert_lte(r.end.y, y_max + EPS, "C328: %s y fim <= %s" % [rotulo, y_max])
		for i: int in range(controles.size()):
			for j: int in range(i + 1, controles.size()):
				var a: Control = controles[i]
				var b: Control = controles[j]
				if a.get_parent() != b.get_parent():
					continue
				var dist: float = ControlesToqueConfig.distancia_entre(_rect_na_cena(a, raiz), _rect_na_cena(b, raiz))
				var separacao: float = SEPARACAO_TELA_FIXA if _quadro_novo(caminho) else ControlesToqueConfig.SEPARACAO
				assert_gte(
					dist,
					separacao - EPS,
					"C328: %s e %s separados %s >= separacao %s" % [raiz.get_path_to(a), raiz.get_path_to(b), dist, separacao]
				)
	assert_gt(total, 0, "C328: a varredura encontrou controles interativos")


# C2292 (f854 T9): Loja, ReiDosGalos e LutaConcluida estao em CENAS_F854 e pela regra do quadro novo (alvo 34, separacao 8).
func test_C2292_loja_rei_e_luta_concluida_estao_no_quadro_novo_da_regra_de_alvo() -> void:
	for caminho: String in ["res://menus/Loja.tscn", "res://menus/ReiDosGalos.tscn", "res://menus/LutaConcluida.tscn"]:
		assert_true(CENAS_F854.has(caminho), "C2292: %s em CENAS_F854" % caminho)
		assert_true(_quadro_novo(caminho), "C2292: %s usa a regra do quadro novo" % caminho)
		assert_eq(_alvo_minimo(caminho), ALVO_TELA_FIXA, "C2292: %s alvo minimo = 34" % caminho)
