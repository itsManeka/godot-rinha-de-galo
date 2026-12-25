extends GutTest

# M1 (roteiro novo): alvos novos do `TelaDebug` (`granja_chocando`, `granja_pronta`, `campanha_<fase>`, `campanha_mapa`,
# `luta_campanha_<luta>`, `notificacao`): decisao pura, cena de destino e o estado que `aplicar` monta. O `trocar` e
# injetado e grava a cena. Save temporario do debug; Dados e Global restaurados no after_each.

const CAMINHO: String = "user://t_m1_debug_tela.json"
const AGORA: int = 1000

var _t: int = AGORA
var _cenas: Array[String] = []
var _caminho_anterior: String = ""
var _relogio_anterior: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _passadas: PackedStringArray = []
var _vistas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _derrotas: Dictionary = {}
var _prologo: bool = false
var _granja: Dictionary = {}
var _fama: int = 0
var _oferta_anterior: PackedStringArray = []
var _cena_oferta_anterior: String = ""
var _luta_anterior: LutaDef = null
var _tipo_anterior: Variant = null


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_fama = Dados.fama
	_vencidas = Dados.lutas_vencidas.duplicate()
	_passadas = Dados.lutas_passadas.duplicate()
	_vistas = Dados.introducoes_vistas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_derrotas = Dados.derrotas_seguidas.duplicate(true)
	_prologo = Dados.prologo_visto
	_granja = Dados.granja.duplicate(true)
	_oferta_anterior = Global.oferta_pendente.duplicate()
	_cena_oferta_anterior = Global.cena_apos_oferta
	_luta_anterior = Global.luta_campanha
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_cenas.clear()
	_t = AGORA
	Dados.relogio = Callable(self, "_relogio")
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()


func after_each() -> void:
	Dados.caminho_save = _caminho_anterior
	Dados.relogio = _relogio_anterior
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.fama = _fama
	Dados.lutas_vencidas = _vencidas
	Dados.lutas_passadas = _passadas
	Dados.introducoes_vistas = _vistas
	Dados.ovos = _ovos
	Dados.derrotas_seguidas = _derrotas
	Dados.prologo_visto = _prologo
	Dados.granja = _granja
	Global.oferta_pendente = _oferta_anterior
	Global.cena_apos_oferta = _cena_oferta_anterior
	Global.luta_campanha = _luta_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	_apaga_arquivo()


func _relogio() -> int:
	return _t


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _grava_cena(cena: String) -> void:
	_cenas.append(cena)


func test_decide_aceita_os_alvos_novos_com_id_valido() -> void:
	assert_eq(TelaDebug.decide("granja_chocando", true)["tipo"], TelaDebug.TIPO_GRANJA_CHOCANDO, "granja chocando")
	assert_eq(TelaDebug.decide("granja_pronta", true)["tipo"], TelaDebug.TIPO_GRANJA_PRONTA, "granja pronta")
	assert_eq(TelaDebug.decide("notificacao", true)["tipo"], TelaDebug.TIPO_NOTIFICACAO, "notificacao")
	assert_eq(TelaDebug.decide("campanha_mapa", true)["tipo"], TelaDebug.TIPO_CAMPANHA_MAPA, "mapa da campanha")
	var fase: Dictionary = TelaDebug.decide("campanha_sarjeta", true)
	assert_eq(fase["tipo"], TelaDebug.TIPO_CAMPANHA_FASE, "cartaz de uma fase")
	assert_eq(fase["id"], "sarjeta", "o id da fase vai no alvo")
	var dialogo: Dictionary = TelaDebug.decide("dialogo_vila_pintinho", true)
	assert_eq(dialogo["tipo"], TelaDebug.TIPO_DIALOGO_FASE, "introducao de uma fase")
	assert_eq(dialogo["id"], "vila_pintinho", "id da fase da introducao")
	var luta: Dictionary = TelaDebug.decide("luta_campanha_sarjeta_rei", true)
	assert_eq(luta["tipo"], TelaDebug.TIPO_LUTA_CAMPANHA_ID, "luta da campanha direto no ringue")
	assert_eq(luta["id"], "sarjeta_rei", "id da luta")


func test_decide_recusa_id_desconhecido_vazio_e_tipo_errado() -> void:
	assert_eq(TelaDebug.decide("campanha_nao_existe", true), {}, "fase fora da campanha")
	assert_eq(TelaDebug.decide("dialogo_nope", true), {}, "introducao de fase desconhecida")
	assert_eq(TelaDebug.decide("luta_campanha_nao_existe", true), {}, "luta desconhecida")
	assert_eq(TelaDebug.decide("luta_rei_nao", true), {}, "campeao desconhecido")
	assert_eq(TelaDebug.decide("", true), {}, "vazio")
	assert_eq(TelaDebug.decide(null, true), {}, "null")
	assert_eq(TelaDebug.decide(42, true), {}, "nao e texto")


func test_decide_em_release_devolve_vazio_mesmo_com_id_valido() -> void:
	assert_eq(TelaDebug.decide("granja_chocando", false), {}, "granja chocando em release: sem alvo")
	assert_eq(TelaDebug.decide("granja_pronta", false), {}, "granja pronta em release: sem alvo")
	assert_eq(TelaDebug.decide("notificacao", false), {}, "notificacao em release: sem alvo")
	assert_eq(TelaDebug.decide("campanha_sarjeta", false), {}, "fase em release: sem alvo")


func test_cena_do_alvo_de_cada_tipo_novo() -> void:
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("granja_chocando", true)), Global.CENA_GRANJA, "chocando: granja")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("granja_pronta", true)), Global.CENA_GRANJA, "pronta: granja")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("campanha_sarjeta", true)), Global.CENA_CAMPANHA, "fase: campanha")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("campanha_mapa", true)), Global.CENA_CAMPANHA, "mapa: campanha")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("dialogo_vila_pintinho", true)), Global.CENA_DIALOGO, "introducao: dialogo")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("luta_campanha_sarjeta_rei", true)), TelaDebug.CENA_RINGUE, "luta: ringue")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("notificacao", true)), Global.CENA_NOTIFICACAO, "notificacao: a propria")
	assert_eq(TelaDebug.cena_do_alvo(TelaDebug.decide("resultado_vitoria", true)), TelaDebug.CENA_RESULTADO, "resultado")
	assert_eq(TelaDebug.cena_do_alvo({}), "", "alvo vazio: sem cena")


func test_aplicar_granja_chocando_deixa_o_ovo_a_meio_caminho() -> void:
	TelaDebug.aplicar(TelaDebug.decide("granja_chocando", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_GRANJA], "troca para a granja")
	assert_true(Dados.chocadeira_aberta(), "a fase da granja foi semeada: chocadeira aberta")
	assert_eq(Dados.fama, TelaDebug.GRANJA_FAMA, "fama da granja")
	assert_eq(Dados.dinheiro, TelaDebug.GRANJA_DINHEIRO, "dinheiro da granja")
	assert_eq(GranjaRegras.chocando(Dados.granja), "misterioso", "um ovo na chocadeira")
	assert_eq(GranjaRegras.segundos_para_chocar(Dados.granja, Dados.agora()), Ovos.SEGUNDOS_MISTERIOSO / 2, "a meio caminho")
	assert_eq(Dados.ovos, PackedStringArray(["chefe:Galo Esquisito"]), "o ovo que foi para a chocadeira saiu da lista")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "o save real nao e tocado")


func test_aplicar_granja_pronta_deixa_o_ovo_rachado() -> void:
	TelaDebug.aplicar(TelaDebug.decide("granja_pronta", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_GRANJA], "troca para a granja")
	assert_eq(GranjaRegras.chocando(Dados.granja), "misterioso", "um ovo na chocadeira")
	assert_true(GranjaRegras.ovo_pronto(Dados.granja, Dados.agora()), "ja rachou")


func test_aplicar_granja_sem_chocar_deixa_os_dois_ovos_na_lista() -> void:
	TelaDebug.aplicar(TelaDebug.decide("granja", true), Callable(self, "_grava_cena"))
	assert_eq(GranjaRegras.chocando(Dados.granja), "", "a chocadeira segue vazia")
	assert_eq(Dados.ovos.size(), 2, "os dois ovos seguem guardados")


func test_aplicar_campanha_fase_semeia_as_anteriores_e_abre_o_cartaz() -> void:
	TelaDebug.aplicar(TelaDebug.decide("campanha_sarjeta", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_CAMPANHA], "troca para a campanha")
	assert_true(Dados.lutas_vencidas.has("beco_tiao"), "a fase anterior esta vencida")
	assert_false(Dados.lutas_vencidas.has("sarjeta_latinha"), "a fase em curso ainda nao tem luta vencida")
	assert_true(Dados.introducoes_vistas.has("sarjeta"), "a introducao da fase em curso foi vista")
	assert_true(Dados.introducoes_vistas.has("beco"), "a introducao da fase anterior foi vista")
	assert_true(Dados.prologo_visto, "quem chegou ali jogando ja viu o prologo")


func test_aplicar_campanha_mapa_abre_o_mapa_com_a_granja_concluida() -> void:
	TelaDebug.aplicar(TelaDebug.decide("campanha_mapa", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_CAMPANHA], "troca para a campanha")
	assert_true(Dados.mapa_aberto(), "o mapa esta aberto")
	assert_true(Dados.lutas_vencidas.has("granja_lenora"), "a fase da granja foi vencida")


func test_aplicar_luta_campanha_do_chefe_prepara_a_luta_direto_no_ringue() -> void:
	TelaDebug.aplicar(TelaDebug.decide("luta_campanha_sarjeta_rei", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [TelaDebug.CENA_RINGUE], "vai direto ao ringue")
	assert_not_null(Global.luta_campanha, "a luta da campanha foi preparada")
	assert_eq(Global.luta_campanha.id, "sarjeta_rei", "e a luta pedida")
	assert_false(Dados.lutas_vencidas.has("sarjeta_latinha"), "as lutas da fase em curso nao foram semeadas como vencidas")
	assert_true(Dados.lutas_vencidas.has("beco_tiao"), "a fase anterior foi semeada como vencida")


func test_aplicar_notificacao_monta_a_oferta_de_prova() -> void:
	TelaDebug.aplicar(TelaDebug.decide("notificacao", true), Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_NOTIFICACAO], "troca para a notificacao")
	assert_eq(Global.oferta_pendente, TelaDebug.OFERTA_DE_PROVA, "a oferta de prova esta pendente")
	assert_eq(Global.cena_apos_oferta, Global.CENA_CAMPANHA, "recusar leva a campanha")


func test_aplicar_alvo_vazio_nao_faz_nada() -> void:
	var caminho_antes: String = Dados.caminho_save
	var fama_antes: int = Dados.fama
	TelaDebug.aplicar({}, Callable(self, "_grava_cena"))
	assert_eq(_cenas.size(), 0, "nenhuma troca")
	assert_eq(Dados.caminho_save, caminho_antes, "o save nao foi isolado")
	assert_eq(Dados.fama, fama_antes, "o estado nao mudou")


func test_campanha_fim_decide_o_alvo_e_vence_todas_as_lutas_para_o_fliperama() -> void:
	var alvo: Dictionary = TelaDebug.decide("campanha_fim", true)
	assert_eq(alvo["tipo"], TelaDebug.TIPO_CAMPANHA_FIM, "campanha_fim e alvo proprio, nao campanha_<fase>")
	assert_eq(TelaDebug.cena_do_alvo(alvo), Global.CENA_CAMPANHA, "campanha_fim: cena da campanha")
	assert_true(TelaDebug.decide("campanha_fim", false).is_empty(), "release ignora campanha_fim")
	TelaDebug.aplicar(alvo, Callable(self, "_grava_cena"))
	assert_eq(_cenas, [Global.CENA_CAMPANHA], "troca para a campanha")
	assert_true(Dados.lutas_vencidas.has("vila_wendel"), "vencer vila_wendel abre o fliperama na Cidade")
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			assert_true(Dados.lutas_vencidas.has(luta.id), "luta %s vencida" % luta.id)
		assert_true(Dados.introducoes_vistas.has(bairro.id), "introducao de %s vista" % bairro.id)
	assert_true(Dados.mapa_aberto(), "o mapa esta aberto")
