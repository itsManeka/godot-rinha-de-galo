extends Panel

# Ficha do galo (f770 T7, `painel_galo.yaml`): placa creme com nome, retrato, 4 atributos e descricao que rola dentro da
# placa. Reusado pelo Aviario e pelo Rei dos Galos: a API publica e `preenche(galo)`.

# Nome da raca: fonte da cena (20) e piso de legibilidade; encolhe de 1 em 1 ate o nome caber no no `Raca`
const FONTE_NOME_MAXIMA: int = 20
const FONTE_NOME_MINIMA: int = 8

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
	_ajusta_altura_da_rolagem()
	var barra: ScrollBar = rolagem.get_v_scroll_bar()
	barra.changed.connect(_atualiza_indicio)
	barra.value_changed.connect(_atualiza_indicio_valor)
	descricao.resized.connect(_atualiza_indicio)
	rolagem.resized.connect(_atualiza_indicio)
	_atualiza_indicio()


func _atualiza_indicio_valor(_valor: float) -> void:
	_atualiza_indicio()


# f853a: seta para baixo na margem de baixo da placa, abaixo da janela da descricao, enquanto ainda ha texto para rolar
# (descricao maior que a janela e fim ainda nao alcancado); descricao curta ou rolagem no fim: sem seta.
func _atualiza_indicio() -> void:
	var sobra: float = descricao.size.y - rolagem.size.y
	var falta_rolar: bool = sobra > 0.5 and float(rolagem.scroll_vertical) < sobra - 1.0
	indicio.visible = falta_rolar
	indicio.position = Vector2(rolagem.position.x + rolagem.size.x - 12.0, rolagem.position.y + rolagem.size.y + 2.0)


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
