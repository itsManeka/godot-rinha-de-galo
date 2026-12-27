class_name AlbumReliquias
extends Panel

## Album das reliquias da Lenora, aberto pelo caixote do Galo: doze medalhoes (as nao achadas em silhueta), o contador e,
## ao tocar uma achada, o titulo e a historia dela (`Reliquias`). So mostra.

signal fechar_pedido
## O jogador quer a luta secreta (so ha botao com `oferecer_secreta`).
signal secreta_pedida

const TEXTO_SECRETA: String = "Acordar o Prata"
const AREA_SECRETA: Rect2 = Rect2(228.0, 6.0, 142.0, 36.0)
const TAMANHO: Vector2 = Vector2(424.0, 196.0)
const COLUNAS: int = 4
const LADO: float = 42.0
const PASSO: Vector2 = Vector2(46.0, 48.0)
const ORIGEM: Vector2 = Vector2(12.0, 46.0)
const SILHUETA: Color = Color(0.0, 0.0, 0.0, 0.5)
const COR_ACHADA: Color = Color(0.98, 0.9, 0.66)
const COR_ENTERRADA: Color = Color(0.72, 0.63, 0.47)
const TITULO: String = "Relíquias da Lenora"
const TITULO_ENTERRADA: String = "Ainda enterrada"
const TEXTO_ENTERRADA: String = "Roce o mato e ponha um galo com Faro para ciscar: ela está em algum lote."
const TITULO_VAZIO: String = "Nada achado ainda"

var medalhoes: Array[Button] = []
var rotulo_contador: Label = null
var rotulo_titulo: Label = null
var rotulo_texto: Label = null
var botao_fechar: Button = null
var botao_secreta: Button = null
## Medalhao aberto; -1 sem nenhum.
var escolhida: int = -1
var _achadas: Array[bool] = []


func _init() -> void:
	name = "Album"
	size = TAMANHO


func _ready() -> void:
	var titulo: Label = PecasUI.rotulo_placa(self, TITULO, Rect2(12.0, 10.0, 250.0, 24.0))
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_contador = PecasUI.rotulo_placa(self, "", Rect2(290.0, 10.0, 70.0, 24.0))
	rotulo_contador.name = "Contador"
	rotulo_contador.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_contador.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	botao_fechar = PecasUI.botao(self, "", Rect2(376.0, 4.0, 42.0, 42.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(PainelEstrutura.ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	for i: int in Reliquias.TOTAL:
		var botao: Button = Button.new()
		botao.name = "Medalhao%d" % i
		botao.position = ORIGEM + Vector2(PASSO.x * float(i % COLUNAS), PASSO.y * float(i / COLUNAS))
		botao.size = Vector2(LADO, LADO)
		add_child(botao)
		var icone: TextureRect = PecasUI.imagem(botao, ArteLotes.textura("tesouro_reliquia"), Vector2(5.0, 5.0))
		icone.name = "Icone"
		botao.pressed.connect(mostrar.bind(i))
		medalhoes.append(botao)
		_achadas.append(false)
	PecasUI.faixa(self, Rect2(200.0, 46.0, 212.0, 138.0), Color(0.149, 0.063, 0.047, 0.1))
	rotulo_titulo = PecasUI.rotulo_placa(self, "", Rect2(206.0, 50.0, 200.0, 28.0), true)
	rotulo_titulo.name = "Titulo"
	rotulo_titulo.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	rotulo_texto = PecasUI.rotulo_placa(self, "", Rect2(206.0, 80.0, 202.0, 102.0), true)
	rotulo_texto.name = "Texto"


## `reliquias` sao os ids do save (`reliquia:r01`). `aberta` = indice a mostrar; -1 abre a primeira achada.
func atualizar(reliquias: Array, aberta: int = -1) -> void:
	var total: int = 0
	for i: int in Reliquias.TOTAL:
		_achadas[i] = reliquias.has(LotesRegras.RELIQUIAS[i])
		total += 1 if _achadas[i] else 0
	rotulo_contador.text = "%d/%d" % [total, Reliquias.TOTAL]
	var alvo: int = aberta
	if alvo < 0:
		alvo = _achadas.find(true)
	if alvo >= 0:
		mostrar(alvo)
		return
	_pintar()
	rotulo_titulo.text = TITULO_VAZIO
	rotulo_texto.text = TEXTO_ENTERRADA


## Com as doze achadas, o contador da lugar ao botao da luta secreta.
func oferecer_secreta() -> void:
	if botao_secreta != null:
		return
	rotulo_contador.visible = false
	botao_secreta = PecasUI.botao(self, TEXTO_SECRETA, AREA_SECRETA, true)
	botao_secreta.name = "Secreta"
	PecasUI.texto_escuro(botao_secreta)
	botao_secreta.pressed.connect(func() -> void: secreta_pedida.emit())


func achada(indice: int) -> bool:
	return _achadas[indice]


func mostrar(indice: int) -> void:
	escolhida = indice
	_pintar()
	rotulo_titulo.text = Reliquias.titulo(indice) if _achadas[indice] else TITULO_ENTERRADA
	rotulo_texto.text = Reliquias.texto(indice) if _achadas[indice] else TEXTO_ENTERRADA


func _pintar() -> void:
	for i: int in medalhoes.size():
		var caixa: StyleBoxFlat = StyleBoxFlat.new()
		caixa.bg_color = COR_ACHADA if _achadas[i] else COR_ENTERRADA
		caixa.set_corner_radius_all(int(LADO / 2.0))
		caixa.set_border_width_all(3 if i == escolhida else 1)
		caixa.border_color = PecasUI.COR_ALERTA if i == escolhida else PecasUI.COR_CONTORNO
		for estado: String in ["normal", "hover", "pressed", "focus"]:
			medalhoes[i].add_theme_stylebox_override(estado, caixa)
		(medalhoes[i].get_node("Icone") as TextureRect).modulate = Color.WHITE if _achadas[i] else SILHUETA
