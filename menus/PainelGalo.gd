extends Panel

# Ficha do galo (f770 T7, `painel_galo.yaml`): placa creme com nome, retrato, 4 atributos e descricao que rola dentro da
# placa. Reusado pelo Aviario e pelo Rei dos Galos: a API publica e `preenche(galo)`.

# Nome da raca: fonte da cena (20) e piso de legibilidade; encolhe de 1 em 1 ate o nome caber no no `Raca`
const FONTE_NOME_MAXIMA: int = 20
const FONTE_NOME_MINIMA: int = 8

## Atributos em barra: escala comum a todos os galos (valor que enche a barra), icone e cor. A linha de cada um segue os
## nos `<nome>Texto` e `<nome>` da cena.
const ATRIBUTOS: Array[Dictionary] = [
	{"no": "Tamanho", "icone": "ic_tamanho", "maximo": 1.6, "cor": Color(0.85, 0.55, 0.2)},
	{"no": "Forca", "icone": "ic_forca", "maximo": 200.0, "cor": Color(0.82, 0.25, 0.16)},
	{"no": "Velocidade", "icone": "ic_velocidade", "maximo": 120.0, "cor": Color(0.35, 0.65, 0.22)},
	{"no": "Resistencia", "icone": "ic_resistencia", "maximo": 60.0, "cor": Color(0.2, 0.52, 0.78)},
]
const BARRA_ALTURA: float = 6.0
const BARRA_LARGURA_MINIMA: float = 4.0
## Jeito de lutar por temperamento (`Galo.temperamento`), em palavras.
const JEITOS: Dictionary = {
	"agressivo": "agressivo",
	"contra_atacador": "contra-atacador",
	"veloz": "veloz",
	"pesado": "pesado",
}
const JEITO_PADRAO: String = "equilibrado"
## Ficha resumida (selecao e aviario): a descricao mostra 2 linhas; "mais" abre o texto por cima dos atributos.
const LINHAS_DO_RESUMO: int = 2
const RESUMO_DIREITA: float = 286.0
const BOTAO_MAIS: Rect2 = Rect2(294.0, 148.0, 58.0, 36.0)
const TOPO_DO_TEXTO_ABERTO: float = 30.0
const COR_PAPEL: Color = Color(0.93, 0.85, 0.66)

## Barra cheia de cada atributo, pelo nome do no.
var barras: Dictionary = {}
var botao_mais: Button = null
var rotulo_jeito: Label = null

var _resumo: bool = false
var _aberta: bool = false
var _larguras: Dictionary = {}
var _fundo_do_texto: Panel = null

@onready var raca: Label = $Raca
@onready var retrato: TextureRect = $Retrato
@onready var tamanho: Label = $Tamanho
@onready var forca: Label = $Forca
@onready var velocidade: Label = $Velocidade
@onready var resistencia: Label = $Resistencia
@onready var rolagem: ScrollContainer = $Rolagem
@onready var descricao: RichTextLabel = $Rolagem/Descricao
@onready var indicio: Polygon2D = $IndicioRolagem


func _ready() -> void:
	_monta_barras()
	_ajusta_altura_da_rolagem()
	var barra: ScrollBar = rolagem.get_v_scroll_bar()
	barra.changed.connect(_atualiza_indicio)
	barra.value_changed.connect(_atualiza_indicio_valor)
	descricao.resized.connect(_atualiza_indicio)
	rolagem.resized.connect(_atualiza_indicio)
	_atualiza_indicio()


## Liga a ficha resumida: jeito de lutar, descricao em 2 linhas e o botao "mais".
func ativar_resumo() -> void:
	if _resumo:
		return
	_resumo = true
	rotulo_jeito = PecasUI.rotulo_placa(self, "", Rect2(16.0, 132.0, 272.0, 14.0))
	rotulo_jeito.name = "Jeito"
	rotulo_jeito.add_theme_font_override("font", ($ForcaTexto as Label).get_theme_font("font"))
	_fundo_do_texto = PecasUI.faixa(self, Rect2(), COR_PAPEL)
	_fundo_do_texto.name = "FundoDoTexto"
	move_child(rotulo_jeito, rolagem.get_index())
	move_child(_fundo_do_texto, rolagem.get_index())
	botao_mais = PecasUI.botao(self, "mais", BOTAO_MAIS)
	botao_mais.name = "Mais"
	botao_mais.pressed.connect(alternar_descricao)
	rolagem.offset_right = RESUMO_DIREITA
	# A seta embaixo ja diz que ha mais texto: sem a barra escura ao lado das 2 linhas
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	descricao.custom_minimum_size.x = 60.0
	_aplica_abertura(false)


## Abre ou recolhe a descricao inteira (so na ficha resumida).
func alternar_descricao() -> void:
	_aplica_abertura(not _aberta)


func descricao_aberta() -> bool:
	return _aberta


func _aplica_abertura(aberta: bool) -> void:
	_aberta = aberta
	var linha: int = _altura_de_linha()
	var linhas: int = LINHAS_DO_RESUMO
	if aberta:
		var altura: float = offset_bottom - offset_top + rolagem.offset_bottom - TOPO_DO_TEXTO_ABERTO
		linhas = maxi(LINHAS_DO_RESUMO, floori(altura / float(linha)))
	rolagem.offset_top = rolagem.offset_bottom - float(linhas * linha)
	rolagem.scroll_vertical = 0
	botao_mais.text = "menos" if aberta else "mais"
	_fundo_do_texto.visible = aberta
	var topo: float = offset_bottom - offset_top + rolagem.offset_top
	_fundo_do_texto.position = Vector2(8.0, topo - 3.0)
	_fundo_do_texto.size = Vector2(offset_right - offset_left - 16.0, float(linhas * linha) + 6.0)
	_atualiza_indicio.call_deferred()


# Icone, trilho e barra cheia de cada atributo, abaixo da descricao na ordem de desenho
func _monta_barras() -> void:
	for dados: Dictionary in ATRIBUTOS:
		var nome_no: String = dados["no"]
		var texto: Label = get_node(nome_no + "Texto") as Label
		var valor: Label = get_node(nome_no) as Label
		var meio: float = (texto.offset_top + texto.offset_bottom) / 2.0
		var icone: TextureRect = PecasUI.imagem(
			self, PecasUI.arte_de_menu(str(dados["icone"])), Vector2(texto.offset_left - 18.0, meio - 8.0)
		)
		icone.name = "Icone" + nome_no
		var inicio: float = texto.offset_left + 70.0
		var largura: float = valor.offset_left + 8.0 - inicio
		var area: Rect2 = Rect2(inicio, meio - BARRA_ALTURA / 2.0, largura, BARRA_ALTURA)
		var trilho: NinePatchRect = _barra("atributo_trilho", area)
		trilho.name = "Trilho" + nome_no
		var cheio: NinePatchRect = _barra("atributo_cheio", area)
		cheio.name = "Barra" + nome_no
		cheio.modulate = dados["cor"]
		barras[nome_no] = cheio
		_larguras[nome_no] = largura
		for no: Control in [icone, trilho, cheio]:
			move_child(no, rolagem.get_index())


func _barra(arte: String, area: Rect2) -> NinePatchRect:
	var no: NinePatchRect = NinePatchRect.new()
	no.texture = PecasUI.arte_de_menu(arte)
	no.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	no.patch_margin_left = 2
	no.patch_margin_top = 2
	no.patch_margin_right = 2
	no.patch_margin_bottom = 2
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(no)
	return no


func _enche_barras(galo: Galo) -> void:
	var valores: Dictionary = {
		"Tamanho": galo.get_tamanho(),
		"Forca": float(galo.get_forca()),
		"Velocidade": float(galo.get_velocidade_maxima()),
		"Resistencia": float(galo.get_resistencia()),
	}
	for dados: Dictionary in ATRIBUTOS:
		var nome_no: String = dados["no"]
		var fracao: float = clampf(float(valores[nome_no]) / float(dados["maximo"]), 0.0, 1.0)
		var cheio: NinePatchRect = barras[nome_no]
		cheio.size.x = maxf(BARRA_LARGURA_MINIMA, roundf(fracao * float(_larguras[nome_no])))


func _atualiza_indicio_valor(_valor: float) -> void:
	_atualiza_indicio()


# f853a: seta para baixo na margem de baixo da placa, abaixo da janela da descricao, enquanto ainda ha texto para rolar
# (descricao maior que a janela e fim ainda nao alcancado); descricao curta ou rolagem no fim: sem seta.
func _atualiza_indicio() -> void:
	var sobra: float = descricao.size.y - rolagem.size.y
	var falta_rolar: bool = sobra > 0.5 and float(rolagem.scroll_vertical) < sobra - 1.0
	indicio.visible = falta_rolar
	indicio.position = Vector2(rolagem.position.x + rolagem.size.x - 12.0, rolagem.position.y + rolagem.size.y + 2.0)
	if botao_mais != null:
		botao_mais.visible = _aberta or descricao.size.y > float(LINHAS_DO_RESUMO * _altura_de_linha()) + 0.5


# A janela da descricao mostra so linhas inteiras: a folga que a cena reserva (offset_bottom - offset_top, ja com os
# overrides da cena consumidora) vira N x altura de linha da fonte efetiva da `Descricao` (N = floor, minimo 1). A borda
# de baixo fica onde a cena a pos; o topo sobe/desce. A altura de linha e lida da fonte em runtime, nunca numero magico.
func _ajusta_altura_da_rolagem() -> void:
	var linha: int = _altura_de_linha()
	var folga: float = rolagem.offset_bottom - rolagem.offset_top
	var linhas: int = maxi(1, floori(folga / float(linha)))
	rolagem.offset_top = rolagem.offset_bottom - float(linhas * linha)


func _altura_de_linha() -> int:
	var fonte: Font = descricao.get_theme_font("normal_font")
	var corpo: int = descricao.get_theme_font_size("normal_font_size")
	return maxi(1, ceili(fonte.get_height(corpo)) + descricao.get_theme_constant("line_separation"))


func preenche(galo: Galo) -> void:
	raca.text = galo.get_raca()
	_ajusta_fonte_do_nome()
	tamanho.text = Formato.decimal(galo.get_tamanho())
	forca.text = str(galo.get_forca())
	velocidade.text = str(galo.get_velocidade_maxima())
	resistencia.text = str(galo.get_resistencia())
	_enche_barras(galo)
	if _resumo:
		rotulo_jeito.text = "Jeito de lutar: %s" % JEITOS.get(galo.temperamento, JEITO_PADRAO)
		_aplica_abertura(false)
	# Topo antes de trocar o texto: com o scroll preso no fim do galo longo anterior, o ScrollContainer mantinha a barra do
	# texto antigo ao entrar um galo curto. `reset_size` + `queue_sort` fazem a janela reavaliar a barra com o texto novo.
	rolagem.scroll_vertical = 0
	descricao.text = str(galo.get_descricao())
	descricao.reset_size()
	rolagem.queue_sort()
	rolagem.scroll_vertical = 0
	retrato.texture = _retrato_de(galo)
	_atualiza_indicio.call_deferred()


# Retrato da composicao (quadro 96x96 de `<raca>_retrato_galo.png`); raca sem retrato cai no quadro de frente do sprite do
# jogo, ampliado em escala inteira.
func _retrato_de(galo: Galo) -> Texture2D:
	var composicao: Texture2D = RecorteFolha.retrato_composicao(galo.get_raca())
	if composicao != null:
		return composicao
	var folha: Texture2D = galo.get_sprite()
	if folha == null:
		return null
	return RecorteFolha.ampliado_no_quadro(RecorteFolha.quadro_frente(folha), RecorteFolha.ESCALA_FALLBACK)


# O `Raca` corta o texto (`clip_text`): a fonte desce ate o nome caber na largura util do no (cena a cena a largura muda).
func _ajusta_fonte_do_nome() -> void:
	var fonte: Font = raca.get_theme_font("font")
	var largura: float = raca.offset_right - raca.offset_left - raca.get_theme_stylebox("normal").get_minimum_size().x
	var corpo: int = FONTE_NOME_MAXIMA
	while corpo > FONTE_NOME_MINIMA and fonte.get_string_size(raca.text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largura:
		corpo -= 1
	raca.add_theme_font_size_override("font_size", corpo)
