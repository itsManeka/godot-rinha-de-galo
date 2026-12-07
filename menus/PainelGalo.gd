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


func preenche(galo: Galo) -> void:
	raca.text = galo.get_raca()
	_ajusta_fonte_do_nome()
	tamanho.text = Formato.decimal(galo.get_tamanho())
	forca.text = str(galo.get_forca())
	velocidade.text = str(galo.get_velocidade_maxima())
	resistencia.text = str(galo.get_resistencia())
	descricao.text = str(galo.get_descricao())
	rolagem.scroll_vertical = 0
	retrato.texture = _retrato_de(galo)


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
