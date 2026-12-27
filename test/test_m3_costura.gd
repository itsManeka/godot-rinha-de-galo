extends GutTest

# M3 costura: o caminho real pela `Dados` (relogio e save isolados): comprar ovo -> estoque -> chocadeira -> galo no
# plantel; escalar galo -> lote roçado -> ciscar -> recolher -> recurso somado e gravado. Migracao de save antigo.

const CAMINHO: String = "user://t_m3_costura.json"
const AGORA: int = 1000
const FOLEGO_ROCAR_LOTE_1: int = 1620

var _t: int = AGORA
var _caminho_anterior: String = ""
var _relogio_anterior: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _fama: int = 0
var _granja: Dictionary = {}


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_vencidas = Dados.lutas_vencidas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_fama = Dados.fama
	_granja = Dados.granja.duplicate(true)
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
	Dados.lutas_vencidas = _vencidas
	Dados.ovos = _ovos
	Dados.fama = _fama
	Dados.granja = _granja
	_apaga_arquivo()


func _relogio() -> int:
	return _t


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


## Abre a chocadeira e os lotes (a granja e a chocadeira so abrem depois da fase que as entrega).
func _abre_a_granja() -> void:
	var ids: PackedStringArray = []
	var bairro: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "granja_lenora")
	for luta: LutaDef in bairro.lutas:
		ids.append(luta.id)
	Dados.lutas_vencidas = ids


func test_comprar_ovo_de_familia_poe_o_ovo_no_estoque_e_cobra() -> void:
	_abre_a_granja()
	Dados.dinheiro = 1000.0
	var motivo: String = Dados.compra_ovo_familia(Familias.PRATA_DA_CASA)
	assert_eq(motivo, "", "comprou")
	assert_eq(Dados.ovos, PackedStringArray(["familia:prata_da_casa:Canela-Preta"]), "o ovo leva a raca que nasce")
	assert_eq(Dados.dinheiro, 1000.0 - BancaRegras.PRECO_OVO_FAMILIA, "cobrou o preco do ovo")


func test_compra_sem_dinheiro_nao_poe_ovo_no_estoque() -> void:
	_abre_a_granja()
	Dados.dinheiro = 10.0
	assert_eq(Dados.compra_ovo_familia(Familias.PRATA_DA_CASA), BancaRegras.MOTIVO_DINHEIRO, "falta dinheiro")
	assert_eq(Dados.ovos.size(), 0, "nada entrou no estoque")
	assert_eq(Dados.dinheiro, 10.0, "nada foi cobrado")


func test_familia_esgotada_nao_vende_mais_ovo() -> void:
	Dados.dinheiro = 9999.0
	Dados.adiciona_galo(GaloManager.get_galo_por_raca("Índio Combatente"))
	Dados.adiciona_galo(GaloManager.get_galo_por_raca("Canela-Preta"))
	assert_eq(Dados.compra_ovo_familia(Familias.PRATA_DA_CASA), BancaRegras.MOTIVO_SEM_OVO, "voce ja tem todas")


func test_ovo_comprado_choca_e_o_galo_vai_para_o_plantel() -> void:
	_abre_a_granja()
	Dados.dinheiro = 1000.0
	assert_eq(Dados.compra_ovo_familia(Familias.PRATA_DA_CASA), "", "comprou")
	assert_eq(Dados.poe_para_chocar(0), "", "pos o ovo na chocadeira")
	assert_eq(Dados.ovos.size(), 0, "o ovo saiu do estoque")
	_t = AGORA + 3600
	var nascido: Galo = Dados.recolhe_da_chocadeira()
	assert_not_null(nascido, "o galo nasceu")
	assert_eq(nascido.get_raca(), "Canela-Preta", "nasce a raca do ovo")
	assert_true(Dados.racas_do_plantel().has("Canela-Preta"), "entrou no plantel")


func test_costura_rocar_ciscar_recolher_soma_o_recurso_e_grava() -> void:
	_abre_a_granja()
	Dados.fama = 0
	Dados.adiciona_galo(GaloManager.get_galo_por_raca("American Game"))
	assert_eq(Dados.roca_lote("lote_01", "American Game"), "", "o galo de Fôlego roça o lote 1")
	_t = AGORA + FOLEGO_ROCAR_LOTE_1
	assert_eq(Dados.cisca_lote("lote_01", "Índio Combatente"), "", "o galo com Faro cisca o lote limpo")
	_t += 7200
	var antes: float = Dados.dinheiro
	var achado: Dictionary = Dados.recolhe_achado("lote_01")
	assert_eq(str(achado["motivo"]), "", "recolheu")
	assert_eq(str(achado["achado"]), "moedas", "o primeiro achado do lote 1")
	assert_eq(Dados.dinheiro, antes + LotesRegras.VALOR_MOEDAS, "as moedas entraram no dinheiro")
	var lido: Variant = SaveUsuario.le(CAMINHO)
	assert_eq(float((lido as Dictionary)["dinheiro"]), antes + LotesRegras.VALOR_MOEDAS, "o dinheiro foi para o save")
	var granja: Dictionary = GranjaRegras.de_dicionario(SaveUsuario.bloco(CAMINHO, "granja"), EstruturaDef.catalogo(), _t)
	var entrada: Dictionary = (granja["lotes"] as Dictionary)["lote_01"]
	assert_eq(str(entrada["estado"]), LotesRegras.ESTADO_LIMPO, "o lote voltou a limpo no save")
	assert_eq(int(entrada["achados"]), 1, "um achado tirado da lista")


func test_achado_de_bugiganga_vai_para_os_enfeites_do_save() -> void:
	_abre_a_granja()
	Dados.fama = 0
	Dados.adiciona_galo(GaloManager.get_galo_por_raca("American Game"))
	Dados.roca_lote("lote_01", "American Game")
	_t = AGORA + FOLEGO_ROCAR_LOTE_1
	Dados.cisca_lote("lote_01", "Índio Combatente")
	_t += 7200
	Dados.recolhe_achado("lote_01")
	Dados.cisca_lote("lote_01", "Índio Combatente")
	_t += 7200
	var segundo: Dictionary = Dados.recolhe_achado("lote_01")
	assert_eq(str(segundo["achado"]), "bugiganga:pedra_pintada", "o segundo achado da lista")
	var granja: Dictionary = GranjaRegras.de_dicionario(SaveUsuario.bloco(CAMINHO, "granja"), EstruturaDef.catalogo(), _t)
	assert_eq(Array(granja["enfeites"]), ["bugiganga:pedra_pintada"], "o enfeite foi gravado")


func test_lote_bloqueado_por_fama_nao_roca_na_costura() -> void:
	_abre_a_granja()
	Dados.fama = 0
	assert_eq(Dados.roca_lote("lote_12", "Índio Combatente"), "Falta fama: 10.", "lote distante pede fama")


func test_granja_de_save_antigo_ganha_lotes_enfeites_e_reliquias_vazios() -> void:
	var antiga: Dictionary = {"niveis": {}, "milho": 3.0, "coletado_em": AGORA, "trabalhando": 0}
	var granja: Dictionary = GranjaRegras.de_dicionario(antiga, EstruturaDef.catalogo(), AGORA)
	assert_eq((granja["lotes"] as Dictionary).size(), 12, "doze lotes em mato")
	assert_eq(Array(granja["enfeites"]), [], "sem enfeites")
	assert_eq(Array(granja["reliquias"]), [], "sem reliquias")
	assert_eq(float(granja["milho"]), 3.0, "o resto da granja e preservado")
	var de_novo: Dictionary = GranjaRegras.de_dicionario(granja, EstruturaDef.catalogo(), AGORA)
	assert_eq(de_novo["lotes"], granja["lotes"], "migrar de novo nao muda os lotes")
