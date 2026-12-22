extends GutTest

# f853 T5: prova nos dados e nas cenas. Os galos de `dados/galos/` (lista lida do diretorio) mostram a descricao inteira,
# sem rolar, no painel da Selecao e no do Aviario; a janela da descricao e multiplo inteiro da altura de linha lida da fonte.

const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const PASTA_GALOS: String = "res://dados/galos"
const MINIMO_GALOS: int = 12
const PIOR_CASO: String = "res://dados/galos/plymouth_rock.tres"
const PIOR_CASO_MINIMO: int = 220

var _caminho_anterior: String = ""
var _galos_dados: Array[Galo] = []
var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0
var _racao: int = 0


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	_caminho_anterior = Dados.caminho_save
	_galos_dados.clear()
	_galos_dados.append_array(Dados.galos)
	Dados.caminho_save = "user://t_painel_descricao_f853.json"


func after_each() -> void:
	for caminho: String in [Dados.caminho_save, Dados.caminho_save + ".tmp"]:
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(caminho)
	Dados.caminho_save = _caminho_anterior
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos_dados)


func _caminhos_dos_galos() -> Array[String]:
	var caminhos: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			caminhos.append("%s/%s" % [PASTA_GALOS, arquivo])
	caminhos.sort()
	return caminhos


func _carrega(caminho: String) -> Galo:
	return load(caminho) as Galo


func _tela(cena: String) -> Control:
	Dados.galos.clear()
	Dados.galos.append((GaloManager.get_galo_por_raca("Shamo") as Galo).duplicate() as Galo)
	var no: Control = (load(cena) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	await wait_process_frames(3)
	return no


func _linha(texto: RichTextLabel) -> float:
	return ceilf(texto.get_theme_font("normal_font").get_height(texto.get_theme_font_size("normal_font_size"))) + float(texto.get_theme_constant("line_separation"))


func _e_multiplo(altura: float, linha: float) -> bool:
	return linha > 0.0 and fmod(altura, linha) == 0.0


# Regra por galo no painel da tela: descricao que cabe na janela aparece sem barra; maior mostra linhas inteiras na janela
# (altura multipla da linha), rolar ate o fim alcanca a ultima linha (scroll maximo = Descricao.size.y - Rolagem.size.y) e a
# barra fica dentro da placa. Devolve as falhas (uma por galo, nomeando-o) e quantos galos cairam em cada ramo.
func _confere_galos(cena: String, aberta: bool) -> Dictionary:
	var tela: Control = await _tela(cena)
	var painel: Control = tela.get_node("PainelGalo") as Control
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
	var barra: ScrollBar = rolagem.get_v_scroll_bar()
	var linha: float = _linha(texto)
	var falhas: Array[String] = []
	var cabem: int = 0
	var rolam: int = 0
	for caminho: String in _caminhos_dos_galos():
		var galo: Galo = _carrega(caminho)
		painel.call("preenche", galo)
		if aberta:
			painel.call("alternar_descricao")
		await wait_process_frames(3)
		var quem: String = "%s (%s)" % [galo.raca, caminho.get_file()]
		if not _e_multiplo(rolagem.size.y, linha):
			falhas.append("%s: Rolagem.size.y %s nao e multiplo da linha %s" % [quem, rolagem.size.y, linha])
		if texto.size.y <= rolagem.size.y:
			cabem += 1
			if barra.visible:
				falhas.append("%s: descricao cabe (%s <= %s) mas a barra aparece" % [quem, texto.size.y, rolagem.size.y])
			continue
		rolam += 1
		rolagem.scroll_vertical = 100000
		await wait_process_frames(2)
		var maximo: float = texto.size.y - rolagem.size.y
		if absf(float(rolagem.scroll_vertical) - maximo) > 1.0:
			falhas.append("%s: rolar ate o fim da %s, esperado %s (Descricao %s - Rolagem %s)" % [quem, rolagem.scroll_vertical, maximo, texto.size.y, rolagem.size.y])
		if not painel.get_global_rect().encloses(rolagem.get_global_rect()):
			falhas.append("%s: a janela da descricao %s vaza da placa %s" % [quem, rolagem.get_global_rect(), painel.get_global_rect()])
		if barra.visible and not painel.get_global_rect().encloses(barra.get_global_rect()):
			falhas.append("%s: a barra %s vaza da placa %s" % [quem, barra.get_global_rect(), painel.get_global_rect()])
	return {"falhas": falhas, "cabem": cabem, "rolam": rolam}


func _prova_laco(cena: String, onde: String) -> void:
	assert_gte(_caminhos_dos_galos().size(), MINIMO_GALOS, "a pasta %s lista ao menos %d galos (lida do diretorio)" % [PASTA_GALOS, MINIMO_GALOS])
	# Recolhida (2 linhas): os textos longos rolam ate o fim
	var resumo: Dictionary = await _confere_galos(cena, false)
	var falhas_resumo: Array = resumo["falhas"]
	assert_eq(falhas_resumo.size(), 0, "%s recolhida: %s" % [onde, falhas_resumo])
	assert_gte(int(resumo["rolam"]), 1, "%s: ao menos 1 galo passa da janela (ramo com rolagem)" % onde)
	# Aberta pelo "mais"
	var r: Dictionary = await _confere_galos(cena, true)
	var falhas: Array = r["falhas"]
	assert_eq(falhas.size(), 0, "%s aberta: %s" % [onde, falhas])
	assert_gte(int(r["cabem"]), 1, "%s: ao menos 1 galo cabe na janela (ramo sem barra)" % onde)


func test_c2271_selecao_descricao_cabe_sem_barra_ou_rola_ate_a_ultima_linha_inteira() -> void:
	await _prova_laco(CENA_SELECAO, "Selecao")


func test_c2272_aviario_descricao_cabe_sem_barra_ou_rola_ate_a_ultima_linha_inteira() -> void:
	await _prova_laco(CENA_AVIARIO, "Aviario")


func test_c2273_pior_caso_plymouth_rock_inteiro_sem_rolar_e_sem_barra_em_selecao_e_aviario() -> void:
	var galo: Galo = _carrega(PIOR_CASO)
	# 245 caracteres no HEAD; a correcao de redacao do portao T1 encurtou o texto: segue o pior caso de uma linha corrida
	# (e_galo e hell_galo tem mais caracteres, mas por 2 paragrafos; o laco do C2271/C2272 cobre os dois)
	assert_gte(galo.descricao.length(), PIOR_CASO_MINIMO, "plymouth_rock.tres segue com a descricao longa (>= %d)" % PIOR_CASO_MINIMO)
	for cena: String in [CENA_SELECAO, CENA_AVIARIO]:
		var tela: Control = await _tela(cena)
		var painel: Control = tela.get_node("PainelGalo") as Control
		painel.call("preenche", galo)
		painel.call("alternar_descricao")
		await wait_process_frames(3)
		var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
		var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
		var onde: String = cena.get_file()
		assert_lte(texto.size.y, rolagem.size.y, "%s: Descricao.size.y %s cabe em Rolagem.size.y %s" % [onde, texto.size.y, rolagem.size.y])
		var barra: ScrollBar = rolagem.get_v_scroll_bar()
		assert_false(barra.visible, "%s: barra de rolagem invisivel no pior caso" % onde)
		assert_lte(barra.max_value, rolagem.size.y + 0.001, "%s: nada para rolar no pior caso" % onde)


func test_c2274_selecao_rolagem_e_multiplo_inteiro_da_linha() -> void:
	var tela: Control = await _tela(CENA_SELECAO)
	var rolagem: ScrollContainer = tela.get_node("PainelGalo/Rolagem") as ScrollContainer
	var texto: RichTextLabel = tela.get_node("PainelGalo/Rolagem/Descricao") as RichTextLabel
	var linha: float = _linha(texto)
	assert_true(_e_multiplo(rolagem.size.y, linha), "Selecao: Rolagem.size.y %s nao e multiplo da linha %s" % [rolagem.size.y, linha])
	assert_gte(rolagem.size.y, linha, "Selecao: ao menos uma linha")


func test_c2275_aviario_rolagem_e_multiplo_inteiro_da_linha() -> void:
	var tela: Control = await _tela(CENA_AVIARIO)
	var rolagem: ScrollContainer = tela.get_node("PainelGalo/Rolagem") as ScrollContainer
	var texto: RichTextLabel = tela.get_node("PainelGalo/Rolagem/Descricao") as RichTextLabel
	var linha: float = _linha(texto)
	assert_true(_e_multiplo(rolagem.size.y, linha), "Aviario: Rolagem.size.y %s nao e multiplo da linha %s" % [rolagem.size.y, linha])
	assert_gte(rolagem.size.y, linha, "Aviario: ao menos uma linha")


func test_c2276_controle_negativo_altura_24_com_linha_14_reprova_o_multiplo() -> void:
	assert_false(_e_multiplo(24.0, 14.0), "24 nao e multiplo de 14: o helper reporta falha (altura do HEAD)")
	assert_true(_e_multiplo(28.0, 14.0), "28 e multiplo de 14: o helper aceita")
	assert_false(_e_multiplo(24.0, 0.0), "linha 0 nunca passa (degenerado)")
