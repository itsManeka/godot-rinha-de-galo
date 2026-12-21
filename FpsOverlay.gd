class_name FpsOverlay
extends CanvasLayer

## Overlay de FPS da luta no celular: um Label a esquerda, logo abaixo do painel de Apostas, com os quadros por
## segundo atuais e o menor valor desde o inicio. So existe em build debug com a flag `fps` (`ligado_por_flag`; sem a
## flag ou em release `montar_em` nao instancia e `GameState.fps` fica 0) e nao captura toque
## (`mouse_filter` ignorar), para nao atrapalhar os controles de toque da luta. Ao entrar na arvore liga a medicao da
## ponte (`GameState.medir_fps`); ao sair, desliga. O texto usa um medidor proprio, alimentado pelo mesmo `delta`,
## porque o medidor do `GameState` e privado.

# Camada acima da cena da luta
const CAMADA: int = 100
# Tamanho da fonte (px logicos do quadro do projeto, ampliados pelo stretch) e o piso que o teste confere
const FONTE_TAMANHO: int = 10
const FONTE_MINIMA: int = 8
# Distancia do canto (px logicos): fora de notch/barra do navegador na ampliacao do celular
const MARGEM: int = 8
# Topo do texto (px logicos): abaixo da placa de Apostas (x 24-116, y 4-50, hud.yaml)
const TOPO: int = 60

var _label: Label = null
var _medidor: FpsMedidor = FpsMedidor.new()


func _init() -> void:
	layer = CAMADA
	_label = Label.new()
	_label.name = "Texto"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(MARGEM, TOPO)
	_label.add_theme_font_size_override("font_size", FONTE_TAMANHO)
	_label.text = texto_para(0, 0)
	add_child(_label)


## Liga a medicao a cada entrada na arvore: o `Ringue` se reparenta para o SubViewport do mundo (sai e volta a arvore),
## e o `_ready` nao roda de novo nessa volta.
func _enter_tree() -> void:
	GameState.medir_fps(true)


func _exit_tree() -> void:
	GameState.medir_fps(false)


func _process(delta: float) -> void:
	if _medidor.registrar(delta):
		_label.text = texto_para(_medidor.atual, _medidor.minimo)


## Decisor puro: o overlay aparece quando `ligado` (build debug com a flag `fps`, ver `ligado_por_flag`).
static func deve_mostrar(ligado: bool) -> bool:
	return ligado


## Decisor puro da flag de debug `fps` (valor de `DebugArgs.param("fps")`: String ou null): so build debug com a flag
## presente (`--fps`/`?fps`, valor vazio vale). Release devolve false mesmo com a flag.
static func ligado_por_flag(is_debug: bool, valor_flag: Variant) -> bool:
	return is_debug and valor_flag != null


## Instancia o overlay como filho de `pai` se `deve_mostrar(ligado)`; desligado devolve null e nao toca a arvore.
static func montar_em(pai: Node, ligado: bool) -> FpsOverlay:
	if not deve_mostrar(ligado):
		return null
	var overlay: FpsOverlay = FpsOverlay.new()
	pai.add_child(overlay)
	return overlay


## Texto exibido; 0 = ainda sem janela fechada.
static func texto_para(atual: int, minimo: int) -> String:
	if atual <= 0:
		return "FPS --"
	return "FPS %d  min %d" % [atual, minimo]


## Label do overlay (para o teste e para quem precisar anexar texto).
func rotulo() -> Label:
	return _label
