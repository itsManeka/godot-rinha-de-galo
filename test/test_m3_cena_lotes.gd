extends GutTest

# M3 (desenho dos lotes): a granja instancia os doze lotes com o sprite do estado, o toque abre a ficha, escalar e roçar
# (ou ciscar) muda o estado e grava, recolher soma e grava, e as setas da camera tem alvo de dedo. Relogio injetado.

const CENA_GRANJA: String = "res://granja/Granja.tscn"
const CAMINHO: String = "user://t_m3_cena_lotes.json"
const AGORA: int = 100000
## Na janela de referencia do celular (696x278 css) um px logico vale 278/270 px css: 40 css = 39 logicos.
const ALVO_MINIMO_LOGICO: float = 39.0

var _t: int = AGORA
var _caminho_anterior: String = ""
var _relogio_anterior: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _ovos: PackedStringArray = []
var _granja: Dictionary = {}
var _fama: int = 0


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_ovos = Dados.ovos.duplicate()
	_granja = Dados.granja.duplicate(true)
	_fama = Dados.fama
	_t = AGORA
	Dados.relogio = func() -> int: return _t
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()
	Dados.galos.clear()
	for raca: String in ["Índio Combatente", "Brahma"]:
		Dados.galos.append(GaloManager.get_galo_por_raca(raca))
	Dados.fama = 5
	Dados.dinheiro = 100.0
	Dados.marca_tutorial_granja_visto()


func after_each() -> void:
	Dados.caminho_save = _caminho_anterior
	Dados.relogio = _relogio_anterior
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.ovos = _ovos
	Dados.granja = _granja
	Dados.fama = _fama
	_apaga_arquivo()


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _poe(id: String, estado: String, galo: String = "", fim: int = 0, achados: int = 0) -> void:
	Dados.granja["lotes"][id] = {"estado": estado, "galo": galo, "fim": fim, "achados": achados}


func _abre() -> Control:
	var tela: Control = (load(CENA_GRANJA) as PackedScene).instantiate()
	add_child_autofree(tela)
	await get_tree().process_frame
	await get_tree().process_frame
	return tela


func _toca(tela: Control, id: String) -> void:
	(tela.find_child("Alvo_" + id, true, false) as Button).pressed.emit()


func _desenho(tela: Control, id: String) -> String:
	var lotes: LotesCena = tela.get("lotes")
	return lotes.sprite_de(id).texture.resource_path.get_file()


func _gravado(id: String) -> Dictionary:
	var bloco: Dictionary = SaveUsuario.bloco(CAMINHO, Dados.BLOCO_GRANJA)
	return (bloco["lotes"] as Dictionary)[id]


func test_doze_lotes_com_o_sprite_do_estado() -> void:
	_poe("lote_01", LotesRegras.ESTADO_LIMPO)
	_poe("lote_02", LotesRegras.ESTADO_ACHADO)
	_poe("lote_03", LotesRegras.ESTADO_CISCANDO, "Índio Combatente", AGORA + 3600)
	_poe("lote_04", LotesRegras.ESTADO_ROCANDO, "Brahma", AGORA + 7800)
	var tela: Control = await _abre()
	var lotes: LotesCena = tela.get("lotes")
	assert_eq(lotes.vistas.size(), 12)
	assert_eq(_desenho(tela, "lote_01"), "lote_limpo.png")
	assert_eq(_desenho(tela, "lote_02"), "lote_achado.png")
	assert_eq(_desenho(tela, "lote_03"), "lote_ciscando.png")
	assert_eq(_desenho(tela, "lote_04"), "lote_rocando.png")
	assert_eq(_desenho(tela, "lote_05"), "lote_mato.png")
	assert_not_null(lotes.vistas["lote_04"]["galo"], "o galo escalado aparece no lote")
	assert_true((lotes.vistas["lote_04"]["barra"] as Panel).visible)
	assert_eq((lotes.vistas["lote_04"]["tempo"] as Label).text, "2h 10min")
	assert_eq(lotes.sprite_de("lote_01").modulate, Color.WHITE)
	assert_ne(lotes.sprite_de("lote_12").modulate, Color.WHITE, "trancado escurecido")
	assert_true((lotes.vistas["lote_12"]["placa"] as Label).visible)
	assert_string_contains((lotes.vistas["lote_12"]["placa"] as Label).text, "Fama 10")
	for bicho: Dictionary in (tela.get("quintal") as Quintal).bichos:
		assert_false((bicho["visual"] as GaloVisual).visible, "galo no lote nao passeia no quintal")


func test_o_relogio_vira_o_estado_com_a_tela_aberta() -> void:
	_poe("lote_04", LotesRegras.ESTADO_ROCANDO, "Brahma", AGORA + 10)
	var tela: Control = await _abre()
	_t = AGORA + 11
	tela.call("_process", 1.0)
	assert_eq(_desenho(tela, "lote_04"), "lote_limpo.png")
	assert_null((tela.get("lotes") as LotesCena).vistas["lote_04"]["galo"])


func test_toque_abre_a_ficha_e_rocar_grava() -> void:
	var tela: Control = await _abre()
	_toca(tela, "lote_01")
	var ficha: PainelLote = tela.get("painel_lote")
	assert_not_null(ficha)
	assert_eq(ficha.retratos.size(), 2, "um retrato por galo livre")
	(ficha.retratos["Brahma"] as Button).pressed.emit()
	assert_eq(ficha.escolhido, "Brahma")
	assert_string_starts_with(ficha.botao_acao.text, PainelLote.ROTULO_ROCAR)
	assert_not_null(ficha.botao_acao.icon)
	ficha.botao_acao.pressed.emit()
	assert_null(tela.get("painel_lote"), "comecou: a ficha fecha")
	assert_eq(_desenho(tela, "lote_01"), "lote_rocando.png")
	assert_eq(_gravado("lote_01")["estado"], LotesRegras.ESTADO_ROCANDO)
	assert_eq(_gravado("lote_01")["galo"], "Brahma")


func test_ciscar_so_com_faro() -> void:
	_poe("lote_01", LotesRegras.ESTADO_LIMPO, "", 0, 1)
	var tela: Control = await _abre()
	_toca(tela, "lote_01")
	var ficha: PainelLote = tela.get("painel_lote")
	assert_true((ficha.retratos["Brahma"] as Button).disabled, "sem Faro fica apagado")
	assert_eq(ficha.escolhido, "Índio Combatente")
	assert_eq(ficha.rotulo_faltam.text, "faltam 2")
	assert_eq(ficha.trilha[0].modulate, Color.WHITE, "achado em cor")
	assert_eq(ficha.trilha[1].modulate, PainelLote.SILHUETA, "proximo em silhueta")
	ficha.botao_acao.pressed.emit()
	assert_eq(_gravado("lote_01")["estado"], LotesRegras.ESTADO_CISCANDO)


func test_sem_galo_de_faro_a_ficha_explica_com_o_ovo() -> void:
	_poe("lote_01", LotesRegras.ESTADO_LIMPO)
	Dados.galos.remove_at(0)
	var tela: Control = await _abre()
	_toca(tela, "lote_01")
	var ficha: PainelLote = tela.get("painel_lote")
	assert_eq(ficha.rotulo_explicacao.text, PainelLote.TEXTO_SEM_FARO)
	assert_eq(ficha.icone_explicacao.texture.resource_path.get_file(), "ovo_prata_da_casa.png")
	assert_true(ficha.botao_acao.disabled)


func test_lote_trancado_nao_tem_acao() -> void:
	var tela: Control = await _abre()
	_toca(tela, "lote_12")
	var ficha: PainelLote = tela.get("painel_lote")
	assert_false(ficha.botao_acao.visible)
	assert_string_contains(ficha.rotulo_estado.text, "fama 10")


func test_tocar_o_achado_soma_grava_e_sobe_o_tesouro() -> void:
	_poe("lote_01", LotesRegras.ESTADO_ACHADO)
	var tela: Control = await _abre()
	_toca(tela, "lote_01")
	assert_null(tela.get("painel_lote"), "recolhe no proprio toque")
	assert_eq(Dados.dinheiro, 140.0)
	assert_eq(_gravado("lote_01")["estado"], LotesRegras.ESTADO_LIMPO)
	assert_eq(int(_gravado("lote_01")["achados"]), 1)
	var subindo: AchadoSubindo = tela.find_child("AchadoSubindo", true, false) as AchadoSubindo
	assert_not_null(subindo)
	assert_eq(subindo.rotulo.text, "+R$ 40")
	assert_eq(subindo.icone.texture.resource_path.get_file(), "tesouro_moedas.png")
	var antes: float = subindo.icone.position.y
	subindo.avancar(0.5)
	assert_lt(subindo.icone.position.y, antes, "sobe")
	subindo.avancar(AchadoSubindo.SEGUNDOS)
	assert_true(subindo.is_queued_for_deletion(), "some")


func test_textos_do_ganho() -> void:
	assert_eq(ArteLotes.texto_do_ganho(LotesRegras.SACO_MILHO, 25, false, 0), "+25 de milho")
	assert_eq(ArteLotes.texto_do_ganho(LotesRegras.OVO_ENTERRADO, 0, true, 0), "Ovo misterioso")
	assert_eq(ArteLotes.texto_do_ganho("reliquia:r03", 0, false, 3), "Relíquia 3/12: %s" % Reliquias.titulo(2))
	assert_eq(ArteLotes.texto_do_ganho("bugiganga:bule", 0, false, 0), "Bugiganga")
	assert_eq(ArteLotes.texto_do_tempo(7800), "2h 10min")
	assert_eq(ArteLotes.texto_do_tempo(7200), "2h")
	assert_eq(ArteLotes.texto_do_tempo(2700), "45min")


func test_setas_com_alvo_e_so_quando_ha_para_onde_ir() -> void:
	var tela: Control = await _abre()
	var rolagem: RolagemGranja = tela.get("rolagem")
	var quintal: Quintal = tela.get("quintal")
	var hud: Control = tela.find_child("Campanha", true, false) as Control
	var hud_antes: Vector2 = hud.global_position
	for seta: Button in [rolagem.seta_esquerda, rolagem.seta_direita]:
		assert_gte(seta.size.x, ALVO_MINIMO_LOGICO)
		assert_gte(seta.size.y, ALVO_MINIMO_LOGICO)
	assert_false(rolagem.seta_esquerda.visible, "no comeco nao ha para a esquerda")
	assert_true(rolagem.seta_direita.visible)
	rolagem.rolar_para(9999.0)
	assert_true(rolagem.seta_esquerda.visible)
	assert_false(rolagem.seta_direita.visible)
	assert_eq(rolagem.posicao, rolagem.maximo())
	assert_eq((quintal.get_parent() as Control).position.x, -rolagem.posicao, "o mundo rola")
	assert_eq(hud.global_position, hud_antes, "a interface fica parada")
	rolagem.rolar_para(-50.0)
	assert_eq(rolagem.posicao, 0.0)


func test_arrastar_rola_e_nao_abre_o_que_esta_embaixo() -> void:
	var tela: Control = await _abre()
	var rolagem: RolagemGranja = tela.get("rolagem")
	var aperta: InputEventMouseButton = InputEventMouseButton.new()
	aperta.button_index = MOUSE_BUTTON_LEFT
	aperta.pressed = true
	aperta.position = Vector2(400.0, 100.0)
	rolagem._input(aperta)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = Vector2(300.0, 100.0)
	rolagem._input(move)
	assert_eq(rolagem.posicao, 100.0)
	_toca(tela, "lote_01")
	assert_null(tela.get("painel_lote"), "o toque que arrastou nao abre ficha")
	var solta: InputEventMouseButton = aperta.duplicate() as InputEventMouseButton
	solta.pressed = false
	rolagem._input(solta)
	await get_tree().process_frame
	_toca(tela, "lote_01")
	assert_not_null(tela.get("painel_lote"))
	assert_false(rolagem.seta_direita.visible, "com ficha aberta a camera nao mexe")


func test_alvos_dos_lotes_e_da_ficha() -> void:
	var tela: Control = await _abre()
	for def: Dictionary in LotesRegras.LOTES:
		var alvo: Button = tela.find_child("Alvo_" + str(def["id"]), true, false) as Button
		assert_gte(alvo.size.y, ALVO_MINIMO_LOGICO)
		assert_lte(ArteLotes.centro(str(def["id"])).x + alvo.size.x / 2.0, ArteLotes.MUNDO_FIM)
	_toca(tela, "lote_01")
	await get_tree().process_frame
	var ficha: PainelLote = tela.get("painel_lote")
	var botoes: Array[Button] = [ficha.botao_fechar, ficha.botao_acao]
	for raca: String in ficha.retratos:
		botoes.append(ficha.retratos[raca])
	for botao: Button in botoes:
		assert_gte(botao.size.x, ALVO_MINIMO_LOGICO, str(botao.name))
		assert_gte(botao.size.y, ALVO_MINIMO_LOGICO, str(botao.name))
		assert_true(Rect2(Vector2.ZERO, PainelLote.TAMANHO).encloses(Rect2(botao.global_position - ficha.global_position, botao.size)), "%s cabe na ficha" % botao.name)


func test_ancoras_batem_com_o_manifesto() -> void:
	var manifesto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/granja/manifesto.json"))
	for nome: String in ArteLotes.ANCORAS:
		var ancora: Array = manifesto["arquivos"][nome + ".png"]["ancora"]
		assert_eq(ArteLotes.ANCORAS[nome], Vector2(ancora[0], ancora[1]), nome)


func test_terreno_continua_sem_emenda() -> void:
	var tira: Image = TerrenoMato.montar()
	assert_not_null(tira)
	assert_eq(tira.get_width(), TerrenoMato.LARGURA_TOTAL - TerrenoMato.EMENDA_X)
	assert_gte(float(TerrenoMato.LARGURA_TOTAL) - PecasUI.SOBRA_DO_CENARIO, ArteLotes.MUNDO_FIM, "cobre o mundo todo")


func test_alvos_de_debug() -> void:
	for texto: String in ["granja_lotes", "granja_lote_ficha", "granja_achado"]:
		var alvo: Dictionary = TelaDebug.decide(texto, true)
		assert_eq(TelaDebug.cena_do_alvo(alvo), Global.CENA_GRANJA, texto)
		assert_eq(TelaDebug.decide(texto, false), {}, "release ignora")
