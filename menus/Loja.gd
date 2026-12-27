class_name Loja
extends Control

## Banca da Dona Neide: ela atras do balcao com uma fala curta e, ao lado, a prateleira com os sete ovos de familia
## (`BancaRegras`) e a racao. Tocar um item abre a ficha (`FichaBanca`), e e nela que se compra; o que se compra pula
## da prateleira para o estoque ao lado do balcao. Precos ja com o desconto da banca da granja. Galo nao se compra
## pronto (decisao 9 do roteiro): choca-se.

const SAUDACAO: String = "O que vai ser hoje?"
const FALA_FICHA: String = "Olha bem a casca. É coisa fina."
const FALA_TEM_TODAS: String = "Essa família você já tem toda."
const FALA_EM_BREVE: String = "Esse ainda não chegou. Em breve."
const FALA_OVO: String = "Leva com carinho pra chocadeira!"
const FALA_RACAO: String = "Comprou ração especial."
const FALA_SEM_DINHEIRO: String = "Dinheiro insuficiente."
const ROTULO_TEM_TODAS: String = "já tem todas"

## Prateleira: quatro colunas e duas fileiras; cada item e um alvo de 64x88 com o ovo em 2x e a etiqueta embaixo.
const ITEM: Vector2 = Vector2(64.0, 88.0)
const COLUNA_X: float = 4.0
const PASSO_X: float = 72.0
const FILEIRA_Y: float = 3.0
const PASSO_Y: float = 96.0
const COLUNAS: int = 4
const TABUA_Y: float = 56.0
const COR_ESTANTE: Color = Color(0.27, 0.15, 0.09)
const COR_TABUA: Color = Color(0.62, 0.4, 0.2)
const COR_TABUA_LUZ: Color = Color(0.8, 0.57, 0.31)
const COR_ETIQUETA: Color = Color(0.96, 0.89, 0.72)
const VISTO: Color = Color(0.75, 0.72, 0.68)
## Retrato da Dona Neide: quanto dura cada quadro (0 parado, 1 falando).
const QUADROS_FALA: Array[int] = [0, 1, 0, 1]
const SEGUNDOS_FALA: Array[float] = [1.6, 0.16, 0.18, 0.16]
const VOO_SEGUNDOS: float = 0.55
const VOO_ALTURA: float = 46.0

## Valor do parametro `cheats`; injetavel antes de entrar na arvore. `null` le o ambiente (`DebugArgs`).
var parametro_cheats: Variant = null
var _cheats_habilitados: bool = false
var _passo_fala: int = 0
var _resta_fala: float = SEGUNDOS_FALA[0]
## Por item ("racao" ou id da familia): o botao da prateleira.
var itens: Dictionary = {}
var ficha: FichaBanca = null
var rotulo_ovos: Label = null
var rotulo_racoes: Label = null
var _cesto: TextureRect = null

@onready var seu_dinheiro: Label = $SeuDinheiro
@onready var mensagem: Label = $Mensagem
@onready var linha_cheat: LineEdit = $CheatCodes
@onready var botao_cheat: Button = $Cheat
@onready var estante: Panel = $ItemList


func _process(delta: float) -> void:
	_resta_fala -= delta
	if _resta_fala > 0.0:
		return
	_passo_fala = (_passo_fala + 1) % QUADROS_FALA.size()
	_resta_fala = SEGUNDOS_FALA[_passo_fala]
	var quadro: float = Retratos.LADO * float(QUADROS_FALA[_passo_fala])
	($Vendedor as Sprite2D).region_rect = Rect2(quadro, 0.0, Retratos.LADO, Retratos.LADO)


func _ready() -> void:
	PecasUI.cenario(self, "fundo_loja")
	($Vendedor as Sprite2D).texture = Retratos.folha("DONA NEIDE")
	_monta_saldo()
	_monta_estante()
	_monta_estoque()
	MovimentoUI.entra_tela(estante)
	atualiza_vitrine()
	atualiza_seu_dinheiro()
	atualiza_mensagem(SAUDACAO)
	aplica_visibilidade_cheats(OS.is_debug_build())
	var cheats: Variant = parametro_cheats if parametro_cheats != null else DebugArgs.param("cheats")
	if not CheatsLoja.pedido(cheats):
		aplica_visibilidade_cheats(false)
	_aplicar_ajuste_de_debug(TelaDebug.consome_ajuste_loja())
	move_child($Voltar, -1)
	_foca_principal.call_deferred()


## "R$ N"; com o desconto da banca, o percentual vai junto ("R$ 90,00  -10%").
static func texto_preco(preco: float, preco_cheio: float) -> String:
	var texto: String = "R$ " + Formato.dinheiro(preco)
	if preco < preco_cheio and preco_cheio > 0.0:
		texto += "   -%d%%" % roundi((1.0 - preco / preco_cheio) * 100.0)
	return texto


func preco_da_racao() -> float:
	return Dados.preco_na_banca(Balanceamento.padrao().preco_racao)


func preco_do_ovo() -> float:
	return Dados.preco_na_banca(BancaRegras.PRECO_OVO_FAMILIA)


func vitrine() -> Array:
	return Dados.vitrine_da_banca()


# Ficha escura com a moeda atras do saldo
func _monta_saldo() -> void:
	var fundo_saldo: Panel = PecasUI.faixa(self, Rect2(20.0, 12.0, 116.0, 20.0))
	fundo_saldo.name = "FichaSaldo"
	var moeda: TextureRect = PecasUI.icone(self, "moeda", Vector2(26.0, 16.0))
	moeda.name = "Moeda"
	move_child(fundo_saldo, seu_dinheiro.get_index())
	move_child(moeda, seu_dinheiro.get_index())


# Estante de madeira: as tabuas primeiro (atras), depois um item sobre cada lugar
func _monta_estante() -> void:
	var madeira: StyleBoxFlat = PecasUI.caixa_escura(COR_ESTANTE)
	madeira.set_border_width_all(2)
	madeira.border_color = PecasUI.COR_CONTORNO
	madeira.set_corner_radius_all(5)
	estante.add_theme_stylebox_override("panel", madeira)
	for fileira: int in 2:
		var y: float = FILEIRA_Y + PASSO_Y * float(fileira) + TABUA_Y
		_tabua(Rect2(2.0, y, estante.size.x - 4.0, 9.0), COR_TABUA)
		_tabua(Rect2(2.0, y, estante.size.x - 4.0, 2.0), COR_TABUA_LUZ)
	var nomes: PackedStringArray = Familias.TODAS.duplicate()
	nomes.append(FichaBanca.ITEM_RACAO)
	for i: int in nomes.size():
		var canto: Vector2 = Vector2(COLUNA_X + PASSO_X * float(i % COLUNAS), FILEIRA_Y + PASSO_Y * float(i / COLUNAS))
		_monta_item(nomes[i], canto)


func _tabua(area: Rect2, cor: Color) -> void:
	var tabua: ColorRect = ColorRect.new()
	tabua.position = area.position
	tabua.size = area.size
	tabua.color = cor
	tabua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estante.add_child(tabua)


func _monta_item(id: String, canto: Vector2) -> void:
	var botao: Button = PecasUI.alvo(estante, Rect2(canto, ITEM))
	var racao: bool = id == FichaBanca.ITEM_RACAO
	botao.name = "Racao" if racao else "Ovo_" + id
	var textura: Texture2D = FichaBanca.arte_da_racao() if racao else load(Familias.icone(id)) as Texture2D
	var arte: TextureRect = PecasUI.imagem(botao, textura, Vector2.ZERO, Vector2(64.0, 64.0))
	arte.name = "Arte"
	var etiqueta: Panel = PecasUI.faixa(botao, Rect2(0.0, 60.0, 64.0, 18.0), COR_ETIQUETA)
	etiqueta.name = "Etiqueta"
	var moeda: TextureRect = PecasUI.icone(etiqueta, "moeda", Vector2(8.0, 3.0))
	moeda.name = "Moeda"
	var preco: Label = PecasUI.rotulo_placa(etiqueta, "", Rect2(0.0, 2.0, 64.0, 14.0))
	preco.name = "Preco"
	preco.add_theme_font_override("font", load("res://menus/fontes/FonteTextoPlaca.tres") as Font)
	botao.pressed.connect(tocar_item.bind(id))
	itens[id] = botao


# Estoque: o caixote com quantos ovos e racoes o jogador tem; e para la que a compra voa
func _monta_estoque() -> void:
	var fundo_estoque: Panel = PecasUI.faixa(self, Rect2(102.0, 218.0, 110.0, 36.0))
	fundo_estoque.name = "Estoque"
	_cesto = PecasUI.imagem(self, load("res://assets/granja/caixote.png") as Texture2D, Vector2(106.0, 222.0))
	_cesto.name = "Cesto"
	rotulo_ovos = PecasUI.rotulo(self, "", Rect2(136.0, 229.0, 24.0, 14.0))
	rotulo_ovos.name = "QuantosOvos"
	var saco: TextureRect = PecasUI.imagem(self, FichaBanca.arte_da_racao(), Vector2(159.0, 220.0))
	saco.name = "SacoRacao"
	rotulo_racoes = PecasUI.rotulo(self, "", Rect2(190.0, 229.0, 22.0, 14.0))
	rotulo_racoes.name = "QuantasRacoes"


## Redesenha as etiquetas e o estoque a partir de `Dados`. A familia sem raca apresentada some da estante; os itens tem
## posicao fixa, entao os outros nao se mexem.
func atualiza_vitrine() -> void:
	for linha: Dictionary in vitrine():
		var situacao: String = str(linha["situacao"])
		var botao: Button = itens[str(linha["familia"])]
		botao.visible = situacao != BancaRegras.SITUACAO_EM_BREVE
		if not botao.visible:
			continue
		var a_venda: bool = situacao == BancaRegras.SITUACAO_A_VENDA
		var arte: TextureRect = botao.get_node("Arte") as TextureRect
		arte.modulate = VISTO if situacao == BancaRegras.SITUACAO_TEM_TODAS else Color.WHITE
		var texto: String = str(roundi(preco_do_ovo())) if a_venda else ROTULO_TEM_TODAS
		_escreve_etiqueta(botao, texto, a_venda)
	_escreve_etiqueta(itens[FichaBanca.ITEM_RACAO] as Button, str(roundi(preco_da_racao())), true)
	rotulo_ovos.text = "x%d" % Dados.ovos.size()
	rotulo_racoes.text = "x%d" % Dados.get_qtd_racao()


func _escreve_etiqueta(botao: Button, texto: String, com_moeda: bool) -> void:
	var etiqueta: Panel = botao.get_node("Etiqueta") as Panel
	var caixa: StyleBoxFlat = PecasUI.caixa_escura(COR_ETIQUETA if com_moeda else PecasUI.COR_FAIXA)
	etiqueta.add_theme_stylebox_override("panel", caixa)
	(etiqueta.get_node("Moeda") as Control).visible = com_moeda
	var preco: Label = etiqueta.get_node("Preco") as Label
	preco.text = texto
	preco.position.x = 24.0 if com_moeda else 0.0
	preco.size.x = 40.0 if com_moeda else 64.0
	preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if com_moeda else HORIZONTAL_ALIGNMENT_CENTER
	preco.add_theme_color_override("font_color", PecasUI.COR_CONTORNO if com_moeda else PecasUI.COR_TEXTO)


## Toque num item: abre a ficha do que esta a venda; o resto a Dona Neide explica.
func tocar_item(id: String) -> void:
	if id != FichaBanca.ITEM_RACAO:
		for linha: Dictionary in vitrine():
			if str(linha["familia"]) == id and str(linha["situacao"]) != BancaRegras.SITUACAO_A_VENDA:
				fechar_ficha()
				var em_breve: bool = str(linha["situacao"]) == BancaRegras.SITUACAO_EM_BREVE
				atualiza_mensagem(FALA_EM_BREVE if em_breve else FALA_TEM_TODAS)
				return
	abrir_ficha(id)


func abrir_ficha(id: String) -> void:
	if ficha == null:
		ficha = FichaBanca.new()
		ficha.position = Vector2(178.0, 12.0)
		add_child(ficha)
		ficha.comprar_pedido.connect(comprar)
		ficha.fechar_pedido.connect(fechar_ficha)
		move_child($Voltar, -1)
	_preenche_ficha(id)
	if ficha.botao_comprar.disabled:
		atualiza_mensagem(FALA_SEM_DINHEIRO)
	else:
		atualiza_mensagem(SAUDACAO if id == FichaBanca.ITEM_RACAO else FALA_FICHA)
	var foco: Button = ficha.botao_fechar if ficha.botao_comprar.disabled else ficha.botao_comprar
	_focar.call_deferred(foco)


func _focar(botao: Variant) -> void:
	if is_instance_valid(botao) and (botao as Button).is_inside_tree():
		(botao as Button).grab_focus()


func _preenche_ficha(id: String) -> void:
	if id == FichaBanca.ITEM_RACAO:
		ficha.mostrar_racao(
			preco_da_racao(), Balanceamento.padrao().preco_racao, Dados.get_dinheiro(), Dados.get_qtd_racao()
		)
		return
	for linha: Dictionary in vitrine():
		if str(linha["familia"]) == id:
			ficha.mostrar_ovo(id, str(linha["raca"]), preco_do_ovo(), BancaRegras.PRECO_OVO_FAMILIA, Dados.get_dinheiro())


func fechar_ficha() -> void:
	if ficha == null:
		return
	var botao: Button = itens.get(ficha.item)
	remove_child(ficha)
	ficha.queue_free()
	ficha = null
	if botao != null and botao.is_inside_tree():
		botao.grab_focus()


## Compra o item da ficha: cobra, fecha a ficha e faz o que foi comprado voar para o estoque.
func comprar(id: String) -> void:
	if id == FichaBanca.ITEM_RACAO:
		_on_Racao_button_down()
		if mensagem.text != FALA_RACAO:
			return
	else:
		var motivo: String = Dados.compra_ovo_familia(id)
		if motivo != "":
			atualiza_mensagem(motivo)
			return
		atualiza_mensagem(FALA_OVO)
		atualiza_seu_dinheiro()
	fechar_ficha()
	atualiza_vitrine()
	_voar_para_o_estoque(id)


func _voar_para_o_estoque(id: String) -> void:
	var botao: Button = itens[id]
	var origem: TextureRect = botao.get_node("Arte") as TextureRect
	var voo: TextureRect = PecasUI.imagem(self, origem.texture, Vector2.ZERO, Vector2(32.0, 32.0))
	voo.name = "Voo"
	var de: Vector2 = estante.position + botao.position + Vector2(16.0, 16.0)
	var ate: Vector2 = _cesto.position + Vector2(-2.0, -6.0)
	voo.position = de
	var mover: Callable = func(t: float) -> void:
		voo.position = (de.lerp(ate, t) + Vector2(0.0, -sin(t * PI) * VOO_ALTURA)).round()
	var tween: Tween = create_tween()
	tween.tween_method(mover, 0.0, 1.0, VOO_SEGUNDOS)
	tween.tween_callback(voo.queue_free)
	tween.tween_property(_cesto, "position:y", 218.0, 0.08)
	tween.tween_property(_cesto, "position:y", 222.0, 0.1)


# Foco inicial no primeiro item que o saldo compra; senao cai no Voltar
func _foca_principal() -> void:
	if not is_inside_tree() or ficha != null:
		return
	var alvo: Button = $Voltar as Button
	for linha: Dictionary in vitrine():
		if str(linha["situacao"]) == BancaRegras.SITUACAO_A_VENDA and Dados.get_dinheiro() >= preco_do_ovo():
			alvo = itens[str(linha["familia"])]
			break
	if alvo == $Voltar and Dados.get_dinheiro() >= preco_da_racao():
		alvo = itens[FichaBanca.ITEM_RACAO]
	alvo.grab_focus()


func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file(Global.cena_de_volta())


func _on_Racao_button_down() -> void:
	if Dados.compra_racao() == "":
		atualiza_seu_dinheiro()
		atualiza_vitrine()
		atualiza_mensagem(FALA_RACAO)
	else:
		atualiza_mensagem(FALA_SEM_DINHEIRO)


func atualiza_seu_dinheiro() -> void:
	seu_dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	# Ponte do smoke: a fase `loja` e o saldo corrente (no _ready e depois de cada compra/cheat)
	GameState.publicar(PonteEstado.FASE_LOJA)


func atualiza_mensagem(texto: String) -> void:
	mensagem.text = texto


func aplica_visibilidade_cheats(is_debug: bool) -> void:
	_cheats_habilitados = CheatsLoja.habilitado(is_debug)
	if _cheats_habilitados:
		return
	if is_instance_valid(linha_cheat):
		linha_cheat.queue_free()
	if is_instance_valid(botao_cheat):
		botao_cheat.queue_free()


func _on_Cheat_button_down() -> void:
	if not is_instance_valid(linha_cheat):
		return
	atualiza_mensagem(CheatsLoja.aplica(linha_cheat.text, _cheats_habilitados))
	atualiza_seu_dinheiro()
	atualiza_vitrine()


# Alvos de debug (`TelaDebug`): sem os campos de cheat no print e, se pedida, a ficha de um ovo aberta.
func _aplicar_ajuste_de_debug(ajuste: Dictionary) -> void:
	if ajuste.is_empty():
		return
	aplica_visibilidade_cheats(false)
	if ajuste.has("ficha"):
		abrir_ficha(str(ajuste["ficha"]))
