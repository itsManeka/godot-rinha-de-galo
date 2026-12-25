extends GutTest

## M2 costura (Parte 1): o galo do save chega ao `Lutador` do jogador pelo caminho do jogo, a `LutaDef` liga o rival, uma
## luta de verdade pelo `Ringue` publica as chaves que a tela de resultado le, e o grito do cartao sai certo.
## Nada de ajuste de debug nem `Global.feitos_luta` semeado. A unica mexida manual e o contador do feito do gosto do
## proprio `Lutador` (`_semeia_feito`), no teste que confere o feito publicado.

const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
const LUTA_CONCLUIDA := preload("res://menus/LutaConcluida.gd")
const RACA: String = "Índio Combatente"
const RACA_RIVAL_RUA: String = "Rhode Island Red"
const INSTANTE: int = 10 * 86400 + 43200

var _instante: int = INSTANTE
var _dinheiro_antes: float = 0.0
var _galos_antes: Array[Galo] = []
var _relogio_antes: Callable = Callable()
var _galo_sel_antes: Galo = null
var _galo_inimigo_antes: Galo = null
var _tipo_antes: Variant = null
var _luta_antes: LutaDef = null
var _nivel_antes: int = NivelIA.PADRAO
var _resultado_antes: Variant = null


func _agora() -> int:
	return _instante


func before_each() -> void:
	_dinheiro_antes = Dados.dinheiro
	_galos_antes = Dados.galos.duplicate()
	_relogio_antes = Dados.relogio
	_galo_sel_antes = Global.get_galo_selecionado()
	_galo_inimigo_antes = Global.get_galo_inimigo()
	_tipo_antes = Global.get_tipo_luta_iniciado()
	_luta_antes = Global.luta_campanha
	_nivel_antes = Global.nivel_ia
	_resultado_antes = Global.get_resultado_luta()
	Global.feitos_luta = {}
	Global.conexao_da_luta = {}
	_instante = INSTANTE
	Dados.relogio = Callable(self, "_agora")
	Dados.galos = []


func after_each() -> void:
	Dados.relogio = _relogio_antes
	Dados.dinheiro = _dinheiro_antes
	Dados.galos = _galos_antes
	Dados.salva()
	Global.set_galo_selecionado(_galo_sel_antes)
	Global.set_galo_inimigo(_galo_inimigo_antes)
	Global.set_tipo_luta_iniciado(_tipo_antes)
	Global.luta_campanha = _luta_antes
	Global.nivel_ia = _nivel_antes
	Global.feitos_luta = {}
	Global.conexao_da_luta = {}
	Global.set_dados_luta(_resultado_antes, 0.0)


## Galo do jogador como o jogo le do save (`SaveUsuario.de_dicionario`), com a Conexao dada.
func _galo_do_save(conexao: int) -> Galo:
	var galo_dict: Dictionary = {
		"raca": RACA, "forca": 10, "velocidade_maxima": 10, "resistencia": 10, "conexao": conexao, "desperto": false,
	}
	var estado: Variant = SaveUsuario.de_dicionario({"versao": 1, "dinheiro": 10.0, "racao": 0, "galos": [galo_dict]})
	var galos: Array = (estado as Dictionary)["galos"]
	return galos[0] as Galo


func _luta_de(dom: bool, canto: bool) -> LutaDef:
	var luta: LutaDef = LutaDef.new()
	luta.id = "teste_costura"
	luta.adversario = "Rival de teste"
	luta.raca = RACA
	luta.nivel_ia = 2
	luta.rival_com_dom = dom
	luta.rival_com_canto = canto
	return luta


func _monta_ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	return ringue


## Luta de rua: o rival sai do sorteio da luta avulsa (`Global.prepara_luta_de_rua`) ou, aqui, o que o teste pede.
func _ringue_de_rua(galo: Galo, rival: Galo) -> Ringue:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_selecionado(galo)
	Global.set_galo_inimigo(rival)
	return _monta_ringue()


## Luta da campanha pelo mesmo caminho do jogo: `Global.prepara_luta_campanha` define o rival, o nivel e o tipo.
func _ringue_de_campanha(galo: Galo, luta: LutaDef) -> Ringue:
	Global.set_galo_selecionado(galo)
	Global.prepara_luta_campanha(luta)
	return _monta_ringue()


## Termina a luta com o jogador fora do ringue (vitoria do rival: o inimigo sai, o jogador ganha) e devolve a cena do fim.
func _vence_pela_saida(ringue: Ringue) -> String:
	ringue._on_saiu_do_ringue(ringue.inimigo.area_limite)
	return ringue.prepara_destino()


## Abre a tela de resultado (o `_ready` registra a Conexao e consome `Global.feitos_luta`).
func _resultado() -> Control:
	var cena: Control = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	add_child_autofree(cena)
	return cena


## Feito do gosto do temperamento do Lutador (o contador que o `feitos_do_gosto()` le).
func _semeia_feito(lutador: Lutador, quantos: int) -> void:
	match lutador.gosto:
		Gosto.ESQUIVA:
			lutador.esquivas_boas = quantos
		Gosto.CARREGADO:
			lutador.pesados_acertados = quantos
		Gosto.SEQUENCIA:
			lutador.sequencias = quantos
		Gosto.REVIDE:
			lutador.revides = quantos


# --- a. Galo do jogador: save -> Lutador ---


func test_a1_save_com_conexao_2_liga_o_dom_sem_garra_nem_canto() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(30), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	var j: Jogador = ringue.jogador
	assert_eq(j.conexao_nivel, 2, "30 pontos do save = Conexao 2")
	assert_true(j.com_dom, "Dom ligado no nivel 2")
	assert_false(j.garra_ativa, "sem Garra no nivel 2")
	assert_almost_eq(float(j.mods[Dom.FORCA_POR_DERROTA]), 0.04, 0.0001, "Dom de nivel 2: o mod (nao o reforco)")
	j.garra = Canto.GARRA_MAXIMA
	assert_false(j.pode_cantar(), "garra cheia sem a Garra: o Canto nao fica disponivel")
	var cmd: Comando = Comando.new()
	cmd.canto = true
	j.passo(cmd, 0.1)
	assert_false(j.canto_usado, "apertar a tecla do Canto no nivel 2 nao usa o Canto")


func test_a2_save_com_conexao_3_libera_a_garra() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(100), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	assert_eq(ringue.jogador.conexao_nivel, 3, "100 pontos do save = Conexao 3")
	assert_true(ringue.jogador.garra_ativa, "Garra no nivel 3")
	assert_false(ringue.jogador.com_dom and ringue.jogador.conexao_nivel >= Conexao.NIVEL_REFORCO, "ainda sem reforco")


func test_a3_save_com_conexao_4_reforca_o_dom() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(220), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	assert_eq(ringue.jogador.conexao_nivel, 4, "220 pontos do save = Conexao 4")
	assert_almost_eq(float(ringue.jogador.mods[Dom.FORCA_POR_DERROTA]), 0.06, 0.0001, "Dom reforcado no nivel 4")
	assert_true(ringue.jogador.garra_ativa, "Garra no nivel 4")


func test_a4_zero_pontos_fica_neutro() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(0), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	var j: Jogador = ringue.jogador
	assert_eq(j.conexao_nivel, 1, "sem pontos: Conexao 1")
	assert_false(j.com_dom, "sem Dom")
	assert_false(j.garra_ativa, "sem Garra")
	assert_eq(j.mods, Dom.NEUTROS, "mods neutros")
	j.garra = Canto.GARRA_MAXIMA
	assert_false(j.pode_cantar(), "sem Garra nao canta")


# --- b. Rival: a LutaDef liga o que ela libera ---


func test_b1_rival_sem_flags_fica_neutro() -> void:
	var ringue: Ringue = _ringue_de_campanha(_galo_do_save(0), _luta_de(false, false))
	var i: Inimigo = ringue.inimigo
	assert_eq(i.conexao_nivel, 1, "sem flags: Conexao 1")
	assert_false(i.com_dom, "sem flags: sem Dom")
	assert_false(i.garra_ativa, "sem flags: sem Garra")
	assert_eq(i.mods, Dom.NEUTROS, "sem flags: mods neutros")


func test_b2_rival_com_dom_ganha_o_dom_sem_garra() -> void:
	var ringue: Ringue = _ringue_de_campanha(_galo_do_save(0), _luta_de(true, false))
	var i: Inimigo = ringue.inimigo
	assert_eq(i.conexao_nivel, 2, "rival_com_dom: Conexao 2")
	assert_true(i.com_dom, "com o Dom da raca")
	assert_false(i.garra_ativa, "sem Canto, sem Garra")
	assert_almost_eq(float(i.mods[Dom.FORCA_POR_DERROTA]), 0.04, 0.0001, "mod do Dom de nivel 2")


func test_b3_rival_com_canto_ganha_reforco_e_garra() -> void:
	var ringue: Ringue = _ringue_de_campanha(_galo_do_save(0), _luta_de(true, true))
	var i: Inimigo = ringue.inimigo
	assert_eq(i.conexao_nivel, 4, "rival_com_canto: Conexao 4")
	assert_true(i.com_dom, "Dom reforcado")
	assert_true(i.garra_ativa, "Garra do rival")
	assert_almost_eq(float(i.mods[Dom.FORCA_POR_DERROTA]), 0.06, 0.0001, "mod do reforco")


func test_b4_rival_so_com_canto_nao_ganha_dom() -> void:
	var ringue: Ringue = _ringue_de_campanha(_galo_do_save(0), _luta_de(false, true))
	var i: Inimigo = ringue.inimigo
	assert_true(i.garra_ativa, "canto liberado: Garra")
	assert_false(i.com_dom, "sem a flag de Dom, a raca nao ganha Dom")
	assert_eq(i.mods, Dom.NEUTROS, "sem Dom, os mods ficam neutros")


# --- c. Luta pelo caminho real: chaves publicadas, tela de resultado e Conexao ---


func test_c1_luta_publica_as_chaves_do_contrato_com_os_tipos_certos() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(0), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	var destino: String = _vence_pela_saida(ringue)
	assert_eq(destino, CENA_RESULTADO, "luta de rua segue para a tela de resultado")
	var f: Dictionary = Global.feitos_luta
	for chave: String in ["gosto", "feitos_do_gosto", "saiu_do_ringue", "canto", "pela_trena"]:
		assert_true(f.has(chave), "chave publicada: %s" % chave)
	assert_eq(typeof(f.get("gosto")), TYPE_STRING, "gosto e String")
	assert_eq(typeof(f.get("feitos_do_gosto")), TYPE_INT, "feitos_do_gosto e int")
	assert_eq(typeof(f.get("saiu_do_ringue")), TYPE_BOOL, "saiu_do_ringue e bool")
	assert_eq(typeof(f.get("canto")), TYPE_BOOL, "canto e bool")
	assert_eq(typeof(f.get("pela_trena")), TYPE_BOOL, "pela_trena e bool")
	assert_true(bool(f["saiu_do_ringue"]), "venceu por saida do ringue")
	assert_false(bool(f["canto"]), "sem Canto nesta luta")
	assert_false(bool(f["pela_trena"]), "sem trena")


func test_c2_tela_de_resultado_consome_as_chaves_e_soma_o_que_pontos_da_luta_calcula() -> void:
	var galo: Galo = _galo_do_save(0)
	var ringue: Ringue = _ringue_de_rua(galo, GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	_semeia_feito(ringue.jogador, 2)
	_vence_pela_saida(ringue)
	assert_eq(int(Global.feitos_luta["feitos_do_gosto"]), 2, "o feito publicado e o do Lutador")
	var lido: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(galo, Global.feitos_luta)
	assert_eq(int(lido["feitos"]), 2, "a tela le o feito publicado, nao o fallback")
	assert_eq(str(lido["gosto"]), str(Global.feitos_luta["gosto"]), "a tela le o gosto publicado")
	var esperado: int = Conexao.pontos_da_luta(true, 2, true)
	_resultado()
	assert_eq(galo.conexao, esperado, "primeira luta do dia, vitoria, 2 feitos = o que Conexao.pontos_da_luta calcula")
	assert_eq(esperado, 17, "4 de lutar + 4 de vencer + 4 dos feitos + 5 da primeira do dia")


func test_c3_reabrir_a_tela_de_resultado_nao_soma_de_novo() -> void:
	var galo: Galo = _galo_do_save(0)
	var ringue: Ringue = _ringue_de_rua(galo, GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	_vence_pela_saida(ringue)
	_resultado()
	var depois_da_primeira: int = galo.conexao
	_resultado()
	assert_eq(galo.conexao, depois_da_primeira, "a mesma luta, a tela de novo: nenhum ponto a mais")


func test_c4_revanche_soma_de_novo_sem_bonus_do_dia() -> void:
	var galo: Galo = _galo_do_save(0)
	var ringue: Ringue = _ringue_de_rua(galo, GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	_vence_pela_saida(ringue)
	_resultado()
	var primeira: int = galo.conexao
	var revanche: Ringue = _ringue_de_rua(galo, GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	_vence_pela_saida(revanche)
	_resultado()
	assert_eq(galo.conexao, primeira + Conexao.pontos_da_luta(true, 0, false), "a revanche e outra luta: soma, sem o bonus do dia")


# --- d. Grito do cartao ---


func test_d1_grito_do_jogador_e_uma_das_frases_do_tiao() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(0), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	for id: String in [Canto.RASANTE, Canto.PISAO, Canto.RAJADA, Canto.ESPELHO]:
		var frases: Array = Canto.GRITOS_DO_TIAO[id]
		for _i: int in 5:
			var grito: String = ringue._grito_de_quem_canta(id, ringue.jogador)
			assert_true(frases.has(grito), "%s: '%s' e uma das frases do Tiao" % [id, grito])


func test_d2_grito_do_rival_e_o_nome_do_canto_em_maiusculas() -> void:
	var ringue: Ringue = _ringue_de_rua(_galo_do_save(0), GaloManager.get_galo_por_raca(RACA_RIVAL_RUA))
	assert_eq(ringue._grito_de_quem_canta(Canto.PISAO, ringue.inimigo), "PISÃO!", "rival: nome do Canto em maiusculas + !")
	assert_eq(ringue._grito_de_quem_canta(Canto.RASANTE, ringue.inimigo), "RASANTE!", "rival: rasante")
