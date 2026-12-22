class_name EfeitoLuta
extends Sprite2D

## Animação em tira horizontal descrita no manifesto da esteira: quadros, fps, laço e âncora vêm de lá. A posição do
## nó é o ponto da âncora. Sem laço, o nó se libera depois do último quadro.

var quadros: int = 1
var fps: float = 0.0
var laco: bool = false
var tempo: float = 0.0


## Efeito `nome` (arquivo sem `.png`) do `manifesto`; null se o manifesto não o lista.
static func criar(nome: String, manifesto: String = ManifestoArte.EFEITOS) -> EfeitoLuta:
	var arquivo: String = nome + ".png"
	var dados: Dictionary = ManifestoArte.peca(manifesto, arquivo)
	if dados.is_empty():
		return null
	var efeito: EfeitoLuta = EfeitoLuta.new()
	efeito.name = nome
	efeito.quadros = int(dados["quadros"])
	efeito.fps = float(dados["fps"])
	efeito.laco = bool(dados["laco"])
	efeito.texture = ManifestoArte.textura(manifesto, arquivo)
	efeito.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	efeito.hframes = efeito.quadros
	efeito.centered = false
	efeito.offset = -ManifestoArte.ponto(dados["ancora"] as Array)
	return efeito


func _process(delta: float) -> void:
	avancar(delta)


## Avança `delta` s. Público para o teste conduzir o tempo.
func avancar(delta: float) -> void:
	tempo += delta
	var indice: int = int(tempo * fps)
	if laco:
		frame = indice % quadros
	elif indice < quadros:
		frame = indice
	else:
		frame = quadros - 1
		queue_free()
