extends GutTest

# M1 (roteiro novo): a notificacao do tigrinho (`Notificacao`: so "Recusar" funciona, o botao de aceitar foge e some) e a
# oferta que a fase concluida agenda em `LutaConcluida` (depois das falas). Save isolado; Global restaurado no after_each.

const NOTIF := preload("res://campanha/Notificacao.gd")
const CENA_NOTIFICACAO: String = "res://campanha/Notificacao.tscn"
const CENA_LUTA_CONCLUIDA: String = "res://menus/LutaConcluida.tscn"
const CAMINHO: String = "user://t_m1_notificacao.json"
const OFERTA: PackedStringArray = ["OFERTA DE TESTE", "REACAO DE TESTE"]

var _cenas: Array[String] = []
var _caminho_anterior: String = ""
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _passadas: PackedStringArray = []
var _vistas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _derrotas: Dictionary = {}
var _prologo: bool = false
var _granja: Dictionary = {}
var _oferta_anterior: PackedStringArray = []
var _cena_oferta_anterior: String = ""
var _cena_falas_anterior: String = ""
var _falas_anterior: PackedStringArray = []
var _luta_anterior: LutaDef = null
var _tipo_anterior: Variant = null
var _feitos_anteriores: Dictionary = {}


func before_each() -> void:
	Global.oferta_unico_botao = ""
	_caminho_anterior = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_vencidas = Dados.lutas_vencidas.duplicate()
	_passadas = Dados.lutas_passadas.duplicate()
	_vistas = Dados.introducoes_vistas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_derrotas = Dados.derrotas_seguidas.duplicate(true)
	_prologo = Dados.prologo_visto
	_granja = Dados.granja.duplicate(true)
	_oferta_anterior = Global.oferta_pendente.duplicate()
	_cena_oferta_anterior = Global.cena_apos_oferta
	_cena_falas_anterior = Global.cena_apos_falas
	_falas_anterior = Global.falas_pendentes.duplicate()
	_luta_anterior = Global.luta_campanha
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_feitos_anteriores = Global.feitos_luta.duplicate()
	_cenas.clear()
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()
	Global.oferta_pendente = OFERTA
	Global.cena_apos_oferta = Global.CENA_CAMPANHA
	Global.falas_apos_oferta = PackedStringArray()


func after_each() -> void:
	Dados.caminho_save = _caminho_anterior
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.lutas_vencidas = _vencidas
	Dados.lutas_passadas = _passadas
	Dados.introducoes_vistas = _vistas
	Dados.ovos = _ovos
	Dados.derrotas_seguidas = _derrotas
	Dados.prologo_visto = _prologo
	Dados.granja = _granja
	Global.oferta_pendente = _oferta_anterior
	Global.cena_apos_oferta = _cena_oferta_anterior
	Global.cena_apos_falas = _cena_falas_anterior
	Global.falas_pendentes = _falas_anterior
	Global.luta_campanha = _luta_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	Global.feitos_luta = _feitos_anteriores
	_apaga_arquivo()


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _registra_cena(cena: String) -> void:
	_cenas.append(cena)


func _monta_notificacao() -> Control:
	var cena: PackedScene = load(CENA_NOTIFICACAO) as PackedScene
	var tela: Control = cena.instantiate() as Control
	tela.trocar_cena = Callable(self, "_registra_cena")
	add_child_autofree(tela)
	return tela


func test_aceitar_foge_e_encolhe_nas_duas_primeiras_tentativas() -> void:
	var tela: Control = _monta_notificacao()
	var botao: Button = tela.get("botao_aceitar") as Button
	var rotulo: Label = tela.get("rotulo_reacao") as Label
	var tamanho_inicial: Vector2 = botao.size
	tela.call("tentar_aceitar")
	assert_eq(botao.position, NOTIF.FUGAS[0], "1a tentativa: o botao foge para o 1o lugar")
	assert_eq(botao.size, (tamanho_inicial * NOTIF.ENCOLHE).round(), "1a tentativa: encolhe")
	assert_true(botao.visible, "1a tentativa: segue na tela")
	assert_eq(rotulo.text, NOTIF.REACOES_DE_FUGA[0], "1a tentativa: reacao da fuga")
	var tamanho_1: Vector2 = botao.size
	tela.call("tentar_aceitar")
	assert_eq(botao.position, NOTIF.FUGAS[1], "2a tentativa: foge para o 2o lugar")
	assert_eq(botao.size, (tamanho_1 * NOTIF.ENCOLHE).round(), "2a tentativa: encolhe de novo")
	assert_true(botao.visible, "2a tentativa: ainda na tela")
	assert_eq(rotulo.text, NOTIF.REACOES_DE_FUGA[1], "2a tentativa: outra reacao")
	assert_eq(_cenas.size(), 0, "tentar aceitar nunca troca de cena")


func test_na_terceira_tentativa_o_botao_some_e_fica_desabilitado() -> void:
	var tela: Control = _monta_notificacao()
	var botao: Button = tela.get("botao_aceitar") as Button
	var rotulo: Label = tela.get("rotulo_reacao") as Label
	for _i: int in NOTIF.TENTATIVAS:
		tela.call("tentar_aceitar")
	assert_false(botao.visible, "3a tentativa: o botao some")
	assert_true(botao.disabled, "3a tentativa: desabilitado")
	assert_eq(rotulo.text, OFERTA[1], "3a tentativa: o Galo bica e a reacao e a da oferta")
	tela.call("tentar_aceitar")
	tela.call("tentar_aceitar")
	assert_eq(_cenas.size(), 0, "nunca aceita: nenhuma troca de cena mesmo apertando de mais")


func test_na_terceira_tentativa_sem_reacao_na_oferta_usa_a_padrao() -> void:
	Global.oferta_pendente = PackedStringArray(["so o texto"])
	var tela: Control = _monta_notificacao()
	var rotulo: Label = tela.get("rotulo_reacao") as Label
	for _i: int in NOTIF.TENTATIVAS:
		tela.call("tentar_aceitar")
	assert_eq(rotulo.text, NOTIF.REACAO_PADRAO, "oferta sem reacao: a frase padrao do Galo")


func test_recusar_vai_para_a_cena_apos_oferta_e_limpa_a_oferta() -> void:
	Global.cena_apos_oferta = "res://menus/Loja.tscn"
	var tela: Control = _monta_notificacao()
	tela.call("recusar")
	assert_eq(_cenas, ["res://menus/Loja.tscn"], "recusa leva ao destino guardado")
	assert_eq(Global.oferta_pendente.size(), 0, "a oferta some depois de recusar")


func test_luta_concluida_do_chefe_com_oferta_agenda_a_notificacao_depois_das_falas() -> void:
	TelaDebug._semear_campanha("granja_lenora", true)
	Dados.lutas_vencidas.append_array(
		PackedStringArray(["vila_seu_ze", "vila_tonhao", "vila_zuleide", "vila_juninho", "vila_kelly"])
	)
	var wendel: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), "vila_wendel")
	var vila: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "vila_pintinho")
	assert_not_null(wendel, "premissa: o chefe da Vila existe")
	Global.prepara_luta_campanha(wendel)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 0.0)
	Global.feitos_luta = {"duracao": 20.0, "virada": false, "pesados": 0, "esquivas": 0}
	Global.oferta_pendente = PackedStringArray()
	Global.cena_apos_falas = ""
	var cena: PackedScene = load(CENA_LUTA_CONCLUIDA) as PackedScene
	var tela: Control = cena.instantiate() as Control
	add_child_autofree(tela)
	assert_eq(Global.oferta_pendente, vila.oferta_tigrinho, "a oferta da Vila foi agendada")
	assert_eq(Global.cena_apos_oferta, Global.CENA_GRANJA, "recusar leva a granja (ela ja e do jogador)")
	assert_eq(Global.cena_apos_falas, Global.CENA_NOTIFICACAO, "as falas do chefe terminam na notificacao")
	assert_true(Global.falas_pendentes.has(wendel.falas_depois[0]), "as falas do chefe vem antes da notificacao")


func test_vencer_luta_sem_fechar_a_fase_nao_agenda_a_oferta() -> void:
	TelaDebug._semear_campanha("granja_lenora", true)
	Dados.lutas_vencidas.append("vila_seu_ze")
	var tonhao: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), "vila_tonhao")
	Global.prepara_luta_campanha(tonhao)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	Global.set_dados_luta(Global.resultado.GANHOU, 0.0)
	Global.feitos_luta = {"duracao": 20.0, "virada": false, "pesados": 0, "esquivas": 0}
	Global.oferta_pendente = PackedStringArray()
	var cena: PackedScene = load(CENA_LUTA_CONCLUIDA) as PackedScene
	add_child_autofree(cena.instantiate() as Control)
	assert_eq(Global.oferta_pendente.size(), 0, "fase ainda aberta: sem oferta")
	assert_ne(Global.cena_apos_falas, Global.CENA_NOTIFICACAO, "nao vai para a notificacao")


func test_derrota_no_chefe_que_nao_segue_na_derrota_nao_agenda_a_oferta() -> void:
	TelaDebug._semear_campanha("granja_lenora", true)
	Dados.lutas_vencidas.append_array(PackedStringArray(["vila_seu_ze", "vila_tonhao", "vila_kelly"]))
	var wendel: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), "vila_wendel")
	Global.prepara_luta_campanha(wendel)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	Global.set_dados_luta(Global.resultado.PERDEU, 0.0)
	Global.feitos_luta = {"duracao": 20.0, "virada": false, "pesados": 0, "esquivas": 0}
	Global.oferta_pendente = PackedStringArray()
	var cena: PackedScene = load(CENA_LUTA_CONCLUIDA) as PackedScene
	add_child_autofree(cena.instantiate() as Control)
	assert_eq(Global.oferta_pendente.size(), 0, "perder o chefe que nao segue na derrota: sem oferta")
	assert_false(Dados.lutas_vencidas.has("vila_wendel"), "a luta continua aberta para a revanche")
