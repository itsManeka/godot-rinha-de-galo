extends GutTest

# M1 (roteiro novo): painel da chocadeira (`PainelChocadeira`, nos 4 estados), o texto da etiqueta e o desenho da granja
# (`Granja`, `ArteGranja`), e a chocadeira so na cena da granja depois da fase que a entrega. Relogio injetado; save isolado.

const GRANJA := preload("res://granja/Granja.gd")
const CENA_GRANJA: String = "res://granja/Granja.tscn"
const CAMINHO: String = "user://t_m1_chocadeira.json"
const AGORA: int = 1000

var _t: int = AGORA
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


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_relogio_anterior = Dados.relogio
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
	Dados.lutas_passadas = _passadas
	Dados.introducoes_vistas = _vistas
	Dados.ovos = _ovos
	Dados.derrotas_seguidas = _derrotas
	Dados.prologo_visto = _prologo
	Dados.granja = _granja
	_apaga_arquivo()


func _relogio() -> int:
	return _t


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _vazia() -> Dictionary:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	return GranjaRegras.estado_inicial(catalogo, AGORA)


func _chocando() -> Dictionary:
	return GranjaRegras.por_para_chocar(_vazia(), "misterioso", 3600, AGORA)


func _painel() -> PainelChocadeira:
	var painel: PainelChocadeira = PainelChocadeira.new()
	add_child_autofree(painel)
	return painel


func _ids_da_granja() -> PackedStringArray:
	var ids: PackedStringArray = []
	var bairro: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "granja_lenora")
	assert_not_null(bairro, "fase da granja existe")
	for luta: LutaDef in bairro.lutas:
		ids.append(luta.id)
	return ids


func _monta_granja() -> Control:
	var cena: PackedScene = load(CENA_GRANJA) as PackedScene
	var tela: Control = cena.instantiate() as Control
	add_child_autofree(tela)
	return tela


func test_texto_do_tempo_em_segundos_minutos_e_horas() -> void:
	assert_eq(PainelChocadeira.texto_do_tempo(0), "0 s", "zero")
	assert_eq(PainelChocadeira.texto_do_tempo(-5), "0 s", "negativo nunca aparece")
	assert_eq(PainelChocadeira.texto_do_tempo(40), "40 s", "segundos")
	assert_eq(PainelChocadeira.texto_do_tempo(59), "59 s", "ultimo segundo antes do minuto")
	assert_eq(PainelChocadeira.texto_do_tempo(60), "1 min", "um minuto")
	assert_eq(PainelChocadeira.texto_do_tempo(61), "2 min", "minuto parcial arredonda para cima")
	assert_eq(PainelChocadeira.texto_do_tempo(720), "12 min", "minutos")
	assert_eq(PainelChocadeira.texto_do_tempo(3599), "60 min", "quase uma hora: arredonda para 60 min")
	assert_eq(PainelChocadeira.texto_do_tempo(3600), "1 h 00 min", "uma hora")
	assert_eq(PainelChocadeira.texto_do_tempo(7325), "2 h 02 min", "horas e minutos")


func test_icone_do_ovo_por_tipo_e_os_arquivos_existem() -> void:
	assert_eq(PainelChocadeira.icone_do_ovo("misterioso"), "ovo_misterioso.png", "misterioso")
	assert_eq(PainelChocadeira.icone_do_ovo("chefe:Galo Esquisito"), "ovo_chefe.png", "ovo de chefe")
	assert_eq(PainelChocadeira.icone_do_ovo(""), "ovo_comum.png", "vazio: o comum")
	for nome: String in ["ovo_misterioso.png", "ovo_chefe.png", "ovo_comum.png"]:
		assert_true(ResourceLoader.exists(PainelChocadeira.PASTA_ICONES + nome), "icone existe: %s" % nome)


func test_painel_vazia_sem_ovo_mostra_o_aviso_e_nao_tem_botoes() -> void:
	var painel: PainelChocadeira = _painel()
	painel.atualizar(_vazia(), PackedStringArray(), AGORA, false)
	assert_eq(painel.rotulo_estado.text, PainelChocadeira.TEXTO_SEM_OVO, "vazia sem ovo: avisa de onde vem o ovo")
	assert_false(painel.botao_recolher.visible, "sem galo pronto: sem Recolher")
	assert_eq(painel.botoes_de_ovo.size(), 0, "sem ovo guardado: nenhum botao")
	assert_eq(painel.rotulo_tempo.text, "", "sem tempo para mostrar")


func test_painel_vazia_com_ovos_lista_um_botao_por_ovo_e_limita_a_tres() -> void:
	var painel: PainelChocadeira = _painel()
	painel.atualizar(_vazia(), PackedStringArray(["misterioso", "chefe:Galo Esquisito"]), AGORA, false)
	assert_eq(painel.rotulo_estado.text, PainelChocadeira.TEXTO_VAZIA, "vazia com ovos: convida a escolher")
	assert_eq(painel.botoes_de_ovo.size(), 2, "um botao por ovo")
	assert_eq(painel.botoes_de_ovo[0].text, "Ovo misterioso (1 h 00 min)", "texto do primeiro")
	assert_eq(painel.botoes_de_ovo[1].text, "Ovo de Galo Esquisito (2 h 00 min)", "texto do de chefe")
	var muitos: PackedStringArray = PackedStringArray(["misterioso", "misterioso", "misterioso", "misterioso"])
	painel.atualizar(_vazia(), muitos, AGORA, false)
	assert_eq(painel.botoes_de_ovo.size(), PainelChocadeira.MAX_NA_LISTA, "quatro ovos: so tres botoes na lista")


func test_painel_chocando_mostra_o_tempo_e_nao_oferece_recolher() -> void:
	var painel: PainelChocadeira = _painel()
	painel.atualizar(_chocando(), PackedStringArray(["misterioso"]), AGORA, false)
	assert_eq(painel.rotulo_estado.text, "Chocando: Ovo misterioso", "nome do ovo chocando")
	assert_eq(painel.rotulo_tempo.text, "Falta 1 h 00 min.", "faltam 1 hora")
	assert_false(painel.botao_recolher.visible, "ainda nao rachou: sem Recolher")
	assert_eq(painel.botoes_de_ovo.size(), 0, "chocando: a lista de ovos some")
	painel.atualizar(_chocando(), PackedStringArray(), AGORA + 3000, false)
	assert_eq(painel.rotulo_tempo.text, "Falta 10 min.", "o tempo anda com o relogio")


func test_painel_pronta_oferece_recolher_e_com_plantel_cheio_desabilita_com_motivo() -> void:
	var painel: PainelChocadeira = _painel()
	painel.atualizar(_chocando(), PackedStringArray(), AGORA + 3600, false)
	assert_eq(painel.rotulo_estado.text, "Ovo misterioso\nO ovo rachou!", "pronta: o ovo rachou")
	assert_true(painel.botao_recolher.visible, "pronta: Recolher aparece")
	assert_false(painel.botao_recolher.disabled, "com vaga: Recolher habilitado")
	assert_eq(painel.botao_recolher.text, PainelChocadeira.ROTULO_RECOLHER, "rotulo do botao")
	assert_eq(painel.rotulo_motivo.text, "", "com vaga: sem motivo")
	painel.atualizar(_chocando(), PackedStringArray(), AGORA + 3600, true)
	assert_true(painel.botao_recolher.visible, "plantel cheio: Recolher continua visivel")
	assert_true(painel.botao_recolher.disabled, "plantel cheio: Recolher desabilitado")
	assert_eq(painel.rotulo_motivo.text, PainelChocadeira.TEXTO_PLANTEL_CHEIO, "plantel cheio: diz o motivo")


func test_texto_da_chocadeira_na_etiqueta_da_granja() -> void:
	assert_eq(GRANJA.texto_da_chocadeira(_vazia(), 0, AGORA), "Chocadeira", "vazia sem ovo")
	assert_eq(GRANJA.texto_da_chocadeira(_vazia(), 1, AGORA), "Chocadeira: 1 ovo", "um ovo guardado")
	assert_eq(GRANJA.texto_da_chocadeira(_vazia(), 3, AGORA), "Chocadeira: 3 ovos", "varios ovos")
	assert_eq(GRANJA.texto_da_chocadeira(_chocando(), 0, AGORA), "Chocadeira: 1 h 00 min", "chocando: o tempo")
	assert_eq(GRANJA.texto_da_chocadeira(_chocando(), 0, AGORA + 3600), "Chocadeira: nasceu!", "pronta")


func test_desenho_da_chocadeira_por_estado_e_os_pngs_existem() -> void:
	assert_eq(ArteGranja.desenho_da_chocadeira(_vazia(), AGORA), ArteGranja.CHOCADEIRA_VAZIA, "vazia")
	assert_eq(ArteGranja.desenho_da_chocadeira(_chocando(), AGORA), ArteGranja.CHOCADEIRA_CHOCANDO, "chocando")
	assert_eq(ArteGranja.desenho_da_chocadeira(_chocando(), AGORA + 3600), ArteGranja.CHOCADEIRA_PRONTA, "pronta")
	for nome: String in [ArteGranja.CHOCADEIRA_VAZIA, ArteGranja.CHOCADEIRA_CHOCANDO, ArteGranja.CHOCADEIRA_PRONTA]:
		assert_true(ResourceLoader.exists(ArteGranja.PASTA + nome + ".png"), "png existe: %s" % nome)


func test_chocadeira_nao_existe_na_granja_antes_da_fase_que_a_entrega() -> void:
	var tela: Control = _monta_granja()
	assert_null(tela.find_child("Alvo_chocadeira", true, false), "sem a fase da granja: sem chocadeira")
	assert_null(tela.find_child("Etiqueta_chocadeira", true, false), "sem a fase da granja: sem etiqueta")


func test_chocadeira_aparece_na_granja_com_a_fase_concluida_e_mostra_a_etiqueta() -> void:
	Dados.lutas_vencidas = _ids_da_granja()
	Dados.ovos = PackedStringArray(["misterioso"])
	var tela: Control = _monta_granja()
	assert_not_null(tela.find_child("Alvo_chocadeira", true, false), "com a fase: a chocadeira e tocavel")
	var etiqueta: Label = tela.find_child("Etiqueta_chocadeira", true, false) as Label
	assert_not_null(etiqueta, "com a fase: a etiqueta existe")
	assert_eq(etiqueta.text, "Chocadeira: 1 ovo", "etiqueta com o ovo guardado")
