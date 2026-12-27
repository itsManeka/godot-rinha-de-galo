extends GutTest

# Lacunas da auditoria do M2: entrega da granja (milharal no nivel 1 e migracao), tutorial da granja (logica), temperamento
# de Plymouth Rock e American Game, nome padrao "Treze", finta do Gambá Fingido, aviso da fantasia e loja sem galo pronto.

const DELTA: float = 1.0 / 60.0
const SEMENTE: int = 4242
const RACA_RIR: String = "Rhode Island Red"
const AGORA: int = 1_000_000


var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


# --- 1. Entrega da granja: milharal, poleiro e paiol no nivel 1 ---

func test_milharal_vem_no_nivel_1_com_a_granja() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var estado: Dictionary = GranjaRegras.estado_inicial(catalogo, AGORA)
	for id: String in [EstruturaDef.MILHARAL, EstruturaDef.POLEIRO, EstruturaDef.PAIOL]:
		assert_eq(GranjaRegras.nivel(estado, id), 1, "%s vem no nivel 1 (de graca)" % id)


func test_milharal_nivel_1_nao_cobra_a_construcao() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var milharal: EstruturaDef = null
	for def: EstruturaDef in catalogo:
		if def.id == EstruturaDef.MILHARAL:
			milharal = def
	assert_not_null(milharal)
	# O custo do nivel 2 vem na posicao 1 da tabela; a posicao 0 (o R$ 80 antigo) nao existe mais como cobranca
	assert_eq(milharal.custos_dinheiro[0], 0.0, "o nivel 1 nao custa dinheiro")
	assert_eq(milharal.custos_dinheiro[1], 200.0, "o nivel 2 custa o que custava antes")


func test_save_com_milharal_0_sobe_para_1_e_idempotente() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var bruto: Dictionary = {"niveis": {EstruturaDef.MILHARAL: 0, EstruturaDef.POLEIRO: 1}, "milho": 0.0}
	var uma: Dictionary = GranjaRegras.de_dicionario(bruto, catalogo, AGORA)
	assert_eq(GranjaRegras.nivel(uma, EstruturaDef.MILHARAL), 1, "save antigo ganha o milharal de graca")
	var de_novo: Dictionary = GranjaRegras.de_dicionario(
		JSON.parse_string(JSON.stringify(uma)), catalogo, AGORA
	)
	assert_eq(GranjaRegras.nivel(de_novo, EstruturaDef.MILHARAL), 1, "carregar de novo nao muda nada")


func test_save_com_milharal_acima_do_inicial_nao_desce() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var bruto: Dictionary = {"niveis": {EstruturaDef.MILHARAL: 3}}
	var lido: Dictionary = GranjaRegras.de_dicionario(bruto, catalogo, AGORA)
	assert_eq(GranjaRegras.nivel(lido, EstruturaDef.MILHARAL), 3, "a migracao so sobe ao nivel inicial")


# --- 2. Tutorial da granja (logica pura) ---

func test_tutorial_ensina_so_na_granja_ganha_e_nao_vista() -> void:
	assert_true(TutorialGranja.deve_ensinar({}, true), "primeira visita depois de ganhar a granja")
	assert_false(TutorialGranja.deve_ensinar({}, false), "sem a granja nao ensina")
	assert_false(TutorialGranja.deve_ensinar({"tutorial_visto": true}, true), "visto nao repete")


func test_tutorial_avanca_so_pelo_passo_atual_em_ordem() -> void:
	var t: TutorialGranja = TutorialGranja.new()
	assert_eq(t.alvo(), "milharal", "primeiro passo: o milharal")
	assert_false(t.avanca(TutorialGranja.Passo.MAIS), "fora de ordem nao avanca")
	assert_true(t.avanca(TutorialGranja.Passo.MILHARAL))
	assert_eq(t.alvo(), "chocadeira", "depois, a chocadeira")
	assert_true(t.avanca(TutorialGranja.Passo.CHOCAR))
	assert_false(t.concluido(), "falta recolher")
	assert_true(t.avanca(TutorialGranja.Passo.RECOLHER))
	assert_eq(t.alvo(), "Mais", "com o galo novo, o botao Mais")
	assert_true(t.avanca(TutorialGranja.Passo.MAIS))
	assert_false(t.concluido(), "depois do galo vem o mato")
	assert_true(t.avanca(TutorialGranja.Passo.ROCAR))
	assert_true(t.avanca(TutorialGranja.Passo.CISCAR))
	assert_false(t.concluido(), "falta o tesouro")
	assert_true(t.avanca(TutorialGranja.Passo.TESOURO))
	assert_true(t.concluido(), "sete passos e fim")
	assert_false(t.avanca(TutorialGranja.Passo.TESOURO), "fim nao avanca mais")


func test_tutorial_pode_ser_pulado_e_tem_fala() -> void:
	var t: TutorialGranja = TutorialGranja.new()
	assert_ne(t.texto(), "", "todo passo tem fala")
	t.pular()
	assert_true(t.concluido(), "pular encerra")


func test_granja_guarda_o_tutorial_visto_no_save() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var estado: Dictionary = GranjaRegras.estado_inicial(catalogo, AGORA)
	assert_false(bool(estado[TutorialGranja.CHAVE_VISTO]), "novo: nao visto")
	estado[TutorialGranja.CHAVE_VISTO] = true
	var lido: Dictionary = GranjaRegras.de_dicionario(
		JSON.parse_string(JSON.stringify(estado)), catalogo, AGORA
	)
	assert_true(bool(lido[TutorialGranja.CHAVE_VISTO]), "o visto sobrevive ao save")


# --- 3. Temperamento: contra-atacador (C no roteiro) ---

func test_plymouth_rock_e_american_game_sao_contra_atacador() -> void:
	assert_eq(GaloManager.get_galo_por_raca("Plymouth Rock").temperamento, "contra_atacador")
	assert_eq(GaloManager.get_galo_por_raca("American Game").temperamento, "contra_atacador")


# --- 9. Nome padrao do primeiro galo ---

func test_nome_padrao_do_primeiro_galo_e_treze() -> void:
	assert_eq(Dados.NOME_INICIAL, "Treze")


func test_nome_do_galo_sobrevive_ao_save() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca(RACA_RIR)
	galo.nome = "Treze"
	var dicionario: Dictionary = SaveUsuario.para_dicionario(10.0, [galo], 0)
	var lido: Variant = SaveUsuario.de_dicionario(JSON.parse_string(JSON.stringify(dicionario)))
	assert_not_null(lido)
	var lido_galo: Galo = (lido["galos"] as Array)[0] as Galo
	assert_eq(lido_galo.nome, "Treze")


func test_save_antigo_sem_nome_fica_vazio() -> void:
	var dicionario: Dictionary = SaveUsuario.para_dicionario(10.0, [GaloManager.get_galo_por_raca(RACA_RIR)], 0)
	var item: Dictionary = (dicionario["galos"] as Array)[0] as Dictionary
	item.erase("nome")
	var lido: Variant = SaveUsuario.de_dicionario(JSON.parse_string(JSON.stringify(dicionario)))
	var lido_galo: Galo = (lido["galos"] as Array)[0] as Galo
	assert_eq(lido_galo.nome, "", "campo ausente = vazio, nao quebra")


# --- 6. Finta do Gambá Fingido ---

func _lutador(posicao: Vector2) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.get_galo_por_raca(RACA_RIR), Controlador.new())
	l.fisica_manual = true
	l.position = posicao
	return l


func test_finta_comeca_e_desfaz_o_preparo_leve() -> void:
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = SEMENTE
	var ia: ControladorIA = ControladorIA.new(Temperamento.por_id("agressivo"), NivelIA.por_numero(3), sorteio)
	ia.centro_do_ringue = Vector2.ZERO
	ia.finta_intervalo = 4.0
	var eu: Lutador = _lutador(Vector2(-10.0, 0.0))
	var outro: Lutador = _lutador(Vector2(10.0, 0.0))
	var cmd: Comando = ia.comando(eu, outro, DELTA)
	assert_true(cmd.atacar, "a finta comeca um golpe")
	eu.passo(cmd, DELTA)
	assert_eq(eu.estado, Lutador.Estado.PREPARANDO, "o preparo comeca")
	var ticks_preparando: int = 0
	for i: int in 20:
		cmd = ia.comando(eu, outro, DELTA)
		assert_false(cmd.atacar and eu.estado != Lutador.Estado.PREPARANDO, "nao solta golpe fora do preparo")
		eu.passo(cmd, DELTA)
		if eu.estado == Lutador.Estado.PREPARANDO:
			ticks_preparando += 1
		else:
			break
	assert_eq(eu.estado, Lutador.Estado.LIVRE, "a finta cancela e volta ao LIVRE, sem golpe")
	assert_lte(ticks_preparando, 6, "cancela logo no comeco do preparo leve")


func test_finta_desligada_nao_ataca_sem_motivo() -> void:
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = SEMENTE
	var ia: ControladorIA = ControladorIA.new(Temperamento.por_id("agressivo"), NivelIA.por_numero(3), sorteio)
	ia.centro_do_ringue = Vector2.ZERO
	var eu: Lutador = _lutador(Vector2(-10.0, 0.0))
	var outro: Lutador = _lutador(Vector2(10.0, 0.0))
	var cmd: Comando = ia.comando(eu, outro, DELTA)
	assert_eq(ia.finta_intervalo, 0.0, "sem finta por padrao")
	assert_false(cmd.atacar and ia._finta_em > 0.0, "sem finta nao ha preparo de finta")


# --- 7. Aviso da fantasia ---

func test_fantasia_avisa_balanca_antes_de_cair_uma_vez_por_carga() -> void:
	var fantasia: TruqueChefe.Fantasia = TruqueChefe.Fantasia.new()
	watch_signals(fantasia)
	fantasia.ao_carga_do_rival(0.5)
	assert_signal_emit_count(fantasia, "avisou", 0, "abaixo do limiar nao avisa")
	fantasia.ao_carga_do_rival(0.8)
	assert_signal_emit_count(fantasia, "avisou", 1, "passou de 75%: avisa")
	fantasia.ao_carga_do_rival(0.95)
	assert_signal_emit_count(fantasia, "avisou", 1, "a mesma carga nao avisa de novo")
	fantasia.ao_carga_do_rival(0.1)
	fantasia.ao_carga_do_rival(0.8)
	assert_signal_emit_count(fantasia, "avisou", 2, "carga nova avisa de novo")


func test_fantasia_caida_nao_avisa_mais() -> void:
	var fantasia: TruqueChefe.Fantasia = TruqueChefe.Fantasia.new()
	fantasia.caiu = true
	watch_signals(fantasia)
	fantasia.ao_carga_do_rival(0.9)
	assert_signal_emit_count(fantasia, "avisou", 0, "sem fantasia nao ha o que balancar")


# --- 8. Loja sem galo pronto ---

func test_loja_nao_vende_galo_pronto_so_racao() -> void:
	var cena: PackedScene = load("res://menus/Loja.tscn") as PackedScene
	var loja: Node = autofree(cena.instantiate())
	# A prateleira e montada no _ready: so dentro da arvore
	add_child(loja)
	assert_null(loja.find_child("Galo", true, false), "sem o Galo Aleatorio")
	assert_null(loja.find_child("GaloEsp", true, false), "sem o Galo Especial")
	assert_not_null(loja.get_node_or_null("ItemList/Racao"), "a racao continua")
