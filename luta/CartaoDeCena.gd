class_name CartaoDeCena
extends Control

## Cartao de corte de cena da luta (so visual): a faixa escura atravessa o quadro, o retrato de quem fala entra pela
## lateral e a frase sai em letra grande com contorno. Dura `duracao` s e some sozinho. Tudo fica dentro do quadro
## logico (o no recorta o que sobra) e a faixa ocupa so um terco da altura: a luta, no meio, segue visivel.
## Quem anima e `avancar` (o `_process` so chama); o teste conduz o tempo pela mesma funcao.

const FONTE_TEXTO: String = "res://menus/fontes/FonteTituloPlaca.tres"

var ativo: bool = false
## Debug (`segurar`): depois de entrar, o cartao fica na posicao final e nao sai de cena (so para captura de print).
var _segurado: bool = false
var _tempo: float = 0.0
var _duracao: float = 0.0
var _jogador_canta: bool = true
var _faixa: ColorRect = null
var _retrato: TextureRect = null
var _texto: Label = null
var _faixa_final: Rect2 = Rect2()
var _retrato_final: Rect2 = Rect2()
var _texto_final: Rect2 = Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false
	_faixa = ColorRect.new()
	_faixa.name = "Faixa"
	_faixa.color = ApresentacaoCanto.COR_FAIXA
	_faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_faixa)
	_retrato = TextureRect.new()
	_retrato.name = "Retrato"
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Retrato inteiro dentro da caixa de 96 px, sem distorcer: arte pequena (fallback do adversario) cresce na proporcao
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_retrato)
	_texto = Label.new()
	_texto.name = "Texto"
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_color_override("font_color", ApresentacaoCanto.COR_TEXTO)
	_texto.add_theme_color_override("font_outline_color", ApresentacaoCanto.COR_CONTORNO_TEXTO)
	_texto.add_theme_constant_override("outline_size", ApresentacaoCanto.CONTORNO_TEXTO)
	var fonte: Font = load(FONTE_TEXTO) as Font
	if fonte != null:
		_texto.add_theme_font_override("font", fonte)
	add_child(_texto)


## Monta e mostra o cartao: `retrato` (quadro ja recortado, pode ser null), `texto` do grito ou da decisao, `duracao` em
## s e de que lado fica a faixa (`jogador_canta`: terco de baixo com o retrato a esquerda; senao, o de cima a direita).
func mostrar(imagem: Texture2D, frase: String, duracao: float, jogador_canta: bool) -> void:
	var quadro: Vector2 = Vector2(Quadro.logico())
	size = quadro
	position = Vector2.ZERO
	_jogador_canta = jogador_canta
	_duracao = maxf(duracao, 0.0)
	_tempo = 0.0
	_segurado = false
	_faixa_final = ApresentacaoCanto.faixa_do_cartao(jogador_canta, quadro)
	_retrato_final = ApresentacaoCanto.retrato_do_cartao(jogador_canta, quadro, _faixa_final)
	_retrato.texture = imagem
	_retrato.size = Vector2(ApresentacaoCanto.RETRATO_LADO, ApresentacaoCanto.RETRATO_LADO)
	_texto.text = frase
	var largura: float = ApresentacaoCanto.largura_do_texto(quadro)
	var fonte: Font = _texto.get_theme_font("font")
	var tamanho: int = ApresentacaoCanto.tamanho_do_texto(fonte, frase, largura)
	_texto.add_theme_font_size_override("font_size", tamanho)
	var x_texto: float = _retrato_final.end.x + ApresentacaoCanto.MARGEM_TEXTO
	if not jogador_canta:
		x_texto = ApresentacaoCanto.FAIXA_MARGEM + ApresentacaoCanto.MARGEM_TEXTO
	_texto_final = Rect2(x_texto, _faixa_final.position.y, largura, ApresentacaoCanto.FAIXA_ALTURA)
	_texto.size = _texto_final.size
	ativo = _duracao > 0.0
	visible = ativo
	_aplicar(0.0)


## Caixas finais (sem a animacao de entrada) da faixa, do retrato e do texto, no espaco do cartao.
func caixas() -> Array[Rect2]:
	var lista: Array[Rect2] = []
	lista.append(_faixa_final)
	lista.append(_retrato_final)
	lista.append(_texto_final)
	return lista


## Texto que o cartao mostra agora.
func texto() -> String:
	return _texto.text


## Retrato que o cartao mostra agora (null quando nao ha arte).
func retrato() -> Texture2D:
	return _retrato.texture


## Tamanho de fonte escolhido para o texto (o maior que cabe na largura).
func tamanho_do_texto() -> int:
	return _texto.get_theme_font_size("font_size")


func _process(delta: float) -> void:
	avancar(delta)


## Debug de captura: o cartao mostrado para na posicao final e fica (nao some). So o `TelaDebug` chama.
func segurar() -> void:
	_segurado = true
	if ativo:
		_tempo = maxf(_tempo, ApresentacaoCanto.CARTAO_ENTRADA)
		_aplicar(_tempo)


## Avanca `delta` s: anima a entrada e some ao fim da duracao.
func avancar(delta: float) -> void:
	if not ativo:
		return
	if _segurado:
		_tempo = minf(_tempo + delta, ApresentacaoCanto.CARTAO_ENTRADA)
		_aplicar(_tempo)
		return
	_tempo += delta
	if _tempo >= _duracao:
		_encerrar()
		return
	_aplicar(_tempo)


func _encerrar() -> void:
	ativo = false
	visible = false


func _aplicar(tempo: float) -> void:
	var largura: float = size.x
	var desl_faixa: float = ApresentacaoCanto.deslocamento_da_faixa(tempo, largura)
	_faixa.position = Vector2(desl_faixa, _faixa_final.position.y)
	_faixa.size = Vector2(largura, ApresentacaoCanto.FAIXA_ALTURA)
	var desl_retrato: float = ApresentacaoCanto.deslocamento_do_retrato(tempo, _jogador_canta)
	_retrato.position = Vector2(_retrato_final.position.x + desl_retrato, _retrato_final.position.y)
	_texto.position = Vector2(_texto_final.position.x + desl_faixa, _texto_final.position.y)
