extends Panel

# Ficha do galo (f770 T7, `painel_galo.yaml`): placa creme com nome, retrato, 4 atributos e descricao que rola dentro da
# placa. Reusado pelo Aviario e pelo Rei dos Galos: a API publica e `preenche(galo)`.

const PASTA_RETRATOS: String = "res://assets/composicao/retratos/"
# Folha 3x3 do galo; o quadro 6 (coluna 0, linha 2) e o de frente, o mesmo do item da lista
const FRAMES_SHEET: int = 3
const COLUNA_RETRATO_SHEET: int = 0
const LINHA_RETRATO_SHEET: int = 2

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
	tamanho.text = str(galo.get_tamanho())
	forca.text = str(galo.get_forca())
	velocidade.text = str(galo.get_velocidade_maxima())
	resistencia.text = str(galo.get_resistencia())
	descricao.text = str(galo.get_descricao())
	rolagem.scroll_vertical = 0
	retrato.texture = _retrato_de(galo)


# Retrato da composicao (`<raca>_retrato_galo.png`); raca sem retrato cai no quadro de frente do sprite do jogo.
func _retrato_de(galo: Galo) -> Texture2D:
	var slug: String = galo.get_raca().to_lower().replace(" ", "_")
	var caminho: String = "%s%s_retrato_galo.png" % [PASTA_RETRATOS, slug]
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	var folha: Texture2D = galo.get_sprite()
	if folha == null:
		return null
	var lado: Vector2 = folha.get_size() / float(FRAMES_SHEET)
	var recorte: AtlasTexture = AtlasTexture.new()
	recorte.atlas = folha
	recorte.region = Rect2(Vector2(COLUNA_RETRATO_SHEET, LINHA_RETRATO_SHEET) * lado, lado)
	return recorte
