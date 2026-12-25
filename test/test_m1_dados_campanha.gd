extends GutTest

# M1 (roteiro novo): `Dados` na campanha (vitoria, derrota, aberturas, migracao), na chocadeira e o relogio injetado.
# Save isolado em user://t_m1_dados_campanha.json; o estado de Dados e restaurado no after_each (o GUT roda tudo num processo).

const CAMINHO: String = "user://t_m1_dados_campanha.json"
const RACA_ROD: String = "Rhode Island Red"

var _t: int = 1700000000
var _caminho_anterior: String = ""
var _relogio_anterior: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _racao: int = 0
var _fama: int = 0
var _vencidas: PackedStringArray = []
var _passadas: PackedStringArray = []
var _vistas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _derrotas: Dictionary = {}
var _prologo: bool = false
var _protagonista: String = ""
var _granja: Dictionary = {}


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_racao = Dados.qtd_racao_especial
	_fama = Dados.fama
	_vencidas = Dados.lutas_vencidas.duplicate()
	_passadas = Dados.lutas_passadas.duplicate()
	_vistas = Dados.introducoes_vistas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_derrotas = Dados.derrotas_seguidas.duplicate(true)
	_prologo = Dados.prologo_visto
	_protagonista = Dados.protagonista
	_granja = Dados.granja.duplicate(true)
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
	Dados.qtd_racao_especial = _racao
	Dados.fama = _fama
	Dados.lutas_vencidas = _vencidas
	Dados.lutas_passadas = _passadas
	Dados.introducoes_vistas = _vistas
	Dados.ovos = _ovos
	Dados.derrotas_seguidas = _derrotas
	Dados.prologo_visto = _prologo
	Dados.protagonista = _protagonista
	Dados.granja = _granja
	_apaga_arquivo()


func _relogio() -> int:
	return _t


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _ids_da_fase(id_bairro: String) -> PackedStringArray:
	var ids: PackedStringArray = []
	var bairro: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro)
	assert_not_null(bairro, "fase %s existe" % id_bairro)
	for luta: LutaDef in bairro.lutas:
		ids.append(luta.id)
	return ids


func _abre_chocadeira() -> void:
	Dados.lutas_vencidas = _ids_da_fase("granja_lenora")


func _luta(id_luta: String) -> LutaDef:
	var luta: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), id_luta)
	assert_not_null(luta, "luta %s existe" % id_luta)
	return luta


func _grava_save(galos: Array[Galo], bloco_campanha: Variant) -> void:
	var d: Dictionary = SaveUsuario.para_dicionario(100.0, galos, 0)
	if bloco_campanha != null:
		d["campanha"] = bloco_campanha
	assert_eq(SaveUsuario.grava(CAMINHO, d), OK, "save de fixture gravado")


func test_vitoria_na_luta_entrega_o_ovo_tira_das_passadas_e_so_uma_vez() -> void:
	var lenora: LutaDef = _luta("granja_lenora")
	Dados.lutas_passadas = PackedStringArray(["granja_lenora"])
	assert_true(Dados.registra_vitoria_campanha(lenora), "primeira vitoria: True")
	assert_false(Dados.lutas_passadas.has("granja_lenora"), "saiu das passadas")
	assert_true(Dados.lutas_vencidas.has("granja_lenora"), "entrou nas vencidas")
	assert_eq(Dados.ovos, PackedStringArray(["misterioso"]), "o premio_ovo entrou na lista")
	assert_eq(Dados.fama, 6, "a fama da primeira vitoria entrou")
	assert_false(Dados.registra_vitoria_campanha(lenora), "segunda vitoria: False")
	assert_eq(Dados.ovos.size(), 1, "segunda vitoria nao duplica o ovo")
	assert_eq(Dados.fama, 6, "segunda vitoria nao soma fama de novo")


func test_derrota_em_luta_que_segue_passa_a_historia_e_conta_as_seguidas() -> void:
	var lenora: LutaDef = _luta("granja_lenora")
	assert_eq(Dados.derrotas_na_luta(lenora), 0, "sem derrota: zero")
	assert_true(Dados.registra_derrota_campanha(lenora), "primeira derrota: a historia passa")
	assert_true(Dados.lutas_passadas.has("granja_lenora"), "virou passada")
	assert_eq(Dados.derrotas_na_luta(lenora), 1, "uma derrota seguida")
	assert_false(Dados.registra_derrota_campanha(lenora), "ja passou: a segunda derrota nao passa de novo")
	assert_eq(Dados.derrotas_na_luta(lenora), 2, "duas derrotas seguidas")


func test_derrota_comum_so_conta_e_a_vitoria_zera_a_sequencia() -> void:
	var latinha: LutaDef = _luta("sarjeta_latinha")
	assert_false(Dados.registra_derrota_campanha(latinha), "luta que nao segue na derrota: nao passa")
	assert_eq(Dados.lutas_passadas.size(), 0, "nada passou")
	assert_eq(Dados.derrotas_na_luta(latinha), 1, "a derrota foi contada")
	Dados.registra_vitoria_campanha(latinha)
	assert_eq(Dados.derrotas_na_luta(latinha), 0, "a vitoria zera a sequencia")
	assert_eq(Dados.derrotas_na_luta(null), 0, "luta nula: zero, sem erro")
	assert_false(Dados.registra_derrota_campanha(null), "derrota de luta nula nao faz nada")
	assert_false(Dados.registra_vitoria_campanha(null), "vitoria de luta nula nao faz nada")


func test_granja_chocadeira_e_mapa_so_abrem_com_a_fase_da_lenora_concluida() -> void:
	var sem_lenora: PackedStringArray = _ids_da_fase("granja_lenora")
	sem_lenora.remove_at(sem_lenora.size() - 1)
	Dados.lutas_vencidas = sem_lenora
	assert_false(Dados.granja_aberta(), "sem a fase: granja fechada")
	assert_false(Dados.mapa_aberto(), "sem a fase: mapa fechado")
	assert_false(Dados.chocadeira_aberta(), "sem a fase: chocadeira fechada")
	Dados.lutas_vencidas.append("granja_lenora")
	assert_true(Dados.granja_aberta(), "fase concluida: granja aberta")
	assert_true(Dados.mapa_aberto(), "fase concluida: mapa aberto")
	assert_true(Dados.chocadeira_aberta(), "fase concluida: chocadeira aberta")


func test_veterano_migrado_ganha_o_indio_combatente_e_as_fases_novas() -> void:
	_grava_save([GaloManager.get_galo_por_raca(RACA_ROD)], {"vencidas": ["beco_tiao"], "prologo_visto": true})
	Dados._ready()
	assert_true(Dados.racas_do_plantel().has(Dados.RACA_INICIAL), "veterano migrado ganha o Indio Combatente")
	assert_eq(Dados.galos.size(), 2, "o Rhode que ja tinha, mais o Indio")
	assert_true(Dados.lutas_passadas.has("sarjeta_rei"), "migracao deu as fases novas como passadas")
	assert_true(Dados.introducoes_vistas.has("sarjeta"), "migracao marcou a introducao da Sarjeta como vista")


func test_save_com_versao_atual_nao_migra_nem_ganha_o_indio() -> void:
	_grava_save([GaloManager.get_galo_por_raca(RACA_ROD)], {"versao": 2, "vencidas": ["beco_tiao"], "prologo_visto": true})
	Dados._ready()
	assert_false(Dados.racas_do_plantel().has(Dados.RACA_INICIAL), "save novo nao ganha o Indio na migracao")
	assert_eq(Dados.galos.size(), 1, "so o Rhode")
	assert_false(Dados.lutas_passadas.has("sarjeta_rei"), "nada foi dado como passado")


func test_poe_para_chocar_recusa_com_o_motivo_certo() -> void:
	Dados.ovos = PackedStringArray(["misterioso"])
	assert_eq(Dados.poe_para_chocar(0), "A chocadeira ainda não é sua.", "fechada: recusa com o motivo")
	assert_eq(Dados.ovos.size(), 1, "o ovo fica guardado quando recusa")
	_abre_chocadeira()
	assert_eq(Dados.poe_para_chocar(3), "Não há ovo para chocar.", "indice fora da lista")
	assert_eq(Dados.poe_para_chocar(-1), "Não há ovo para chocar.", "indice negativo")
	assert_eq(Dados.poe_para_chocar(0), "", "aberta e com ovo: choca")
	assert_eq(Dados.ovos.size(), 0, "o ovo saiu da lista")
	assert_eq(GranjaRegras.chocando(Dados.granja), "misterioso", "esta na chocadeira")
	assert_eq(GranjaRegras.segundos_para_chocar(Dados.granja, _t), Ovos.SEGUNDOS_MISTERIOSO, "tempo do misterioso")
	Dados.ovos.append("misterioso")
	assert_eq(Dados.poe_para_chocar(0), "A chocadeira já está ocupada.", "ocupada: recusa")
	assert_eq(Dados.ovos.size(), 1, "o segundo ovo espera")


func test_recolhe_antes_do_tempo_devolve_null_e_o_ovo_segue() -> void:
	_abre_chocadeira()
	Dados.ovos = PackedStringArray(["misterioso"])
	Dados.poe_para_chocar(0)
	_t += 10
	assert_null(Dados.recolhe_da_chocadeira(), "antes do tempo: nada sai")
	assert_eq(GranjaRegras.chocando(Dados.granja), "misterioso", "o ovo continua na chocadeira")
	assert_eq(Dados.galos.size(), 1, "o plantel nao mudou")


func test_recolhe_pronto_poe_o_galo_no_plantel_e_esvazia_a_chocadeira() -> void:
	_abre_chocadeira()
	Dados.ovos = PackedStringArray(["misterioso"])
	Dados.poe_para_chocar(0)
	_t += Ovos.SEGUNDOS_MISTERIOSO
	assert_false(Dados.plantel_cheio(), "premissa: ha vaga no plantel")
	var nascido: Galo = Dados.recolhe_da_chocadeira()
	assert_not_null(nascido, "pronto e com vaga: sai o galo")
	assert_eq(nascido.get_raca(), "Polonesa", "o misterioso da primeiro as racas dele que faltam")
	assert_eq(GranjaRegras.chocando(Dados.granja), "", "chocadeira vazia depois de recolher")
	assert_eq(Dados.galos.size(), 2, "o galo novo esta no plantel")
	assert_eq(Dados.galos[1].get_raca(), "Polonesa", "o plantel ganhou o galo recolhido")


func test_recolhe_com_plantel_cheio_devolve_null_e_o_ovo_espera() -> void:
	_abre_chocadeira()
	Dados.ovos = PackedStringArray(["misterioso"])
	Dados.poe_para_chocar(0)
	_t += Ovos.SEGUNDOS_MISTERIOSO
	for i: int in 50:
		if Dados.plantel_cheio():
			break
		Dados.galos.append(GaloManager.get_galo_por_raca(RACA_ROD))
	assert_true(Dados.plantel_cheio(), "premissa: plantel cheio")
	var tamanho: int = Dados.galos.size()
	assert_null(Dados.recolhe_da_chocadeira(), "plantel cheio: nada sai")
	assert_eq(Dados.galos.size(), tamanho, "ninguem e descartado")
	assert_eq(GranjaRegras.chocando(Dados.granja), "misterioso", "o ovo espera na chocadeira")
	assert_true(GranjaRegras.ovo_pronto(Dados.granja, _t), "continua pronto para quando abrir vaga")


func test_relogio_injetado_e_usado_pelo_agora() -> void:
	_t = 5000
	assert_eq(Dados.agora(), 5000, "o relogio injetado manda")
	_t = 7200
	assert_eq(Dados.agora(), 7200, "anda com o relogio injetado")
	Dados.relogio = Callable()
	assert_gt(Dados.agora(), 1700000000, "sem relogio: usa o do sistema")
	Dados.relogio = Callable(self, "_relogio")
