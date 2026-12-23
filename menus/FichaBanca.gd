class_name FichaBanca
extends Panel

## Ficha de um item da banca, na moldura dos paineis da granja: o ovo (ou a racao) grande, a silhueta do Galo que vai
## nascer, o Dom de granja da familia e um unico botao de comprar com a moeda. So mostra: quem compra e a `Loja`.

signal comprar_pedido(item: String)
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(288.0, 192.0)
const ITEM_RACAO: String = "racao"
const NOME_RACAO: String = "Ração Especial"
const TEXTO_RACAO: String = "Deixa um Galo mais forte, rápido e resistente. Use no Aviário (até %d por galo)."
const TEXTO_MISTERIO: String = "???"
const TEXTO_VAI_NASCER: String = "vai nascer"
const SILHUETA: Color = Color(0.13, 0.07, 0.05, 1.0)

var item: String = ""
var rotulo_nome: Label = null
var arte: TextureRect = null
var silhueta: TextureRect = null
var rotulo_misterio: Label = null
var rotulo_dom: Label = null
var rotulo_texto: Label = null
var rotulo_tenho: Label = null
var botao_comprar: Button = null
var botao_fechar: Button = null


func _init() -> void:
	name = "Ficha"
	size = TAMANHO


func _ready() -> void:
	rotulo_nome = PecasUI.rotulo_placa(self, "", Rect2(12.0, 8.0, 224.0, 24.0))
	rotulo_nome.name = "Nome"
	rotulo_nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_fechar = PecasUI.botao(self, "", Rect2(242.0, 4.0, 42.0, 42.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(PainelEstrutura.ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	PecasUI.faixa(self, Rect2(10.0, 92.0, 76.0, 7.0), Color(0.45, 0.27, 0.13))
	arte = PecasUI.imagem(self, null, Vector2(16.0, 36.0), Vector2(64.0, 64.0))
	arte.name = "Arte"
	silhueta = PecasUI.imagem(self, null, Vector2(96.0, 28.0), Vector2(96.0, 96.0))
	silhueta.name = "Silhueta"
	silhueta.modulate = SILHUETA
	rotulo_misterio = PecasUI.rotulo_placa(self, TEXTO_MISTERIO, Rect2(198.0, 52.0, 76.0, 24.0))
	rotulo_misterio.name = "Misterio"
	rotulo_misterio.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_tenho = PecasUI.rotulo_placa(self, "", Rect2(198.0, 76.0, 84.0, 14.0))
	rotulo_tenho.name = "Tenho"
	rotulo_dom = PecasUI.rotulo_placa(self, "", Rect2(12.0, 106.0, 264.0, 14.0))
	rotulo_dom.name = "Dom"
	rotulo_dom.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	rotulo_texto = PecasUI.rotulo_placa(self, "", Rect2(12.0, 119.0, 268.0, 26.0), true)
	rotulo_texto.name = "Texto"
	botao_comprar = PecasUI.botao(self, "", Rect2(12.0, 146.0, 264.0, 42.0), true)
	botao_comprar.name = "Comprar"
	botao_comprar.icon = load("res://assets/hud_luta/ic_moeda_16.png") as Texture2D
	PecasUI.texto_escuro(botao_comprar)
	botao_comprar.pressed.connect(func() -> void: comprar_pedido.emit(item))


## Ovo de `familia`: a silhueta e a da raca que nasce (nome em segredo); `preco` ja com o desconto da granja.
func mostrar_ovo(familia: String, raca: String, preco: float, preco_cheio: float, dinheiro: float) -> void:
	item = familia
	rotulo_nome.text = Familias.nome(familia)
	arte.texture = load(Familias.icone(familia)) as Texture2D
	silhueta.texture = retrato_da_raca(raca)
	silhueta.visible = true
	rotulo_misterio.visible = true
	rotulo_tenho.position = Vector2(198.0, 76.0)
	rotulo_tenho.text = TEXTO_VAI_NASCER
	rotulo_dom.text = "Dom de granja: %s" % Familias.dom_nome(familia)
	rotulo_texto.position.y = 119.0
	rotulo_texto.text = Familias.dom_texto(familia)
	_atualiza_botao(preco, preco_cheio, dinheiro)


func mostrar_racao(preco: float, preco_cheio: float, dinheiro: float, tenho: int) -> void:
	item = ITEM_RACAO
	rotulo_nome.text = NOME_RACAO
	arte.texture = arte_da_racao()
	silhueta.visible = false
	rotulo_misterio.visible = false
	rotulo_tenho.position = Vector2(100.0, 64.0)
	rotulo_tenho.text = "Você tem %d" % tenho
	rotulo_dom.text = ""
	rotulo_texto.position.y = 110.0
	rotulo_texto.text = TEXTO_RACAO % Balanceamento.padrao().racao_teto
	_atualiza_botao(preco, preco_cheio, dinheiro)


func _atualiza_botao(preco: float, preco_cheio: float, dinheiro: float) -> void:
	var falta: bool = dinheiro < preco
	botao_comprar.disabled = falta
	if falta:
		botao_comprar.text = "Falta dinheiro (%s)" % Loja.texto_preco(preco, preco_cheio)
	else:
		botao_comprar.text = "Comprar  %s" % Loja.texto_preco(preco, preco_cheio)


static func arte_da_racao() -> Texture2D:
	var folha: Texture2D = load("res://assets/composicao/racao_especial/racao_especial.png") as Texture2D
	return RecorteFolha.recorte(folha, Rect2(0.0, 0.0, 32.0, 32.0))


## Retrato 96x96 da raca (o mesmo da ficha do Galo), pintado de escuro por quem usa.
static func retrato_da_raca(raca: String) -> Texture2D:
	var retrato: Texture2D = RecorteFolha.retrato_composicao(raca)
	if retrato != null:
		return retrato
	var galo: Galo = GaloManager.get_galo_por_raca(raca)
	if galo == null or galo.get_sprite() == null:
		return null
	return RecorteFolha.ampliado_no_quadro(RecorteFolha.quadro_frente(galo.get_sprite()), RecorteFolha.ESCALA_FALLBACK)
