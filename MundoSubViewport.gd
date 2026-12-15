class_name MundoSubViewport
extends RefCounted

## Mundo da luta num `SubViewport` (f851 T5, prototipo das duas variantes; ADR 0006 clausula 7): o ringue, a plateia e os
## galos ficam no `SubViewport` do tamanho do quadro logico; os controles de toque e o overlay de pausa ficam FORA dele,
## no mesmo pai do container. Uma chave unica escolhe a variante: web `?mundo=A|B|off`, nativo `-- --mundo=A|B|off`
## (so build debug; valor invalido ou ausente = `PADRAO`, sem erro).
## - A: o mundo na escala FRACIONARIA da janela (menor razao janela/quadro, sem arredondar);
## - B: o mundo na escala INTEIRA (a mesma do viewport raiz, `scale_mode=integer`), com barras;
## - OFF: sem container (o mundo e a propria cena, como antes).
## Filtro Nearest explicito no container e no `SubViewport` (o `SubViewport` nasce LINEAR, nao herda o do projeto).
## LIMITE medido na variante A: o viewport raiz (`canvas_items` + `keep` + `integer`) so desenha o quadro logico
## (`get_visible_rect()` = quadro com a janela maior; as barras ficam fora dele), entao um container ampliado alem do
## fator inteiro e cortado pelo proprio raiz: preencher a janela exige mudar `aspect`/`scale_mode` do raiz (decisao do dono).
## Funcoes de calculo puras: recebem janela (px fisicos) e quadro, nao leem o ambiente.

enum Variante { A, B, OFF }

## Variante registrada como padrao (sem a chave): sem container, a luta como antes. T7/T8 decidem o padrao final.
const PADRAO: Variante = Variante.OFF
const PARAM: String = "mundo"
const NOME_CONTAINER: String = "MundoContainer"
const NOME_MUNDO: String = "Mundo"
const NOME_RAIZ: String = "MundoLuta"


## Nos montados: `raiz` (pai de tudo), `container` (`SubViewportContainer`) e `mundo` (`SubViewport`).
class Montagem:
	extends RefCounted
	var variante: Variante = Variante.OFF
	var raiz: Node = null
	var stretch_anterior: int = -1
	var container: SubViewportContainer = null
	var mundo: SubViewport = null


## Valor bruto da chave (`"A"`, `"b"`, `"off"`; String ou null) -> variante. Qualquer outro valor cai em `PADRAO`.
static func variante_de(valor: Variant) -> Variante:
	if not (valor is String):
		return PADRAO
	match (valor as String).strip_edges().to_upper():
		"A":
			return Variante.A
		"B":
			return Variante.B
		"OFF":
			return Variante.OFF
	return PADRAO


## Decisor puro da chave: release devolve `PADRAO` mesmo com o argumento; web le `query`; nativo le os `args` de usuario.
static func variante_de_ambiente(is_web: bool, is_debug: bool, args: PackedStringArray, query: Variant) -> Variante:
	return variante_de(DebugArgs.param_de(is_web, is_debug, args, query, PARAM))


## Variante imposta por quem roda a suite (script de pre-run do GUT; o GUT recusa `-- --mundo=` na linha de comando):
## >= 0 vale no lugar da chave. Fora disso nunca e escrita.
static var forcada: int = -1


## Variante escolhida agora (leitura fina do ambiente: `?mundo=` no web debug, `-- --mundo=` no nativo debug).
static func variante_atual() -> Variante:
	if forcada >= 0:
		return forcada as Variante
	return variante_de(DebugArgs.param(PARAM))


static func nome_de(variante: Variante) -> String:
	match variante:
		Variante.A:
			return "A"
		Variante.B:
			return "B"
	return "off"


## Janela em px fisicos a partir de px CSS e do `devicePixelRatio`.
static func fisica(janela_css: Vector2, dpr: float) -> Vector2:
	return janela_css * dpr


## Fator de escala do mundo na tela: A = menor razao janela/quadro (fracionario); B e OFF = fator inteiro (>= 1) do raiz.
static func fator(variante: Variante, janela: Vector2, quadro: Vector2) -> float:
	if quadro.x <= 0.0 or quadro.y <= 0.0:
		return 1.0
	if variante == Variante.A:
		return minf(janela.x / quadro.x, janela.y / quadro.y)
	return SafeAreaFonte.fator_escala(janela, quadro)


## Tamanho do mundo na tela (px fisicos): quadro x fator. A preenche o eixo limitante da janela; B deixa barras.
static func tamanho_na_tela(variante: Variante, janela: Vector2, quadro: Vector2) -> Vector2:
	return quadro * fator(variante, janela, quadro)


## Escala do container no canvas do raiz: o raiz ja amplia por `fator_escala` (inteiro), o container completa ate o fator
## da variante. B = 1 (a escala do raiz basta); A = fracionario / inteiro.
static func escala_no_raiz(variante: Variante, janela: Vector2, quadro: Vector2) -> float:
	if variante == Variante.A:
		# Na A o raiz passa a ser fracionario (`aplicar_raiz`): ele ja amplia pelo fator da variante
		return 1.0
	return fator(variante, janela, quadro) / SafeAreaFonte.fator_escala(janela, quadro)


## Variante A: troca em runtime o `content_scale_stretch` do raiz para fracionario (o `project.godot` nao muda), para o mundo
## preencher a janela no eixo limitante. Devolve o stretch anterior (restaurar com `restaurar_raiz`); -1 = nada mudou.
static func aplicar_raiz(raiz: Window, variante: Variante) -> int:
	if variante != Variante.A:
		return -1
	var anterior: int = raiz.content_scale_stretch
	raiz.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	return anterior


static func restaurar_raiz(raiz: Window, anterior: int) -> void:
	if anterior >= 0:
		raiz.content_scale_stretch = anterior as Window.ContentScaleStretch


## Monta `raiz > container > mundo` (sem entrar na arvore). O container fica na origem do quadro com o tamanho dele e a
## escala da variante; o `SubViewport` tem o tamanho do quadro, Nearest, e recebe o mundo como filho.
static func criar(variante: Variante, janela: Vector2, quadro: Vector2) -> Montagem:
	var m: Montagem = Montagem.new()
	m.variante = variante
	m.raiz = Node.new()
	m.raiz.name = NOME_RAIZ
	m.container = SubViewportContainer.new()
	m.container.name = NOME_CONTAINER
	m.container.stretch = false
	m.container.mouse_filter = Control.MOUSE_FILTER_STOP
	m.container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	m.container.position = Vector2.ZERO
	m.container.size = quadro
	m.container.scale = Vector2.ONE * escala_no_raiz(variante, janela, quadro)
	m.mundo = SubViewport.new()
	m.mundo.name = NOME_MUNDO
	m.mundo.size = Vector2i(quadro)
	m.mundo.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	m.container.add_child(m.mundo)
	m.raiz.add_child(m.container)
	return m
