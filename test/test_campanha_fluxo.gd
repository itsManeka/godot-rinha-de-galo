extends GutTest

# Campanha e granja ligadas ao estado do jogador (`Dados`, `Global`), ao save e as telas novas.
# Usa um save proprio em user:// e devolve `Dados`/`Global` ao estado de antes no after_each.

const CAMINHO: String = "user://t_campanha_fluxo.json"
const AGORA: int = 2_000_000

var _caminho_anterior: String = ""
var _origem_anterior: String = ""
var _agora: int = AGORA
var campanha: CampanhaDef
var destinos: Array[String] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)
	Dados.caminho_save = CAMINHO
	_agora = AGORA
	Dados.relogio = func() -> int: return _agora
	Dados._estado_inicial()
	# `origem` da sessao (tela de onde saiu) vaza de um teste para o outro: zera e devolve no after_each
	_origem_anterior = Global.origem
	Global.origem = ""
	campanha = CampanhaDef.padrao()
	destinos.clear()


func after_each() -> void:
	Dados.relogio = Callable()
	Dados._estado_inicial()
	Global.origem = _origem_anterior
	Dados.caminho_save = _caminho_anterior
	Global.prepara_luta_de_rua()
	Global.falas_pendentes = PackedStringArray()
	Global.falas_apos_oferta = PackedStringArray()
	Global.oferta_pendente = PackedStringArray()
	Global.marcar_prologo_ao_concluir = false
	Global.feitos_luta = {}
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)


func _luta(indice: int) -> LutaDef:
	return campanha.bairros[0].lutas[indice]


## Chefe da Sarjeta (fase de 6 lutas): entrega o ovo dele (`premio_ovo`), nao uma raca.
func _chefe() -> LutaDef:
	var lutas: Array[LutaDef] = campanha.bairros[1].lutas
	return lutas[lutas.size() - 1]


## Luta de teste em memoria: ids e premios controlados, sem depender do dado da campanha.
func _luta_sintetica(id: String, premio_raca: String) -> LutaDef:
	var luta: LutaDef = LutaDef.new()
	luta.id = id
	luta.adversario = "Teste"
	luta.raca = Dados.RACA_INICIAL
	luta.cache = 1.0
	luta.premio_raca = premio_raca
	return luta


func _anota(destino: String) -> void:
	destinos.append(destino)


func _abre(caminho: String) -> Control:
	var tela: Control = (load(caminho) as PackedScene).instantiate()
	tela.set("trocar_cena", _anota)
	add_child_autofree(tela)
	return tela


func _botao(tela: Node, nome: String) -> Button:
	return tela.find_child(nome, true, false) as Button


# --- Dados ---

func test_vitoria_da_fama_uma_vez_so() -> void:
	assert_true(Dados.registra_vitoria_campanha(_luta(0)))
	assert_eq(Dados.fama, _luta(0).fama)
	assert_false(Dados.registra_vitoria_campanha(_luta(0)), "revanche nao conta de novo")
	assert_eq(Dados.fama, _luta(0).fama)
	assert_eq(Dados.lutas_vencidas, PackedStringArray([_luta(0).id]))


func test_chefe_entrega_o_ovo_dele_mesmo_com_o_poleiro_cheio() -> void:
	var chefe: LutaDef = _chefe()
	assert_eq(chefe.premio_ovo, Ovos.de_chefe("Galo Esquisito"), "o chefe da Sarjeta entrega o ovo dele")
	while not Dados.plantel_cheio():
		Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	var galos_antes: int = Dados.galos.size()
	Dados.registra_vitoria_campanha(chefe)
	assert_eq(Dados.ovos, PackedStringArray([chefe.premio_ovo]), "o ovo vai para a guarda, nao para o plantel")
	assert_eq(Dados.galos.size(), galos_antes, "poleiro cheio nao muda com o ovo")


func test_premio_de_raca_que_o_jogador_ja_tem_nao_duplica() -> void:
	var luta: LutaDef = _luta_sintetica("teste_premio_repetido", Dados.RACA_INICIAL)
	var antes: int = Dados.galos.size()
	Dados.registra_vitoria_campanha(luta)
	assert_eq(Dados.galos.size(), antes, "a raca que ja esta no plantel nao entra de novo")


func test_base_so_abre_com_a_granja_e_nao_com_a_primeira_vitoria() -> void:
	assert_eq(Global.cena_base(), Global.CENA_MENU)
	Dados.registra_vitoria_campanha(_luta(0))
	assert_eq(Global.cena_base(), Global.CENA_MENU, "a primeira vitoria nao abre a granja")
	for luta: LutaDef in campanha.bairros[2].lutas:
		Dados.registra_vitoria_campanha(luta)
	assert_eq(Global.cena_base(), Global.CENA_GRANJA, "concluir a fase da granja abre a base")


func test_progresso_e_granja_sobrevivem_ao_save() -> void:
	Dados.marca_prologo_visto()
	Dados.registra_vitoria_campanha(_luta(0))
	Dados.soma_dinheiro(500.0)
	Dados.fama = 10
	_registra_no_sindicato()
	assert_eq(Dados.melhora_estrutura(_estrutura(EstruturaDef.MILHARAL)), "", "o milharal ja nasce no nivel 1: melhora ao 2")
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	var dinheiro: float = Dados.dinheiro
	Dados._estado_inicial()
	assert_eq(Dados.fama, 0, "zerado antes de reler")
	Dados._ready()
	assert_eq(Dados.lutas_vencidas, PackedStringArray([_luta(0).id]))
	assert_eq(Dados.fama, 10, "a fama gravada e a que o teste fixou (o milharal melhorado a 2 pede 5)")
	assert_true(Dados.prologo_visto)
	assert_eq(Dados.dinheiro, dinheiro)
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.MILHARAL), 2, "a melhoria sobrevive ao save")
	assert_eq(int(Dados.granja["trabalhando"]), 1)


func test_save_antigo_sem_os_blocos_abre_com_campanha_zerada() -> void:
	var antigo: Dictionary = SaveUsuario.para_dicionario(321.0, Dados.galos, 2)
	assert_eq(SaveUsuario.grava(CAMINHO, antigo), OK)
	Dados._ready()
	assert_eq(Dados.dinheiro, 321.0)
	assert_eq(Dados.fama, 0)
	assert_eq(Dados.lutas_vencidas, PackedStringArray())
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.POLEIRO), 1)


func test_milho_produzido_com_o_jogo_fechado() -> void:
	Dados.soma_dinheiro(500.0)
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	_agora = AGORA + 2 * 3600
	assert_almost_eq(Dados.coleta_milho(), 12.0, 0.001)
	assert_almost_eq(float(Dados.granja["milho"]), 12.0, 0.001)
	assert_eq(Dados.coleta_milho(), 0.0, "coletar de novo no mesmo instante nao rende")


# Nivel 2 das estruturas so abre na fase 3 (Classe Delta)
func _registra_no_sindicato() -> void:
	Dados.introducoes_vistas.append("vila_pintinho")


func test_melhorar_estrutura_cobra_e_recusa_com_motivo() -> void:
	_registra_no_sindicato()
	var poleiro: EstruturaDef = _estrutura(EstruturaDef.POLEIRO)
	Dados.dinheiro = 0.0
	assert_ne(Dados.melhora_estrutura(poleiro), "", "sem dinheiro devolve o motivo")
	assert_eq(Dados.capacidade_plantel(), 3)
	var custo: Dictionary = poleiro.custo_do_nivel(2)
	Dados.dinheiro = float(custo["dinheiro"]) + 10.0
	Dados.fama = int(custo["fama"])
	assert_eq(Dados.melhora_estrutura(poleiro), "")
	assert_eq(Dados.dinheiro, 10.0)
	assert_eq(Dados.capacidade_plantel(), 4)


func _estrutura(id: String) -> EstruturaDef:
	for def: EstruturaDef in EstruturaDef.catalogo():
		if def.id == id:
			return def
	return null


# --- Global ---

func test_prepara_luta_da_campanha() -> void:
	var luta: LutaDef = campanha.bairros[1].lutas[2]
	Global.prepara_luta_campanha(luta)
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.CAMPANHA)
	assert_eq(Global.get_galo_inimigo().get_raca(), luta.raca)
	assert_eq(Global.nivel_ia, luta.nivel_ia)
	Global.prepara_luta_de_rua()
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.RINHA)
	assert_null(Global.luta_campanha)
	assert_eq(Global.nivel_ia, NivelIA.PADRAO)


func test_cena_com_falas() -> void:
	assert_eq(Global.cena_com_falas(PackedStringArray(), Global.CENA_RINGUE), Global.CENA_RINGUE, "sem fala: direto")
	assert_eq(Global.cena_com_falas(PackedStringArray(["A: oi"]), Global.CENA_RINGUE), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE)
	assert_eq(Global.falas_pendentes, PackedStringArray(["A: oi"]))


func test_nivel_da_ia_dos_campeoes_sobe_de_3_a_5() -> void:
	var rei: GDScript = load("res://menus/ReiDosGalos.gd")
	var niveis: Array[int] = []
	for i: int in 5:
		niveis.append(int(rei.call("nivel_do_campeao", i)))
	assert_eq(niveis, [3, 3, 4, 4, 5] as Array[int])


# --- Dialogo ---

func test_dialogo_mostra_as_falas_e_segue_para_o_destino() -> void:
	Global.cena_com_falas(PackedStringArray(["NEIDE: Primeira.", "Narração aqui."]), Global.CENA_CAMPANHA)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	var quem: Label = tela.get("rotulo_quem")
	var texto: Label = tela.get("rotulo_texto")
	assert_eq(quem.text, "NEIDE")
	assert_eq(texto.text, "Primeira.")
	assert_eq(GameState.fase, PonteEstado.FASE_DIALOGO)
	_proxima(tela)
	assert_false(quem.visible, "narracao nao mostra nome")
	assert_eq(texto.text, "Narração aqui.")
	assert_eq(destinos.size(), 0)
	_proxima(tela)
	assert_eq(destinos, [Global.CENA_CAMPANHA] as Array[String])
	assert_eq(Global.falas_pendentes.size(), 0, "as falas nao voltam numa segunda visita")


# Completa o texto que esta aparecendo e passa de fala.
func _proxima(tela: Control) -> void:
	tela.call("completar")
	tela.call("avancar")


func test_dialogo_o_primeiro_toque_completa_o_texto_e_o_segundo_avanca() -> void:
	Global.cena_com_falas(PackedStringArray(["DONA NEIDE: Primeira fala.", "Segunda."]), Global.CENA_CAMPANHA)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	var texto: Label = tela.get("rotulo_texto")
	assert_eq(texto.visible_characters, 0, "comeca sem letra nenhuma")
	tela.call("_process", 0.1)
	assert_between(texto.visible_characters, 1, texto.text.length() - 1, "letra a letra")
	tela.call("avancar")
	assert_eq(texto.visible_characters, -1, "completa")
	assert_eq(texto.text, "Primeira fala.")
	tela.call("avancar")
	assert_eq(texto.text, "Segunda.")


func test_dialogo_retrato_so_para_quem_tem_e_fundo_troca_pela_diretiva() -> void:
	Global.cena_com_falas(
		PackedStringArray(["TIGRINHO: Oi.", "@fundo:rua_noite", "Na rua.", "GALO: CÓ."]), Global.CENA_CAMPANHA, "tigrinho"
	)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	var retrato: TextureRect = tela.get("retrato")
	var contador: Label = tela.get("rotulo_contador")
	assert_true(retrato.visible, "tigrinho tem retrato")
	assert_eq(tela.get("fundo_atual"), "tigrinho")
	assert_eq(contador.text, "1/3", "a diretiva nao conta como fala")
	_proxima(tela)
	assert_eq(tela.get("fundo_atual"), "rua_noite")
	assert_eq((tela.get("rotulo_texto") as Label).text, "Na rua.")
	assert_false(retrato.visible, "narracao sem retrato")
	assert_not_null((tela.get("cenario") as TextureRect).texture)
	_proxima(tela)
	assert_true(retrato.visible, "o galo tem busto desde o M5")


func test_prologo_passa_pelas_ilustracoes_de_abertura_ate_o_titulo() -> void:
	var dialogo: GDScript = load("res://campanha/Dialogo.gd") as GDScript
	var falas: Array = dialogo.call("separar_falas", campanha.prologo, campanha.fundo_prologo)
	var ordem: Array[String] = []
	for fala: Dictionary in falas:
		if ordem.is_empty() or ordem[ordem.size() - 1] != str(fala["fundo"]):
			ordem.append(str(fala["fundo"]))
	# Esperado derivado do dado: o fundo inicial e cada diretiva `@fundo:` do prologo, sem repetir o vizinho.
	var esperado: Array[String] = [campanha.fundo_prologo]
	for bruta: String in campanha.prologo:
		if bruta.begins_with(Campanha.DIRETIVA_FUNDO):
			var id: String = bruta.trim_prefix(Campanha.DIRETIVA_FUNDO)
			if esperado[esperado.size() - 1] != id:
				esperado.append(id)
	assert_eq(ordem, esperado, "a ordem dos fundos do prologo segue as diretivas do dado")
	assert_eq(ordem.size(), 6, "prologo: celular, beco, ovo, nascimento, treino e o beco de novo")
	for id: String in ordem + [campanha.fundo_granja, campanha.bairros[0].fundo]:
		var caminho: String = dialogo.call("caminho_do_fundo", id)
		assert_true(ResourceLoader.exists(caminho), "fundo %s em %s" % [id, caminho])


func test_retratos_espelham_o_manifesto_e_cobrem_as_falas() -> void:
	var manifesto: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/retratos/manifesto.json"))
	assert_eq(Retratos.POR_NOME.size(), manifesto.size())
	for item: Dictionary in manifesto:
		assert_eq(Retratos.POR_NOME.get(item["nome"]), item["id"], str(item["nome"]))
	for luta: LutaDef in campanha.bairros[0].lutas:
		assert_not_null(Retratos.folha_do_adversario(luta.adversario), luta.adversario)


func test_dialogo_pular_vai_direto_ao_destino() -> void:
	Global.cena_com_falas(campanha.prologo, Global.CENA_CAMPANHA)
	var tela: Control = _abre(Global.CENA_DIALOGO)
	_botao(tela, "Pular").pressed.emit()
	assert_eq(destinos, [Global.CENA_CAMPANHA] as Array[String])


func test_dialogo_sem_falas_segue_sozinho() -> void:
	Global.falas_pendentes = PackedStringArray()
	Global.cena_apos_falas = Global.CENA_GRANJA
	_abre(Global.CENA_DIALOGO)
	await wait_process_frames(2)
	assert_eq(destinos, [Global.CENA_GRANJA] as Array[String])


# --- Tela da campanha ---

func test_tela_da_campanha_mostra_a_proxima_luta_e_leva_a_selecao() -> void:
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	var adversario: Label = tela.get("rotulo_adversario")
	assert_eq(adversario.text, _luta(0).adversario)
	assert_eq((tela.get("rotulo_etapa") as Label).text, "Luta 1 de %d" % campanha.bairros[0].lutas.size())
	assert_eq(GameState.fase, PonteEstado.FASE_CAMPANHA)
	_botao(tela, "Lutar").pressed.emit()
	# A luta tem falas antes (Tião): o Dialogo vem antes da selecao do galo, que e onde elas acabam
	assert_eq(destinos, [Global.CENA_DIALOGO] as Array[String])
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE, "a luta da campanha nao passa pela selecao do galo")
	assert_eq(Global.luta_campanha, _luta(0))
	assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.CAMPANHA)


func test_tela_da_campanha_marca_o_chefe() -> void:
	for luta_do_beco: LutaDef in campanha.bairros[0].lutas:
		Dados.lutas_vencidas.append(luta_do_beco.id)
	var lutas: Array[LutaDef] = campanha.bairros[1].lutas
	for i: int in lutas.size() - 1:
		Dados.lutas_vencidas.append(lutas[i].id)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	assert_eq((tela.get("rotulo_etapa") as Label).text, "CHEFE DA FASE", "a ultima luta da fase e marcada como chefe")
	assert_eq(tela.get("luta"), _chefe(), "a tela mostra o chefe da Sarjeta")


## Vence as fases 0..quantas-1 da campanha (todas as lutas de cada uma). O mapa abre com a granja (a 3a fase).
func _vence_fases(quantas: int) -> void:
	for i: int in quantas:
		for luta: LutaDef in campanha.bairros[i].lutas:
			Dados.registra_vitoria_campanha(luta)


func test_mapa_marca_atual_vencido_e_trancado() -> void:
	# So com a granja aberta a tela mostra o mapa com marcadores (antes disso e o cartaz)
	_vence_fases(3)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	var marcadores: Array = tela.get("marcadores")
	assert_eq(marcadores.size(), campanha.mapa_nomes.size())
	assert_eq(campanha.mapa_pontos.size(), campanha.mapa_nomes.size())
	assert_eq(marcadores[0]["estado"], "vencido", "Sarjeta ja vencida")
	assert_eq(marcadores[1]["estado"], "vencido", "Granja da Lenora ja vencida")
	assert_eq(marcadores[2]["estado"], "atual", "Vila Pintinho e a proxima fase")


func test_mapa_tocar_bairro_trancado_diz_por_que() -> void:
	_vence_fases(3)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	var info: Label = tela.get("rotulo_info")
	assert_false(info.visible)
	_botao(tela, "Bairro3").pressed.emit()
	assert_true(info.visible)
	assert_string_contains(info.text, "Centrão")
	assert_string_contains(info.text, "Vila Pintinho")
	_botao(tela, "Bairro6").pressed.emit()
	assert_string_contains(info.text, "Arena Alpha Zero")
	assert_string_contains(info.text, "vença o chefe")
	for i: int in campanha.mapa_nomes.size():
		var alvo: Button = _botao(tela, "Bairro%d" % i)
		assert_gte(minf(alvo.size.x, alvo.size.y), PecasUI.ALVO_MINIMO, "alvo do bairro %d" % i)


func test_tela_da_campanha_concluida_desliga_o_lutar() -> void:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	var tela: Control = _abre(Global.CENA_CAMPANHA)
	assert_true(_botao(tela, "Lutar").disabled)
	_botao(tela, "Voltar").pressed.emit()
	assert_eq(destinos, [Global.CENA_GRANJA] as Array[String])


# --- Granja ---

func test_granja_mostra_recursos_e_publica_a_fase() -> void:
	Dados.fama = 7
	var tela: Control = _abre(Global.CENA_GRANJA)
	assert_eq((tela.get("rotulo_fama") as Label).text, "7")
	assert_eq((tela.get("rotulo_milho") as Label).text, "0/40")
	assert_eq((tela.get("rotulo_plantel") as Label).text, "Galos 1/3")
	assert_eq(GameState.fase, PonteEstado.FASE_GRANJA)


func _abre_painel(tela: Control, id: String) -> Node:
	_botao(tela, "Alvo_" + id).pressed.emit()
	return tela.get("painel")


func test_granja_melhora_o_milharal_pelo_painel() -> void:
	Dados.dinheiro = 300.0
	Dados.fama = 10
	_registra_no_sindicato()
	var tela: Control = _abre(Global.CENA_GRANJA)
	var sprite: Sprite2D = tela.get("construcoes")[EstruturaDef.MILHARAL]["sprite"]
	assert_string_ends_with(sprite.texture.resource_path, "milharal_1.png", "o milharal vem no nivel 1")
	var painel: Node = _abre_painel(tela, EstruturaDef.MILHARAL)
	var botao: Button = _botao(painel, "Melhorar")
	assert_false(botao.disabled)
	assert_true(_botao(painel, "Mais").visible, "com o milharal ha vaga para mexer")
	botao.pressed.emit()
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.MILHARAL), 2)
	assert_eq(Dados.dinheiro, 100.0)
	# Estagio visual: niveis 1 e 2 usam o mesmo desenho (`ArteGranja.estagio`); o 3 troca
	assert_string_ends_with(sprite.texture.resource_path, "milharal_1.png", "nivel 2 ainda e o estagio 1")
	assert_true(_botao(painel, "Mais").visible)
	assert_true(botao.disabled, "sem dinheiro para o proximo nivel")
	assert_ne(botao.tooltip_text, "")
	assert_eq((painel.get("rotulo_motivo") as Label).text, botao.tooltip_text, "o motivo fica escrito")
	_botao(painel, "Fechar").pressed.emit()
	assert_null(tela.get("painel"), "fechar volta ao terreno")


func test_granja_construcoes_sao_tocaveis_e_o_painel_nao_cobre_a_propria() -> void:
	var tela: Control = _abre(Global.CENA_GRANJA)
	for def: EstruturaDef in EstruturaDef.catalogo():
		var alvo: Button = _botao(tela, "Alvo_" + def.id)
		assert_gte(minf(alvo.size.x, alvo.size.y), PecasUI.ALVO_MINIMO, def.id)
		assert_eq(alvo.focus_mode, Control.FOCUS_ALL, "teclado e controle chegam")
		var painel: Control = _abre_painel(tela, def.id)
		assert_false(painel.get_rect().has_point(ArteGranja.posicao(def.id)), "painel ao lado de %s" % def.id)
		assert_eq(alvo.focus_mode, Control.FOCUS_NONE, "o terreno nao recebe foco com o painel aberto")
		tela.call("fechar_painel")


func test_granja_desenha_os_galos_do_plantel_ate_seis() -> void:
	for i: int in 8:
		Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.dinheiro = 100.0
	Dados.define_trabalhando(1)
	var tela: Control = _abre(Global.CENA_GRANJA)
	var quintal: Quintal = tela.get("quintal")
	assert_eq(quintal.bichos.size(), Quintal.MAX_GALOS)
	assert_eq(quintal.trabalhadores(), 1)
	for bicho: Dictionary in quintal.bichos:
		var area: Rect2 = Quintal.AREA_MILHARAL if bool(bicho["trabalha"]) else Quintal.AREA_PASSEIO
		assert_true(area.grow(1.0).has_point(bicho["pos"]), "galo na area dele")


func test_arte_da_granja_espelha_o_manifesto() -> void:
	var manifesto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/granja/manifesto.json"))
	var arquivos: Dictionary = manifesto["arquivos"]
	for nome: String in ArteGranja.ANCORAS:
		var item: Dictionary = arquivos[nome + ".png"]
		var id: String = nome.get_slice("_", 0)
		assert_eq(ArteGranja.ANCORAS[nome], Vector2(item["ancora"][0], item["ancora"][1]), nome)
		assert_eq(ArteGranja.posicao(id), Vector2(item["posicao_480x270"][0], item["posicao_480x270"][1]), nome)
	for nivel: int in 6:
		assert_eq(ArteGranja.estagio(nivel), [0, 1, 1, 2, 2, 3][nivel], "nivel %d" % nivel)


func test_granja_poe_galo_para_trabalhar_so_se_sobrar_um_para_lutar() -> void:
	Dados.dinheiro = 100.0
	var tela: Control = _abre(Global.CENA_GRANJA)
	var painel: Node = _abre_painel(tela, EstruturaDef.MILHARAL)
	var mais: Button = _botao(painel, "Mais")
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 0, "galo unico nao trabalha")
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "livre para lutar")
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 1)
	mais.pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 1)
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "Sem vaga")
	assert_eq((painel.get("rotulo_trabalhando") as Label).text, "1/1")
	assert_eq((tela.get("quintal") as Quintal).trabalhadores(), 1, "o galo desenhado vai para o milharal")
	_botao(painel, "Menos").pressed.emit()
	assert_eq(int(Dados.granja["trabalhando"]), 0)


func test_granja_avisa_do_milho_colhido_ao_abrir() -> void:
	Dados.dinheiro = 100.0
	Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.define_trabalhando(1)
	_agora = AGORA + 3600
	var tela: Control = _abre(Global.CENA_GRANJA)
	assert_string_contains((tela.get("rotulo_mensagem") as Label).text, "6 de milho")
	assert_eq((tela.get("rotulo_milho") as Label).text, "6/40")


func test_granja_painel_mostra_o_custo_completo_dentro_da_placa() -> void:
	Dados.dinheiro = 1000.0
	Dados.fama = 12
	_registra_no_sindicato()
	Dados.melhora_estrutura(_estrutura(EstruturaDef.POLEIRO))
	var tela: Control = _abre(Global.CENA_GRANJA)
	var painel: Control = _abre_painel(tela, EstruturaDef.POLEIRO)
	await wait_process_frames(2)
	var custo: Dictionary = _estrutura(EstruturaDef.POLEIRO).custo_do_nivel(3)
	assert_gt(float(custo["milho"]), 0.0, "fixture: nivel com custo em milho")
	assert_eq((painel.get("rotulo_custo_dinheiro") as Label).text, str(int(float(custo["dinheiro"]))))
	assert_eq((painel.get("rotulo_custo_milho") as Label).text, str(int(float(custo["milho"]))))
	assert_eq((painel.get("rotulo_custo_fama") as Label).text, "fama %d" % int(custo["fama"]))
	for filho: Node in painel.get_children():
		var no: Control = filho as Control
		if no.visible:
			assert_true(Rect2(Vector2.ZERO, painel.size).encloses(no.get_rect()), "dentro da placa: %s %s" % [no, no.get_rect()])


func test_granja_leva_aos_destinos() -> void:
	var tela: Control = _abre(Global.CENA_GRANJA)
	_botao(tela, "Campanha").pressed.emit()
	# Poleiro e Banca: pelo toque na propria construcao
	for par: Array in [[EstruturaDef.POLEIRO, "Poleiro"], [EstruturaDef.BANCA, "Banca"]]:
		var painel: Node = _abre_painel(tela, str(par[0]))
		_botao(painel, str(par[1])).pressed.emit()
		tela.call("fechar_painel")
	_botao(tela, "Menu").pressed.emit()
	assert_eq(destinos, [
		Global.CENA_CAMPANHA, "res://menus/Aviario.tscn", "res://menus/Loja.tscn", Global.CENA_MENU,
	] as Array[String])
	# A luta de rua saiu da granja: mora na Cidade, no mapa
	assert_null(tela.find_child("LutaDeRua", true, false), "a granja nao leva mais a luta de rua")


# --- Menu, selecao, resultado e loja ---

func test_menu_campanha_abre_o_prologo_so_na_primeira_vez() -> void:
	var menu: Control = (load(Global.CENA_MENU) as PackedScene).instantiate()
	add_child_autofree(menu)
	var botao: Button = menu.get("botao_campanha")
	assert_eq(botao.text, "Novo jogo", "sem prologo visto o botao diz Novo jogo")
	# Sem protagonista escolhido, a escolha vem antes do prologo; as falas ja ficam prontas para depois dela
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_PROTAGONISTA, "sem protagonista: escolha primeiro")
	assert_false(Dados.prologo_visto, "o clique nao grava o prologo como visto")
	assert_true(Global.marcar_prologo_ao_concluir, "o prologo so marca como visto ao concluir")
	# Com protagonista, o destino e o dialogo do prologo, que segue para a campanha
	Dados.protagonista = "m"
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_CAMPANHA)
	assert_false(Dados.prologo_visto, "prologo so visto quando termina")
	# Concluir o dialogo grava o prologo como visto
	var tela: Control = _abre(Global.CENA_DIALOGO)
	tela.call("concluir")
	assert_true(Dados.prologo_visto, "Dialogo.concluir grava o prologo")
	assert_false(Global.marcar_prologo_ao_concluir, "a marca e consumida ao concluir")
	assert_eq(destinos.back(), Global.CENA_CAMPANHA)
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_CAMPANHA, "prologo ja visto: direto")
	Dados.registra_vitoria_campanha(_luta(0))
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_DIALOGO, "a primeira vitoria nao abre a granja: a introducao da Sarjeta vem antes da campanha")
	for luta: LutaDef in campanha.bairros[2].lutas:
		Dados.registra_vitoria_campanha(luta)
	assert_eq(menu.call("destino_da_campanha"), Global.CENA_GRANJA, "granja aberta: a base")


func test_telas_montadas_por_codigo_cobrem_a_janela_e_centram_no_quadro() -> void:
	var janela: Window = get_tree().root
	var tamanho_antes: Vector2i = janela.size
	var forcada_antes: int = MundoSubViewport.forcada
	MundoSubViewport.forcada = MundoSubViewport.Variante.A
	janela.size = Vector2i(1392, 556)
	Global.cena_com_falas(PackedStringArray(["A: oi", "B: tchau"]), Global.CENA_CAMPANHA)
	for caminho: String in [Global.CENA_GRANJA, Global.CENA_CAMPANHA, Global.CENA_DIALOGO]:
		var tela: Control = _abre(caminho)
		var visivel: Rect2 = Quadro.area_visivel()
		assert_gt(visivel.size.x, PecasUI.QUADRO.x, "%s: janela mais larga que o quadro (fixture)" % caminho)
		assert_eq(tela.position, Quadro.retangulo_seguro().position, "%s: raiz no retangulo seguro" % caminho)
		assert_eq((tela.get_node("Fundo") as Control).get_global_rect(), visivel, "%s: fundo cobre a janela" % caminho)
		if caminho == Global.CENA_DIALOGO:
			var avancar: Button = tela.get("botao_avancar")
			assert_eq(avancar.get_global_rect(), visivel, "o toque fora do quadro tambem avanca")
	MundoSubViewport.forcada = forcada_antes
	janela.size = tamanho_antes


func test_selecao_da_campanha_nao_cobra_entrada_e_passa_pelas_falas() -> void:
	Global.prepara_luta_campanha(_luta(0))
	var selecao: Control = (load(Global.CENA_SELECAO) as PackedScene).instantiate()
	add_child_autofree(selecao)
	var antes: float = Dados.dinheiro
	var destino: String = selecao.call("prepara_batalha")
	assert_eq(Dados.dinheiro, antes, "a luta da campanha nao cobra entrada")
	assert_eq(destino, Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_RINGUE)
	assert_eq(selecao.get_script().call("destino_de_volta"), Global.CENA_CAMPANHA)


func _resultado(resultado: Variant, pote: float, feitos: Dictionary) -> Control:
	Global.set_dados_luta(resultado, pote)
	Global.feitos_luta = feitos
	var tela: Control = (load("res://menus/LutaConcluida.tscn") as PackedScene).instantiate()
	add_child_autofree(tela)
	return tela


func test_vitoria_na_campanha_paga_registra_e_abre_a_granja() -> void:
	var luta: LutaDef = _luta(0)
	Global.prepara_luta_campanha(luta)
	var antes: float = Dados.dinheiro
	var bal: Balanceamento = Balanceamento.padrao()
	var tela: Control = _resultado(Global.resultado.GANHOU, 100.0, {"duracao": 60.0})
	assert_almost_eq(Dados.dinheiro, antes + luta.cache + 100.0 * bal.gorjeta_base, 0.001)
	assert_eq(Dados.lutas_vencidas, PackedStringArray([luta.id]))
	assert_string_contains((tela.get("detalhe") as Label).text, "Fama +%d" % luta.fama)
	# A fase do beco fecha com a primeira vitoria: encerramento + introducao da Sarjeta, e a granja segue fechada
	assert_eq(tela.get("destino"), Global.CENA_DIALOGO)
	assert_eq(Global.cena_apos_falas, Global.CENA_CAMPANHA, "granja ainda fechada: volta para a campanha")
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, true, true, Dados.lutas_feitas(), Dados.introducoes_vistas, false
	)
	assert_eq(Global.falas_pendentes, roteiro["falas"] as PackedStringArray, "falas: adversario, encerramento e introducao")
	assert_false(Global.falas_pendentes.is_empty())
	assert_eq(roteiro["intro"], "sarjeta", "a introducao da Sarjeta entra nas falas")


func test_detalhe_com_todos_os_feitos_e_fama_nao_passa_do_botao() -> void:
	Global.prepara_luta_campanha(_chefe())
	var feitos: Dictionary = {
		"duracao": 5.0, "virada": true, "pesados": 12, "esquivas": 12,
	}
	var tela: Control = _resultado(Global.resultado.GANHOU, 100.0, feitos)
	await wait_process_frames(2)
	var detalhe: Label = tela.get("detalhe")
	assert_string_contains(detalhe.text, "Fama +%d" % _chefe().fama)
	assert_lte(detalhe.get_line_count(), 3, "tres linhas no maximo: %s" % detalhe.text)
	var altura: float = detalhe.get_line_count() * (detalhe.get_line_height() + detalhe.get_theme_constant("line_spacing"))
	assert_lte(altura, detalhe.size.y + 1.0, "as linhas cabem na caixa: %s" % detalhe.text)
	assert_lte(detalhe.get_rect().end.y, (tela.get("botao_voltar") as Button).position.y, "nao encosta no botao")


func test_revanche_vencida_paga_mas_nao_da_fama_de_novo() -> void:
	var luta: LutaDef = _luta(0)
	Dados.registra_vitoria_campanha(luta)
	var fama: int = Dados.fama
	Global.prepara_luta_campanha(luta)
	var antes: float = Dados.dinheiro
	var tela: Control = _resultado(Global.resultado.GANHOU, 0.0, {})
	assert_eq(Dados.fama, fama)
	assert_almost_eq(Dados.dinheiro, antes + luta.cache, 0.001)
	assert_false((tela.get("detalhe") as Label).text.contains("Fama"))


func test_derrota_na_campanha_nao_paga_e_volta_para_a_campanha() -> void:
	Global.prepara_luta_campanha(_luta(0))
	var antes: float = Dados.dinheiro
	for resultado: Variant in [Global.resultado.PERDEU, Global.resultado.EMPATE]:
		var tela: Control = _resultado(resultado, 100.0, {})
		assert_eq(Dados.dinheiro, antes)
		assert_eq(Dados.lutas_vencidas.size(), 0)
		assert_eq(tela.get("destino"), Global.CENA_CAMPANHA)


func test_ultima_luta_leva_ao_epilogo_aos_creditos_e_ao_mapa() -> void:
	var ultimo: BairroDef = campanha.bairros[campanha.bairros.size() - 1]
	var final: LutaDef = ultimo.lutas[ultimo.lutas.size() - 1]
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if luta != final:
				Dados.lutas_vencidas.append(luta.id)
	Global.prepara_luta_campanha(final)
	_resultado(Global.resultado.GANHOU, 0.0, {})
	assert_true(Global.falas_pendentes.has(ultimo.encerramento_vitoria[1]))
	assert_eq(Global.oferta_unico_botao, "Desinstalar")
	assert_eq(Global.cena_apos_oferta, Global.CENA_CREDITOS)
	assert_eq(Global.cena_apos_creditos, Global.CENA_CAMPANHA)
	assert_eq(Global.falas_apos_creditos, ultimo.falas_apos_creditos)
	Global.oferta_unico_botao = ""
	Global.falas_apos_creditos = PackedStringArray()


func test_resultado_da_luta_de_rua_volta_para_a_base() -> void:
	Global.prepara_luta_de_rua()
	var tela: Control = _resultado(Global.resultado.PERDEU, 0.0, {})
	assert_eq(tela.get("destino"), Global.CENA_MENU)
	Dados.registra_vitoria_campanha(_luta(0))
	tela = _resultado(Global.resultado.PERDEU, 0.0, {})
	assert_eq(tela.get("destino"), Global.CENA_MENU, "granja ainda fechada: a base e o menu")
	for luta: LutaDef in campanha.bairros[2].lutas:
		Dados.registra_vitoria_campanha(luta)
	tela = _resultado(Global.resultado.PERDEU, 0.0, {})
	assert_eq(tela.get("destino"), Global.CENA_GRANJA, "com a granja aberta a base e a granja")


func test_ringue_da_campanha_manda_o_resultado_com_os_feitos() -> void:
	Global.prepara_luta_campanha(_luta(0))
	Global.set_galo_selecionado(Dados.galos[0])
	var ringue: Node = (load(Global.CENA_RINGUE) as PackedScene).instantiate()
	add_child_autofree(ringue)
	ringue.set("resultado_luta", Global.resultado.PERDEU)
	assert_eq(ringue.call("prepara_destino"), "res://menus/LutaConcluida.tscn")
	assert_eq(Global.get_resultado_luta(), Global.resultado.PERDEU)
	assert_true(Global.feitos_luta.has("duracao"))
	assert_eq(ringue.get_script().call("cena_de_saida"), Global.CENA_CAMPANHA)


func test_loja_so_vende_racao_com_o_desconto_da_banca_e_poleiro_cheio_nao_muda_nada() -> void:
	# Decisao 9 do roteiro: a loja nao vende galo pronto (ele choca de ovo); a racao segue com o desconto da banca
	while not Dados.plantel_cheio():
		Dados.galos.append(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	Dados.dinheiro = 99999.0
	(Dados.granja["niveis"] as Dictionary)[EstruturaDef.BANCA] = 2
	var loja: Control = (load("res://menus/Loja.tscn") as PackedScene).instantiate()
	add_child_autofree(loja)
	var bal: Balanceamento = Balanceamento.padrao()
	assert_eq(loja.call("preco_da_racao"), Dados.preco_na_banca(bal.preco_racao))
	assert_lt(Dados.preco_na_banca(bal.preco_racao), bal.preco_racao, "com o desconto da banca")
	var antes: int = Dados.galos.size()
	assert_false(loja.has_method("_on_Galo_button_down"), "sem compra de galo pronto")
	assert_eq(Dados.galos.size(), antes, "poleiro cheio: nada muda")
	assert_eq(Dados.dinheiro, 99999.0)
