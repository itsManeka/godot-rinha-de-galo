extends GutTest

# Revisao do M3: galo no lote continua lutando, plantel com raca repetida, achado sem lugar nao se perde, banca so vende
# o que a historia ja apresentou, tempo curto so nos passos do tutorial, IA contra o Canto e a Conexao no Rei dos Galos.

const CAMINHO: String = "user://t_m3_revisao.json"
const CENA_GRANJA: String = "res://granja/Granja.tscn"
const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const TREZE: String = "Índio Combatente"
const AGORA: int = 10 * 86400 + 43200
const DELTA: float = 1.0 / 60.0

var _t: int = AGORA
var _caminho_anterior: String = ""
var _relogio_anterior: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _fama: int = 0
var _granja: Dictionary = {}
var _global: Array = []
var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_vencidas = Dados.lutas_vencidas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_fama = Dados.fama
	_granja = Dados.granja.duplicate(true)
	_global = [
		Global.get_galo_selecionado(), Global.get_galo_inimigo(), Global.get_tipo_luta_iniciado(),
		Global.luta_campanha, Global.nivel_ia, Global.campeao, Global.get_resultado_luta(),
	]
	_t = AGORA
	Dados.relogio = func() -> int: return _t
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()
	Global.feitos_luta = {}
	Global.conexao_da_luta = {}


func after_each() -> void:
	Lutador.sem_visual = _sem_visual
	Dados.caminho_save = _caminho_anterior
	Dados.relogio = _relogio_anterior
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.lutas_vencidas = _vencidas
	Dados.ovos = _ovos
	Dados.fama = _fama
	Dados.granja = _granja
	Global.set_galo_selecionado(_global[0])
	Global.set_galo_inimigo(_global[1])
	Global.set_tipo_luta_iniciado(_global[2])
	Global.luta_campanha = _global[3]
	Global.nivel_ia = _global[4]
	Global.campeao = _global[5]
	Global.set_dados_luta(_global[6], 0.0)
	Global.feitos_luta = {}
	Global.conexao_da_luta = {}
	_apaga_arquivo()


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


## Vence (no save) as fases dadas.
func _conclui(bairros: PackedStringArray) -> void:
	var ids: PackedStringArray = []
	for id_bairro: String in bairros:
		for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro).lutas:
			ids.append(luta.id)
	Dados.lutas_vencidas = ids


func _granja_ganha() -> void:
	_conclui(PackedStringArray(["beco", "sarjeta", "granja_lenora"]))


func _soma_galo(raca: String) -> void:
	Dados.galos.append(GaloManager.get_galo_por_raca(raca))


func _abre_cena(caminho: String) -> Control:
	var tela: Control = (load(caminho) as PackedScene).instantiate()
	add_child_autofree(tela)
	await get_tree().process_frame
	await get_tree().process_frame
	return tela


# --- 1. Galo no lote continua lutando ---

func test_galo_no_lote_continua_podendo_lutar_na_rua_e_na_campanha() -> void:
	_granja_ganha()
	assert_eq(Dados.roca_lote("lote_01", TREZE), "", "o Treze vai roçar")
	var treze: Galo = Dados.galos[0]
	for tipo: Variant in [Global.tipo_luta.RINHA, Global.tipo_luta.CAMPANHA]:
		if tipo == Global.tipo_luta.CAMPANHA:
			Global.prepara_luta_campanha(Campanha.proxima_luta(CampanhaDef.padrao(), Dados.lutas_feitas()))
		else:
			Global.prepara_luta_de_rua()
		var selecao: Control = await _abre_cena(CENA_SELECAO)
		selecao.call("_on_GridGalos_selecionou", treze)
		assert_false((selecao.get("botao_batalhar") as Button).disabled, "Batalhar ligado (%s)" % tipo)
		assert_not_null(selecao.call("prepara_batalha"), "a luta comeca (%s)" % tipo)
		assert_eq(Global.get_galo_selecionado(), treze, "com o galo que esta no lote")
	assert_eq(str(Dados.lotes()["lote_01"]["galo"]), TREZE, "o trabalho segue")


func test_racas_repetidas_sao_galos_separados_nos_lotes() -> void:
	_granja_ganha()
	_soma_galo("American Game")
	_soma_galo("American Game")
	assert_eq(LotesRegras.chaves(Dados.galos), PackedStringArray([TREZE, "American Game", "American Game#2"]), "chaves")
	assert_eq(Dados.roca_lote("lote_01", "American Game"), "", "o primeiro roça")
	assert_eq(Dados.roca_lote("lote_02", "American Game"), LotesRegras.MOTIVO_GALO_OCUPADO, "o mesmo nao pega outro")
	assert_eq(Dados.roca_lote("lote_02", "American Game#2"), "", "o segundo da raca esta livre")
	assert_eq(Dados.galos_nos_lotes(), 2, "dois galos ocupados, um livre")
	var tela: Control = await _abre_cena(CENA_GRANJA)
	var lotes: LotesCena = tela.get("lotes")
	assert_eq(lotes.escalados(), PackedStringArray(["American Game", "American Game#2"]), "um galo em cada lote")
	var visiveis: int = 0
	for bicho: Dictionary in (tela.get("quintal") as Quintal).bichos:
		visiveis += 1 if (bicho["visual"] as GaloVisual).visible else 0
	assert_eq(visiveis, 1, "so o livre passeia no quintal")


func test_banca_nao_vende_duas_vezes_a_raca_de_um_ovo_por_chocar() -> void:
	_granja_ganha()
	Dados.dinheiro = 5000.0
	assert_eq(Dados.compra_ovo_familia(Familias.DA_GRANJA), "", "primeiro ovo")
	assert_eq(Dados.poe_para_chocar(0), "", "um na chocadeira")
	assert_eq(Dados.compra_ovo_familia(Familias.DA_GRANJA), "", "segundo ovo")
	assert_eq(Dados.compra_ovo_familia(Familias.DA_GRANJA), "", "terceiro ovo")
	assert_eq(Array(Dados.ovos), ["familia:da_granja:Plymouth Rock", "familia:da_granja:Leghorn"], "racas diferentes")
	assert_eq(Dados.compra_ovo_familia(Familias.DA_GRANJA), BancaRegras.MOTIVO_SEM_OVO, "esgotou a familia")


# --- 2. Achado sem lugar nao se perde ---

func _poe_achado(id: String, achados: int) -> void:
	Dados.granja["lotes"][id] = {"estado": LotesRegras.ESTADO_ACHADO, "galo": "", "fim": 0, "achados": achados}


func test_saco_de_milho_sem_espaco_fica_no_chao() -> void:
	_granja_ganha()
	var teto: float = GranjaRegras.capacidade_milho(Dados.granja, EstruturaDef.catalogo())
	for milho: float in [teto, teto - LotesRegras.VALOR_SACO_MILHO + 1.0]:
		_poe_achado("lote_02", 0)
		Dados.granja["milho"] = milho
		var feito: Dictionary = Dados.recolhe_achado("lote_02")
		var falta: int = int(milho + LotesRegras.VALOR_SACO_MILHO - teto)
		assert_eq(str(feito["motivo"]), Dados.MOTIVO_PAIOL % falta, "diz quanto liberar (%d)" % int(milho))
		assert_eq(str(Dados.lotes()["lote_02"]["estado"]), LotesRegras.ESTADO_ACHADO, "continua no chao")
		assert_eq(int(Dados.lotes()["lote_02"]["achados"]), 0, "nada saiu da lista")
		assert_eq(float(Dados.granja["milho"]), milho, "milho igual")
	Dados.granja["milho"] = teto - LotesRegras.VALOR_SACO_MILHO
	assert_eq(str(Dados.recolhe_achado("lote_02")["achado"]), LotesRegras.SACO_MILHO, "com lugar, recolhe")
	assert_eq(float(Dados.granja["milho"]), teto, "o saco inteiro entrou")


func test_ovo_enterrado_sem_vaga_fica_no_chao() -> void:
	_granja_ganha()
	_poe_achado("lote_03", 1)
	for i: int in Ovos.MAX_GUARDADOS:
		Dados.ovos.append(Ovos.MISTERIOSO)
	assert_eq(str(Dados.recolhe_achado("lote_03")["motivo"]), Dados.MOTIVO_OVOS, "diz o que liberar")
	assert_eq(int(Dados.lotes()["lote_03"]["achados"]), 1, "o ovo continua la")
	Dados.ovos.remove_at(0)
	assert_eq(str(Dados.recolhe_achado("lote_03")["achado"]), LotesRegras.OVO_ENTERRADO, "com vaga, recolhe")
	assert_eq(Dados.ovos.size(), Ovos.MAX_GUARDADOS, "o ovo entrou")


# --- 3. A banca so vende o que a historia ja apresentou ---

const NA_GRANJA: Array = [
	"Asil", "Brahma", "Canela-Preta", "Índio Combatente", "Leghorn", "Plymouth Rock", "Polonesa", "Rhode Island Red",
	"Peloco",
]


func _apresentadas() -> Array:
	var lista: Array = Array(Dados.racas_apresentadas())
	var comuns: PackedStringArray = GaloManager.racas_comuns()
	lista = lista.filter(func(raca: String) -> bool: return comuns.has(raca))
	lista.sort()
	return lista


func _raca_na_vitrine(familia: String) -> String:
	for linha: Dictionary in Dados.vitrine_da_banca():
		if str(linha["familia"]) == familia:
			return str(linha["raca"])
	return ""


func test_apresentadas_com_a_granja_recem_ganha() -> void:
	_granja_ganha()
	var esperado: Array = NA_GRANJA.duplicate()
	esperado.sort()
	assert_eq(_apresentadas(), esperado, "sem Shamo, American Game e Indio Gigante")
	assert_eq(_raca_na_vitrine(Familias.MESTRES_DO_ORIENTE), "Asil", "Asil entrou na fase 1; Shamo ainda nao")
	assert_eq(_raca_na_vitrine(Familias.TURMA_DO_ESPORTE), "", "Turma do Esporte em breve")
	_soma_galo("Brahma")
	assert_eq(_raca_na_vitrine(Familias.PESOS_PESADOS), "", "Indio Gigante ainda nao")


func test_apresentadas_depois_da_vila_e_com_tudo_concluido() -> void:
	_conclui(PackedStringArray(["beco", "sarjeta", "granja_lenora", "vila_pintinho", "centrao", "estrada_velha", "baixada_metal", "arena_alpha_zero", "torre_tigrinho"]))
	var comuns: Array = Array(GaloManager.racas_comuns()).filter(
		func(raca: String) -> bool: return not GaloManager.get_galo_por_raca(raca).so_no_ninhal
	)
	comuns.sort()
	assert_eq(_apresentadas(), comuns, "depois da Torre toda raca comum fora do ninhal ja apareceu")
	_soma_galo("Asil")
	assert_eq(_raca_na_vitrine(Familias.MESTRES_DO_ORIENTE), "Shamo", "Shamo a venda")
	_soma_galo("Brahma")
	assert_eq(_raca_na_vitrine(Familias.PESOS_PESADOS), "Índio Gigante", "Indio Gigante a venda")


func test_no_comeco_so_o_prologo_e_raca_enfrentada_entra_antes_do_fim_da_fase() -> void:
	assert_eq(_apresentadas(), ["Rhode Island Red", TREZE] if "Rhode Island Red" < TREZE else [TREZE, "Rhode Island Red"], "prologo")
	_granja_ganha()
	Dados.lutas_vencidas.append("vila_kelly")
	assert_true(Dados.racas_apresentadas().has("American Game"), "enfrentou a Kelly no meio da Vila")
	assert_false(Dados.racas_apresentadas().has("Shamo"), "Shamo so depois da Vila")


func test_toda_raca_comum_do_catalogo_tem_fase_de_entrada() -> void:
	for raca: String in GaloManager.racas_comuns():
		var do_ninhal: bool = GaloManager.get_galo_por_raca(raca).so_no_ninhal
		assert_eq(BancaRegras.FASE_DE_ENTRADA.has(raca), not do_ninhal, "%s: fase de entrada (ninhal nao tem)" % raca)


# --- 4. Tempo curto so nos passos do tutorial ---

func _granja_com_tutorial() -> Control:
	_granja_ganha()
	Dados.fama = 5
	_soma_galo("Brahma")
	return await _abre_cena(CENA_GRANJA)


func _restam(id: String) -> int:
	return int(Dados.lotes()[id]["fim"]) - _t


func _rocar_pela_ficha(tela: Control, id: String, raca: String) -> void:
	tela.call("abrir_lote", id)
	tela.call("_ao_rocar", raca)


func test_outro_lote_com_o_tutorial_ativo_leva_o_tempo_da_tabela() -> void:
	var tela: Control = await _granja_com_tutorial()
	assert_not_null(tela.get("tutorial"), "tutorial ativo")
	_rocar_pela_ficha(tela, "lote_02", "Brahma")
	assert_eq(_restam("lote_02"), LotesRegras.segundos_rocar(2, Familias.PESOS_PESADOS), "tempo cheio")


func test_lote_1_no_passo_do_tutorial_leva_segundos() -> void:
	var tela: Control = await _granja_com_tutorial()
	(tela.get("tutorial") as TutorialGranja).passo = TutorialGranja.Passo.ROCAR
	_rocar_pela_ficha(tela, "lote_01", "Brahma")
	assert_eq(_restam("lote_01"), TutorialGranja.SEGUNDOS_DE_TUTORIAL, "tempo curto")


func test_pular_com_a_ficha_aberta_volta_ao_tempo_da_tabela() -> void:
	var tela: Control = await _granja_com_tutorial()
	(tela.get("tutorial") as TutorialGranja).passo = TutorialGranja.Passo.ROCAR
	tela.call("abrir_lote", "lote_01")
	var ficha: PainelLote = tela.get("painel_lote")
	assert_eq(ficha.duracao_fixa, TutorialGranja.SEGUNDOS_DE_TUTORIAL, "a ficha anuncia o tempo curto")
	tela.call("_encerra_tutorial", true)
	assert_eq(ficha.duracao_fixa, 0, "pulou: a ficha volta a tabela")
	assert_false(ficha.botao_acao.text.contains("(%s)" % ArteLotes.texto_do_tempo(4)), ficha.botao_acao.text)
	tela.call("_ao_rocar", "Brahma")
	assert_eq(_restam("lote_01"), LotesRegras.segundos_rocar(1, Familias.PESOS_PESADOS), "tempo cheio")


# --- 5. A guia nao cobre o alvo nem fica atras dos botoes ---

func test_guia_nao_cobre_o_alvo_nem_fica_sob_os_botoes_em_nenhum_passo() -> void:
	# Sem ovo o passo de chocar e saltado
	Dados.ovos.append(Ovos.MISTERIOSO)
	var tela: Control = await _granja_com_tutorial()
	var guia: GuiaGranja = tela.get("guia")
	var tutorial: TutorialGranja = tela.get("tutorial")
	var botoes: Array[Control] = []
	for nome: String in ["Menu", "Campanha"]:
		botoes.append(tela.find_child(nome, true, false) as Control)
	for passo: int in [
		TutorialGranja.Passo.MILHARAL, TutorialGranja.Passo.CHOCAR, TutorialGranja.Passo.ROCAR,
	]:
		tutorial.passo = passo as TutorialGranja.Passo
		if tutorial.no_lote():
			tela.call("_ir_ao_primeiro_lote")
			(tela.get("rolagem") as RolagemGranja).rolar_para(
				ArteLotes.centro(TutorialGranja.LOTE).x - PecasUI.QUADRO.x * 0.3
			)
			await get_tree().process_frame
		tela.call("_mostra_passo_do_tutorial")
		var alvo: Rect2 = tela.call("_area_do_alvo", tutorial.alvo())
		assert_true(alvo.size != Vector2.ZERO, "passo %d tem alvo" % passo)
		for nome: String in ["Tiao", "Fala", "Pular"]:
			var peca: Control = guia.find_child(nome, true, false)
			var area: Rect2 = Rect2(peca.position, peca.size)
			assert_false(area.intersects(alvo), "passo %d: %s cobre o alvo (%s x %s)" % [passo, nome, area, alvo])
			for botao: Control in botoes:
				assert_false(
					area.intersects(Rect2(botao.position, botao.size)), "passo %d: %s sob %s" % [passo, nome, botao.name]
				)


# --- 6. A IA reage ao Canto ---

func _lutador(posicao: Vector2, temperamento: String) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	var galo: Galo = GaloManager.get_galo_por_raca("Rhode Island Red")
	galo.temperamento = temperamento
	l.configurar(galo, Controlador.new())
	l.fisica_manual = true
	l.position = posicao
	return l


func _ia_contra_canto(chance: float) -> ControladorIA:
	var temperamento: Temperamento = Temperamento.por_id("agressivo").duplicate() as Temperamento
	temperamento.chance_esquiva = chance
	var nivel: NivelIA = NivelIA.por_numero(3).duplicate() as NivelIA
	nivel.mult_esquiva = 1.0
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = 4242
	var ia: ControladorIA = ControladorIA.new(temperamento, nivel, sorteio)
	ia.centro_do_ringue = Vector2.ZERO
	return ia


## Comandos de 60 quadros com o rival cantando: {esquivas, ataques, primeiro}.
func _contra_o_canto(chance: float, temperamento_rival: String) -> Dictionary:
	Lutador.sem_visual = true
	var ia: ControladorIA = _ia_contra_canto(chance)
	var eu: Lutador = _lutador(Vector2.ZERO, "agressivo")
	var rival: Lutador = _lutador(Vector2(20.0, 0.0), temperamento_rival)
	rival.estado = Lutador.Estado.CANTANDO
	var saida: Dictionary = {"esquivas": 0, "ataques": 0, "primeiro": null}
	for i: int in 60:
		var cmd: Comando = ia.comando(eu, rival, DELTA)
		if i == 0:
			saida["primeiro"] = cmd
		saida["esquivas"] += 1 if cmd.esquivar else 0
		saida["ataques"] += 1 if cmd.atacar else 0
	return saida


func test_ia_esquiva_uma_vez_do_canto() -> void:
	var r: Dictionary = _contra_o_canto(1.0, "pesado")
	assert_true((r["primeiro"] as Comando).esquivar, "esquiva ao ouvir o grito")
	assert_eq(int(r["esquivas"]), 1, "uma vez por Canto")


func test_ia_se_afasta_e_nao_ataca_o_espelho() -> void:
	var espelho: String = ""
	for id: String in ["agressivo", "contra_atacador", "pesado", "veloz"]:
		if Canto.do_temperamento(id) == Canto.ESPELHO:
			espelho = id
	assert_ne(espelho, "", "algum temperamento tem o espelho")
	var r: Dictionary = _contra_o_canto(1.0, espelho)
	assert_lt((r["primeiro"] as Comando).direcao.x, -0.9, "anda para longe do rival")
	assert_eq(int(r["ataques"]), 0, "segura o golpe")
	assert_eq(int(r["esquivas"]), 0, "nao esquiva")


func test_ia_sem_reflexo_nao_reage_ao_canto() -> void:
	var r: Dictionary = _contra_o_canto(0.0, "pesado")
	assert_eq(int(r["esquivas"]), 0, "nao esquiva")


# --- 7. Conexao no Rei dos Galos: cada luta soma uma vez ---

func _luta_do_rei(vence: bool) -> String:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	var saiu: Lutador = ringue.inimigo if vence else ringue.jogador
	ringue._on_saiu_do_ringue(saiu.area_limite)
	var destino: String = ringue.prepara_destino()
	ringue.timer_terminou.stop()
	return destino


func _prepara_rei() -> Galo:
	Lutador.sem_visual = true
	var galo: Galo = Dados.galos[0]
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.set_galo_selecionado(galo)
	Global.campeao = 0
	return galo


func test_cinco_vitorias_do_rei_somam_cinco_vezes_sem_dobrar_a_ultima() -> void:
	var galo: Galo = _prepara_rei()
	var somas: Array[int] = []
	for campeao: int in 5:
		var antes: int = galo.conexao
		var destino: String = _luta_do_rei(true)
		if campeao == 4:
			assert_eq(destino, CENA_RESULTADO, "a ultima vai para a tela de resultado")
			assert_eq(galo.conexao, antes, "o Ringue nao soma a ultima")
			await _abre_cena(CENA_RESULTADO)
			await _abre_cena(CENA_RESULTADO)
		somas.append(galo.conexao - antes)
	var primeira: int = Conexao.pontos_da_luta(true, 0, true)
	var demais: int = Conexao.pontos_da_luta(true, 0, false)
	assert_eq(somas, [primeira, demais, demais, demais, demais] as Array[int], "uma soma por luta")


func test_derrota_no_rei_soma_mesmo_com_registro_velho_guardado() -> void:
	var galo: Galo = _prepara_rei()
	Global.conexao_da_luta = {"pontos": 9, "nivel_antes": 1, "nivel_depois": 1, "primeira_do_dia": false}
	var antes: int = galo.conexao
	assert_eq(_luta_do_rei(false), CENA_RESULTADO, "perdeu: tela de resultado")
	await _abre_cena(CENA_RESULTADO)
	assert_eq(galo.conexao - antes, Conexao.pontos_da_luta(false, 0, true), "a derrota soma a sua")
