extends GutTest

# Tutorial da granja chega ao fim em todo estado de save (1 galo inclusive), agindo so pelas acoes da tela.

const CAMINHO: String = "user://t_f975_tutorial.json"
const AGORA: int = 10 * 86400 + 43200
const LONGO: int = 7200

var _t: int = AGORA
var _caminho: String = ""
var _relogio: Callable = Callable()
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _fama: int = 0
var _granja_antes: Dictionary = {}
## Segundos que o ovo posto pela tela levou (-1: nenhum foi posto).
var _tempo_do_ovo: int = -1


func before_each() -> void:
	_caminho = Dados.caminho_save
	_relogio = Dados.relogio
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_vencidas = Dados.lutas_vencidas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_fama = Dados.fama
	_granja_antes = Dados.granja.duplicate(true)
	_t = AGORA
	_tempo_do_ovo = -1
	Dados.relogio = func() -> int: return _t
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()
	var ids: PackedStringArray = []
	for id_bairro: String in ["beco", "sarjeta", "granja_lenora"]:
		for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro).lutas:
			ids.append(luta.id)
	Dados.lutas_vencidas = ids


func after_each() -> void:
	Dados.caminho_save = _caminho
	Dados.relogio = _relogio
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.lutas_vencidas = _vencidas
	Dados.ovos = _ovos
	Dados.fama = _fama
	Dados.granja = _granja_antes
	_apaga_arquivo()


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


# --- montagem do save ---

func _galos_no_plantel(quantos: int) -> void:
	while Dados.galos.size() < quantos:
		Dados.galos.append(GaloManager.get_galo_por_raca("Brahma"))


func _ovos_guardados(quantos: int) -> void:
	for i: int in quantos:
		Dados.ovos.append(Ovos.MISTERIOSO)


func _chocando(segundos: int) -> void:
	Dados.granja = GranjaRegras.por_para_chocar(Dados.granja, Ovos.MISTERIOSO, segundos, _t)


func _pronto_em() -> int:
	return int(Dados.granja["chocadeira"]["pronto_em"])


func _abre_granja() -> Control:
	var tela: Control = (load(Global.CENA_GRANJA) as PackedScene).instantiate()
	add_child_autofree(tela)
	return tela


# --- acoes da tela ---

func _toca_construcao(tela: Control, id: String) -> void:
	((tela.get("construcoes") as Dictionary)[id]["alvo"] as Button).pressed.emit()


func _toca_chocadeira(tela: Control) -> void:
	(tela.get("alvo_chocadeira") as Button).pressed.emit()


func _painel_milharal(tela: Control) -> PainelEstrutura:
	return tela.get("painel") as PainelEstrutura


func _painel_choca(tela: Control) -> PainelChocadeira:
	return tela.get("painel_chocadeira") as PainelChocadeira


func _painel_do_lote(tela: Control) -> PainelLote:
	return tela.get("painel_lote") as PainelLote


func _fecha(tela: Control) -> void:
	for painel: Variant in [_painel_milharal(tela), _painel_choca(tela), _painel_do_lote(tela)]:
		if painel != null:
			(painel.get("botao_fechar") as Button).pressed.emit()
			return


func _tutorial(tela: Control) -> TutorialGranja:
	return tela.get("tutorial") as TutorialGranja


## Faz a acao que o passo atual pede, pelos botoes da tela.
func _age(tela: Control) -> void:
	match _tutorial(tela).passo:
		TutorialGranja.Passo.MILHARAL:
			_toca_construcao(tela, EstruturaDef.MILHARAL)
		TutorialGranja.Passo.CHOCAR:
			if _painel_choca(tela) == null:
				_fecha(tela)
				_toca_chocadeira(tela)
			_painel_choca(tela).botoes_de_ovo[0].pressed.emit()
			_tempo_do_ovo = _pronto_em() - _t
		TutorialGranja.Passo.RECOLHER:
			if _painel_choca(tela) == null:
				_fecha(tela)
				_toca_chocadeira(tela)
			if not _painel_choca(tela).botao_recolher.visible:
				_t += TutorialGranja.SEGUNDOS_DE_TUTORIAL
				tela.call("_process", 1.0)
			_painel_choca(tela).botao_recolher.pressed.emit()
		TutorialGranja.Passo.MAIS:
			if _painel_milharal(tela) == null:
				_fecha(tela)
				_toca_construcao(tela, EstruturaDef.MILHARAL)
			(_painel_milharal(tela).find_child("Mais", true, false) as Button).pressed.emit()
		_:
			_fecha(tela)
			var lotes: LotesCena = tela.get("lotes")
			(lotes.vistas[TutorialGranja.LOTE]["alvo"] as Button).pressed.emit()
			if _painel_do_lote(tela) != null:
				_painel_do_lote(tela).botao_acao.pressed.emit()
				_t += TutorialGranja.SEGUNDOS_DE_TUTORIAL + 1
				tela.call("atualizar")


## Joga o tutorial ate o fim e devolve os passos exibidos, na ordem.
func _joga_ate_o_fim(tela: Control) -> Array:
	var passos: Array = []
	for i: int in 20:
		if _tutorial(tela) == null:
			break
		var passo: int = _tutorial(tela).passo
		if passos.is_empty() or passos.back() != passo:
			passos.append(passo)
		_age(tela)
	assert_null(tela.get("tutorial"), "o tutorial chega ao fim sem Pular")
	assert_true(bool(Dados.granja[TutorialGranja.CHAVE_VISTO]), "e grava o visto")
	return passos


func _nomes(passos: Array) -> Array:
	var nomes: Array = []
	for passo: int in passos:
		nomes.append(TutorialGranja.Passo.keys()[passo])
	return nomes


const COMPLETO: Array = ["MILHARAL", "CHOCAR", "RECOLHER", "MAIS", "ROCAR", "CISCAR", "TESOURO"]
const SEM_CHOCAR: Array = ["MILHARAL", "RECOLHER", "MAIS", "ROCAR", "CISCAR", "TESOURO"]


# --- cenarios ---

func test_c2410_um_galo_um_ovo_passa_pelos_sete_passos() -> void:
	_ovos_guardados(1)
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), COMPLETO)
	assert_eq(_tempo_do_ovo, TutorialGranja.SEGUNDOS_DE_TUTORIAL, "o ovo do tutorial leva segundos")


func test_c2411_um_galo_dois_ovos_sobra_um() -> void:
	_ovos_guardados(2)
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), COMPLETO)
	assert_eq(Dados.ovos.size(), 1, "sobra um ovo na reserva")


func test_c2412_ovo_de_duas_horas_e_encurtado_e_gravado() -> void:
	_chocando(LONGO)
	var tela: Control = _abre_granja()
	_age(tela)
	assert_eq(_pronto_em(), _t + TutorialGranja.SEGUNDOS_DE_TUTORIAL, "faltam segundos")
	var salvo: Dictionary = SaveUsuario.bloco(CAMINHO, Dados.BLOCO_GRANJA)
	assert_eq(int(salvo["chocadeira"]["pronto_em"]), _t + TutorialGranja.SEGUNDOS_DE_TUTORIAL, "e o save tem o valor")
	var passos: Array = [TutorialGranja.Passo.MILHARAL]
	passos.append_array(_joga_ate_o_fim(tela))
	assert_eq(_nomes(passos), SEM_CHOCAR)


func test_c2413_ovo_reservado_e_outro_chocando_salta_o_chocar() -> void:
	_ovos_guardados(1)
	_chocando(LONGO)
	var tela: Control = _abre_granja()
	var passos: Array = _joga_ate_o_fim(tela)
	assert_eq(_nomes(passos), SEM_CHOCAR)
	assert_eq(Dados.ovos.size(), 1, "o ovo guardado fica")
	assert_false((tela.get("rotulo_mensagem") as Label).text.contains("ocupada"), "sem aviso de chocadeira ocupada")


func test_c2414_ovo_pronto_vai_direto_ao_recolher_sem_mexer_no_tempo() -> void:
	_chocando(0)
	var tela: Control = _abre_granja()
	var antes: int = _pronto_em()
	_t += 100
	_age(tela)
	assert_eq(TutorialGranja.Passo.keys()[_tutorial(tela).passo], "RECOLHER")
	assert_eq(_pronto_em(), antes, "ovo pronto nao e reescrito")


func test_c2415_dois_galos_chocadeira_vazia_vai_ao_mais() -> void:
	_galos_no_plantel(2)
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), ["MILHARAL", "MAIS", "ROCAR", "CISCAR", "TESOURO"])


func test_c2416_galo_ja_no_milharal_salta_o_mais() -> void:
	_galos_no_plantel(2)
	Dados.define_trabalhando(1)
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), ["MILHARAL", "ROCAR", "CISCAR", "TESOURO"])


func test_c2417_um_galo_sem_ovo_salta_ate_o_mato() -> void:
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), ["MILHARAL", "ROCAR", "CISCAR", "TESOURO"])


func test_c2418_plantel_cheio_salta_o_recolher_sem_mexer_no_ovo() -> void:
	_galos_no_plantel(Dados.capacidade_plantel())
	assert_true(Dados.plantel_cheio(), "fixture: plantel cheio")
	_chocando(LONGO)
	var antes: int = _pronto_em()
	var passos: Array = _joga_ate_o_fim(_abre_granja())
	assert_eq(_nomes(passos), ["MILHARAL", "MAIS", "ROCAR", "CISCAR", "TESOURO"])
	assert_eq(_pronto_em(), antes, "o ovo espera com o tempo dele")


# --- guia ---

func _area(tela: Control, no: Control) -> Rect2:
	var global: Rect2 = no.get_global_rect()
	return Rect2(global.position - tela.global_position, global.size)


func _alvo_do_passo(tela: Control) -> Rect2:
	return tela.call("_area_do_alvo", _tutorial(tela).alvo())


func _confere_guia(tela: Control, onde: String) -> void:
	if _tutorial(tela).no_lote():
		(tela.get("rolagem") as RolagemGranja).rolar_para(
			ArteLotes.centro(TutorialGranja.LOTE).x - PecasUI.QUADRO.x * 0.3
		)
		tela.call("_mostra_passo_do_tutorial")
	var rotulo: String = "%s %s" % [TutorialGranja.Passo.keys()[_tutorial(tela).passo], onde]
	var alvo: Rect2 = _alvo_do_passo(tela)
	assert_true(alvo.size != Vector2.ZERO, "%s: tem alvo" % rotulo)
	var guia: GuiaGranja = tela.get("guia")
	var anel: Control = guia.find_child("Anel", true, false)
	assert_eq(anel.position, alvo.position - GuiaGranja.FOLEGA_ANEL, "%s: anel no alvo" % rotulo)
	for nome: String in ["Tiao", "Fala", "Pular"]:
		var peca: Control = guia.find_child(nome, true, false)
		assert_false(Rect2(peca.position, peca.size).intersects(alvo), "%s: %s cobre o alvo" % [rotulo, nome])


func test_c2419_guia_tem_alvo_livre_em_cada_passo_e_painel() -> void:
	_ovos_guardados(1)
	var tela: Control = _abre_granja()
	var vistos: Array = []
	for i: int in 20:
		if _tutorial(tela) == null:
			break
		_fecha(tela)
		_confere_guia(tela, "fechado")
		if _tutorial(tela).passo == TutorialGranja.Passo.MAIS:
			var milharal: Button = (tela.get("construcoes") as Dictionary)[EstruturaDef.MILHARAL]["alvo"]
			assert_eq(_alvo_do_passo(tela), _area(tela, milharal), "MAIS fechado aponta o milharal")
			assert_string_contains((tela.get("guia") as GuiaGranja).texto_da_fala(), "Abra o milharal")
		tela.call("abrir_painel", EstruturaDef.MILHARAL)
		_confere_guia(tela, "milharal aberto")
		if _tutorial(tela).passo == TutorialGranja.Passo.CHOCAR:
			var fechar: Button = _painel_milharal(tela).botao_fechar
			assert_eq(_alvo_do_passo(tela), _area(tela, fechar), "CHOCAR com o milharal aberto aponta o Fechar")
		_fecha(tela)
		tela.call("abrir_chocadeira")
		_confere_guia(tela, "chocadeira aberta")
		_fecha(tela)
		tela.call("abrir_album")
		_confere_guia(tela, "album aberto")
		var fechar_album: Button = (tela.get("painel_album") as Node).get("botao_fechar")
		assert_eq(_alvo_do_passo(tela), _area(tela, fechar_album), "com o album aberto aponta o Fechar dele")
		fechar_album.pressed.emit()
		var passo: int = _tutorial(tela).passo
		if not vistos.has(passo):
			vistos.append(passo)
		_age(tela)
	assert_eq(_nomes(vistos), COMPLETO.slice(1), "a guia foi conferida em cada passo")


## Cor da placa creme de um painel aberto: o pixel do meio da textura do maior `Panel` texturizado dele.
func _creme_do_painel(painel: Control) -> Color:
	var candidatos: Array[Node] = painel.find_children("*", "Control", true, false)
	candidatos.append(painel)
	var placa: StyleBoxTexture = null
	var maior: float = 0.0
	for no: Node in candidatos:
		if not (no is Panel or no is PanelContainer):
			continue
		var estilo: StyleBoxTexture = (no as Control).get_theme_stylebox("panel") as StyleBoxTexture
		if estilo != null and (no as Control).size.length() > maior:
			maior = (no as Control).size.length()
			placa = estilo
	assert_not_null(placa, "o painel tem placa")
	var imagem: Image = placa.texture.get_image()
	return imagem.get_pixel(imagem.get_width() / 2, imagem.get_height() / 2)


## Alfa com que o traco de `no` chega a tela: o proprio `self_modulate` e o `modulate` dele e de quem esta acima.
func _alfa_na_tela(no: CanvasItem) -> float:
	var alfa: float = no.self_modulate.a
	var atual: CanvasItem = no
	while atual != null:
		alfa *= atual.modulate.a
		atual = atual.get_parent() as CanvasItem
	return alfa


func _luminancia(cor: Color) -> float:
	var linear: Color = cor.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## Razao de contraste WCAG.
func _contraste(a: Color, b: Color) -> float:
	var la: float = _luminancia(a)
	var lb: float = _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func test_anel_do_guia_tem_contorno_escuro_que_nao_pulsa_sobre_a_placa_creme() -> void:
	var tela: Control = _abre_granja()
	tela.call("abrir_painel", EstruturaDef.MILHARAL)
	var creme: Color = _creme_do_painel(_painel_milharal(tela))
	var guia: GuiaGranja = tela.get("guia")
	var anel: Panel = guia.find_child("Anel", true, false)
	var tracos: Array[Node] = anel.find_children("*", "Panel", false, false)
	assert_eq(tracos.size(), 2, "um contorno por fora e um por dentro")
	var por_fora: int = 0
	var por_dentro: int = 0
	for traco: Panel in tracos:
		por_fora += int(traco.position.x < 0.0 and traco.size.x > anel.size.x)
		por_dentro += int(traco.position.x > 0.0 and traco.size.x < anel.size.x)
		assert_eq(traco.mouse_filter, Control.MOUSE_FILTER_IGNORE, "o contorno nao recebe toque")
	assert_eq([por_fora, por_dentro], [1, 1], "dos dois lados do amarelo")
	var tween: Tween = guia.get("_tween")
	for instante: String in ["no alto do pulso", "no ponto mais baixo do pulso"]:
		if instante == "no ponto mais baixo do pulso":
			tween.custom_step(GuiaGranja.PULSO_SEGUNDOS)
			assert_lt(_alfa_na_tela(anel), 0.4, "o amarelo esta no ponto mais baixo")
		for traco: Panel in tracos:
			var cor: Color = (traco.get_theme_stylebox("panel") as StyleBoxFlat).border_color
			var efetiva: Color = creme.lerp(Color(cor, 1.0), cor.a * _alfa_na_tela(traco))
			assert_gte(_contraste(efetiva, creme), 3.0, "%s %s: contraste com o creme" % [traco.name, instante])


func test_c2420_anel_vai_do_tempo_ao_recolher_sem_toque() -> void:
	_chocando(LONGO)
	var tela: Control = _abre_granja()
	_age(tela)
	_fecha(tela)
	_toca_chocadeira(tela)
	var painel: PainelChocadeira = _painel_choca(tela)
	var anel: Control = (tela.get("guia") as GuiaGranja).find_child("Anel", true, false)
	assert_eq(anel.position, _area(tela, painel.rotulo_tempo).position - GuiaGranja.FOLEGA_ANEL, "contando: no tempo")
	_t += TutorialGranja.SEGUNDOS_DE_TUTORIAL + 1
	tela.call("_process", 1.0)
	assert_eq(anel.position, _area(tela, painel.botao_recolher).position - GuiaGranja.FOLEGA_ANEL, "pronto: no Recolher")


func test_c2421_fora_do_tutorial_o_ovo_leva_o_tempo_dele() -> void:
	Dados.marca_tutorial_granja_visto()
	_ovos_guardados(1)
	_chocando(LONGO)
	var antes: int = _pronto_em()
	var tela: Control = _abre_granja()
	_toca_construcao(tela, EstruturaDef.MILHARAL)
	assert_eq(_pronto_em(), antes, "nao encurta")
	assert_null(tela.get("guia"), "sem guia")
	_fecha(tela)
	Dados.granja = GranjaRegras.esvaziar_chocadeira(Dados.granja)
	_toca_chocadeira(tela)
	_painel_choca(tela).botoes_de_ovo[0].pressed.emit()
	var esperado: int = roundi(float(Ovos.segundos(Ovos.MISTERIOSO)) * Dados.fator_da_chocadeira())
	assert_eq(_pronto_em() - _t, esperado, "tempo da tabela")


func test_c2422_com_um_galo_o_mais_recusa() -> void:
	for visto: bool in [true, false]:
		Dados.granja[TutorialGranja.CHAVE_VISTO] = visto
		var tela: Control = _abre_granja()
		_toca_construcao(tela, EstruturaDef.MILHARAL)
		var mais: Button = _painel_milharal(tela).find_child("Mais", true, false)
		mais.pressed.emit()
		assert_eq(int(Dados.granja["trabalhando"]), 0, "o galo fica livre (visto=%s)" % visto)
		assert_eq((tela.get("rotulo_mensagem") as Label).text, str(tela.call("motivo_sem_vaga")), "diz o motivo")
