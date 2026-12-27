extends GutTest

# Regras puras da granja (`GranjaRegras`) e integridade do catalogo (`dados/granja/`).

const AGORA: int = 1_000_000

var catalogo: Array[EstruturaDef]
var estado: Dictionary


func before_each() -> void:
	catalogo = EstruturaDef.catalogo()
	estado = GranjaRegras.estado_inicial(catalogo, AGORA)


func _def(id: String) -> EstruturaDef:
	for def: EstruturaDef in catalogo:
		if def.id == id:
			return def
	return null


func _com_milharal(trabalhando: int) -> Dictionary:
	var novo: Dictionary = estado.duplicate(true)
	(novo["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = 1
	novo["trabalhando"] = trabalhando
	return novo


func test_catalogo_tem_as_quatro_estruturas_com_tabelas_coerentes() -> void:
	assert_eq(catalogo.size(), 4)
	for id: String in [EstruturaDef.POLEIRO, EstruturaDef.MILHARAL, EstruturaDef.PAIOL, EstruturaDef.BANCA]:
		var def: EstruturaDef = _def(id)
		assert_not_null(def, "estrutura %s" % id)
		assert_ne(def.nome, "")
		assert_gt(def.nivel_maximo(), 1, "%s tem mais de um nivel" % id)
		assert_eq(def.custos_dinheiro.size(), def.nivel_maximo(), "%s: custo por nivel" % id)
		assert_eq(def.custos_milho.size(), def.nivel_maximo(), "%s: milho por nivel" % id)
		assert_eq(def.famas_minimas.size(), def.nivel_maximo(), "%s: fama por nivel" % id)
		for n: int in range(2, def.nivel_maximo() + 1):
			assert_gte(def.valor(n), def.valor(n - 1), "%s: o efeito nao piora no nivel %d" % [id, n])
			assert_gte(def.custo_do_nivel(n)["fama"], def.custo_do_nivel(n - 1)["fama"], "%s: fama nao cai" % id)


func test_estado_inicial() -> void:
	assert_eq(GranjaRegras.nivel(estado, EstruturaDef.POLEIRO), 1)
	assert_eq(GranjaRegras.nivel(estado, EstruturaDef.MILHARAL), 1, "milharal vem no nivel 1 com a granja (de graca)")
	assert_eq(GranjaRegras.capacidade_plantel(estado, catalogo), 3)
	assert_eq(GranjaRegras.capacidade_milho(estado, catalogo), 40.0)
	assert_eq(GranjaRegras.desconto_banca(estado, catalogo), 0.0)
	assert_eq(GranjaRegras.vagas_de_trabalho(estado, catalogo), 1, "milharal no nivel 1 = 1 vaga")
	assert_eq(estado["coletado_em"], AGORA)


func test_valor_e_custo_fora_da_tabela() -> void:
	var def: EstruturaDef = _def(EstruturaDef.POLEIRO)
	assert_eq(def.valor(0), 0.0)
	assert_eq(def.valor(def.nivel_maximo() + 1), 0.0)
	assert_eq(def.custo_do_nivel(def.nivel_maximo() + 1), {})
	assert_eq(def.vagas_no_nivel(0), 0)


func test_sem_milharal_nao_produz() -> void:
	# O milharal vem no nivel 1 com a granja: "sem milharal" agora e o nivel 0 (save com a granja ainda nao montada)
	var sem: Dictionary = estado.duplicate(true)
	(sem["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = 0
	assert_eq(GranjaRegras.milho_pendente(sem, catalogo, AGORA + 3600), 0.0)


func test_producao_por_tempo() -> void:
	var e: Dictionary = _com_milharal(1)
	assert_eq(GranjaRegras.producao_por_hora(e, catalogo), 6.0)
	assert_almost_eq(GranjaRegras.milho_pendente(e, catalogo, AGORA + 1800), 3.0, 0.001, "meia hora")


func test_producao_respeita_o_teto_de_tempo_fora() -> void:
	var e: Dictionary = _com_milharal(1)
	(e["niveis"] as Dictionary)[EstruturaDef.PAIOL] = _def(EstruturaDef.PAIOL).nivel_maximo()
	var em_8h: float = GranjaRegras.milho_pendente(e, catalogo, AGORA + GranjaRegras.TETO_OFFLINE)
	assert_almost_eq(em_8h, 48.0, 0.001)
	assert_almost_eq(GranjaRegras.milho_pendente(e, catalogo, AGORA + 30 * 86400), em_8h, 0.001, "um mes fora = 8 h")


func test_producao_respeita_o_espaco_do_paiol() -> void:
	var e: Dictionary = _com_milharal(1)
	e["milho"] = 38.0
	assert_almost_eq(GranjaRegras.milho_pendente(e, catalogo, AGORA + 8 * 3600), 2.0, 0.001)


func test_relogio_para_tras_nao_produz_nem_tira() -> void:
	var e: Dictionary = _com_milharal(1)
	e["milho"] = 5.0
	assert_eq(GranjaRegras.milho_pendente(e, catalogo, AGORA - 5000), 0.0)
	assert_eq(GranjaRegras.coletar(e, catalogo, AGORA - 5000)["milho"], 5.0)


func test_coletar_guarda_e_marca_o_instante_sem_mexer_no_original() -> void:
	var e: Dictionary = _com_milharal(1)
	var novo: Dictionary = GranjaRegras.coletar(e, catalogo, AGORA + 3600)
	assert_almost_eq(float(novo["milho"]), 6.0, 0.001)
	assert_eq(novo["coletado_em"], AGORA + 3600)
	assert_eq(e["milho"], 0.0, "o estado de entrada nao muda")
	assert_eq(GranjaRegras.milho_pendente(novo, catalogo, AGORA + 3600), 0.0, "coletar duas vezes nao dobra")


func test_trabalhando_respeita_vagas_e_deixa_um_galo_para_lutar() -> void:
	var e: Dictionary = _com_milharal(0)
	assert_eq(GranjaRegras.definir_trabalhando(e, catalogo, 5, 4, AGORA)["trabalhando"], 1, "vagas do nivel 1")
	assert_eq(GranjaRegras.definir_trabalhando(e, catalogo, 1, 1, AGORA)["trabalhando"], 0, "galo unico nao trabalha")
	assert_eq(GranjaRegras.definir_trabalhando(e, catalogo, -2, 4, AGORA)["trabalhando"], 0)
	var sem: Dictionary = estado.duplicate(true)
	(sem["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = 0
	assert_eq(GranjaRegras.definir_trabalhando(sem, catalogo, 1, 4, AGORA)["trabalhando"], 0, "sem milharal")


func test_mudar_trabalhando_coleta_antes_pela_taxa_antiga() -> void:
	var e: Dictionary = _com_milharal(1)
	var novo: Dictionary = GranjaRegras.definir_trabalhando(e, catalogo, 0, 3, AGORA + 3600)
	assert_almost_eq(float(novo["milho"]), 6.0, 0.001)
	assert_eq(novo["trabalhando"], 0)


func test_motivos_para_nao_melhorar() -> void:
	var milharal: EstruturaDef = _def(EstruturaDef.MILHARAL)
	assert_eq(GranjaRegras.motivo_para_nao_melhorar(estado, milharal, 200.0, 5), "", "nivel 2: so dinheiro (fama 5)")
	assert_eq(GranjaRegras.motivo_para_nao_melhorar(estado, milharal, 199.0, 5), GranjaRegras.MOTIVO_DINHEIRO)
	var e: Dictionary = _com_milharal(0)
	assert_eq(GranjaRegras.motivo_para_nao_melhorar(e, milharal, 9999.0, 4), GranjaRegras.MOTIVO_FAMA % 5)
	(e["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = 2
	assert_eq(GranjaRegras.motivo_para_nao_melhorar(e, milharal, 9999.0, 99), GranjaRegras.MOTIVO_MILHO)
	(e["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = milharal.nivel_maximo()
	assert_eq(GranjaRegras.motivo_para_nao_melhorar(e, milharal, 9999.0, 99), GranjaRegras.MOTIVO_MAXIMO)


func test_melhorar_sobe_o_nivel_e_cobra() -> void:
	var milharal: EstruturaDef = _def(EstruturaDef.MILHARAL)
	var feito: Dictionary = GranjaRegras.melhorar(estado, milharal, 300.0, 5)
	assert_eq(feito["dinheiro"], 200.0, "o custo do nivel 2 (o dinheiro devolvido e o custo cobrado)")
	assert_eq(GranjaRegras.nivel(feito["estado"], EstruturaDef.MILHARAL), 2)
	assert_eq(GranjaRegras.nivel(estado, EstruturaDef.MILHARAL), 1, "o estado de entrada nao muda")


func test_melhorar_desconta_o_milho() -> void:
	var milharal: EstruturaDef = _def(EstruturaDef.MILHARAL)
	var e: Dictionary = _com_milharal(0)
	(e["niveis"] as Dictionary)[EstruturaDef.MILHARAL] = 2
	e["milho"] = 35.0
	var feito: Dictionary = GranjaRegras.melhorar(e, milharal, 9999.0, 99)
	assert_eq(feito["dinheiro"], 500.0)
	assert_almost_eq(float((feito["estado"] as Dictionary)["milho"]), 5.0, 0.001)


func test_melhorar_sem_poder_nao_muda_nada() -> void:
	var feito: Dictionary = GranjaRegras.melhorar(estado, _def(EstruturaDef.MILHARAL), 0.0, 0)
	assert_eq(feito["dinheiro"], 0.0)
	assert_eq(feito["estado"], estado)


func test_poleiro_aumenta_o_plantel_e_banca_da_desconto() -> void:
	var e: Dictionary = estado.duplicate(true)
	(e["niveis"] as Dictionary)[EstruturaDef.POLEIRO] = 2
	(e["niveis"] as Dictionary)[EstruturaDef.BANCA] = 2
	assert_eq(GranjaRegras.capacidade_plantel(e, catalogo), 4)
	var desconto: float = GranjaRegras.desconto_banca(e, catalogo)
	assert_gt(desconto, 0.0)
	assert_eq(GranjaRegras.preco_com_desconto(100.0, e, catalogo), roundf(100.0 * (1.0 - desconto)))
	assert_eq(GranjaRegras.preco_com_desconto(100.0, estado, catalogo), 100.0, "nivel 1 nao da desconto")


func test_save_ausente_ou_invalido_e_estado_inicial() -> void:
	for bruto: Variant in [null, "x", 3, []]:
		assert_eq(GranjaRegras.de_dicionario(bruto, catalogo, AGORA), estado)


func test_save_ajusta_valores_fora_do_intervalo() -> void:
	var lido: Dictionary = GranjaRegras.de_dicionario(
		{
			"niveis": {"poleiro": 0, "milharal": 99.0, "paiol": "x", "intruso": 3},
			"milho": 1e9, "coletado_em": AGORA + 500, "trabalhando": 50,
		},
		catalogo, AGORA
	)
	assert_eq(GranjaRegras.nivel(lido, EstruturaDef.POLEIRO), 1, "nunca abaixo do nivel inicial")
	assert_eq(GranjaRegras.nivel(lido, EstruturaDef.MILHARAL), _def(EstruturaDef.MILHARAL).nivel_maximo())
	assert_eq(GranjaRegras.nivel(lido, EstruturaDef.PAIOL), 1, "nivel invalido fica no inicial")
	assert_false((lido["niveis"] as Dictionary).has("intruso"))
	assert_eq(lido["milho"], 40.0, "milho limitado ao paiol")
	assert_eq(lido["coletado_em"], AGORA, "coleta nunca no futuro")
	assert_eq(lido["trabalhando"], 5, "limitado as vagas")


func test_save_ida_e_volta_por_json() -> void:
	var e: Dictionary = _com_milharal(1)
	e["milho"] = 12.5
	var lido: Dictionary = GranjaRegras.de_dicionario(JSON.parse_string(JSON.stringify(e)), catalogo, AGORA)
	assert_eq(GranjaRegras.nivel(lido, EstruturaDef.MILHARAL), 1)
	assert_eq(lido["milho"], 12.5)
	assert_eq(lido["trabalhando"], 1)
	assert_eq(lido["coletado_em"], AGORA)
