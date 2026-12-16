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
## Decisao do dono no portao T7 (f851 T8): a variante A e o PADRAO e roda SEM barras: em runtime o raiz vai a stretch
## fracionario + `aspect=expand` (o `project.godot` nao muda); a area visivel e a janela inteira, o `SubViewport` do mundo a
## cobre e o quadro 480x270 vira o retangulo seguro (`Quadro`). B e OFF seguem o raiz do projeto, so por flag de debug.
## Plano B (ADR 0010 item 3): `plano_b_acionado` e o gatilho objetivo; nao foi acionado (celular S23 e PC acima do piso).
## Funcoes de calculo puras: recebem janela (px fisicos) e quadro, nao leem o ambiente.

enum Variante { A, B, OFF }

## Variante padrao (sem a chave, ou com valor invalido): A, o mundo em fator fracionario sem barras (decisao do dono, T7).
const PADRAO: Variante = Variante.A
## Piso de FPS do ADR 0010: o plano B liga se `fps.atual < PISO_FPS_ATUAL` ou `fps.minimo < PISO_FPS_MINIMO`.
const PISO_FPS_ATUAL: float = 30.0
const PISO_FPS_MINIMO: float = 20.0
const PARAM: String = "mundo"
const NOME_CONTAINER: String = "MundoContainer"
const NOME_MUNDO: String = "Mundo"
const NOME_RAIZ: String = "MundoLuta"


## Nos montados: `raiz` (pai de tudo), `container` (`SubViewportContainer`) e `mundo` (`SubViewport`).
class Montagem:
	extends RefCounted
	var variante: Variante = Variante.OFF
	var raiz: Node = null
	var container: SubViewportContainer = null
	var mundo: SubViewport = null


## Valor bruto da chave (`"A"`, `"b"`, `"off"`; String ou null) -> variante. Qualquer outro valor cai em `padrao`.
static func variante_de(valor: Variant, padrao: Variante = PADRAO) -> Variante:
	if not (valor is String):
		return padrao
	match (valor as String).strip_edges().to_upper():
		"A":
			return Variante.A
		"B":
			return Variante.B
		"OFF":
			return Variante.OFF
	return padrao


## Decisor puro da chave: release devolve `padrao` mesmo com o argumento; web le `query`; nativo le os `args` de usuario.
static func variante_de_ambiente(
	is_web: bool, is_debug: bool, args: PackedStringArray, query: Variant, padrao: Variante = PADRAO
) -> Variante:
	return variante_de(DebugArgs.param_de(is_web, is_debug, args, query, PARAM), padrao)


## Gatilho objetivo do plano B (ADR 0010 item 3), todos os numeros do mesmo `fps.*` (overlay `?fps=1`): FPS atual abaixo de
## `PISO_FPS_ATUAL` ou minimo abaixo de `PISO_FPS_MINIMO`. O piso exato (30 e 20) nao aciona.
static func plano_b_por_fps(atual: float, minimo: float) -> bool:
	return atual < PISO_FPS_ATUAL or minimo < PISO_FPS_MINIMO


## Plano B tambem por falha de prova: filtro do container ou do mundo diferente de Nearest, ou a entrada que atravessa o
## container (C467) ou o filtro (C470) reprovando.
static func plano_b_por_falha(filtro_container: int, filtro_mundo: int, entrada_ok: bool) -> bool:
	var nearest: bool = (
		filtro_container == CanvasItem.TEXTURE_FILTER_NEAREST
		and filtro_mundo == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	return not nearest or not entrada_ok


## Gatilho completo: qualquer um dos dois ramos liga o plano B (a chave unica vai a `OFF` como padrao).
static func plano_b_acionado(
	atual: float, minimo: float, filtro_container: int, filtro_mundo: int, entrada_ok: bool
) -> bool:
	return plano_b_por_fps(atual, minimo) or plano_b_por_falha(filtro_container, filtro_mundo, entrada_ok)


## Variante imposta por quem roda a suite (script de pre-run do GUT; o GUT recusa `-- --mundo=` na linha de comando):
## >= 0 vale no lugar da chave. Fora disso nunca e escrita.
static var forcada: int = -1


## Variante escolhida agora (leitura fina do ambiente: `?mundo=` no web debug, `-- --mundo=` no nativo debug).
static func variante_atual(padrao: Variante = PADRAO) -> Variante:
	if forcada >= 0:
		return forcada as Variante
	return variante_de(DebugArgs.param(PARAM), padrao)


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


## Usos simultaneos do raiz em A (menu e luta se sucedem na troca de cena, em qualquer ordem de entrada/saida) e o estado
## original, guardado no 1o uso e devolvido quando o ultimo sai.
static var _usos_raiz: int = 0
static var _original_raiz: Vector2i = Vector2i(-1, -1)


## Variante A: troca em runtime o raiz para `stretch` fracionario + `aspect=expand` (o `project.godot` nao muda): a janela
## inteira vira area visivel, sem barras, e o quadro e o retangulo seguro dentro dela. Devolve `true` se tomou um uso do
## raiz (quem recebe `true` chama `restaurar_raiz(raiz, true)` ao sair); B e OFF nao mexem no raiz e devolvem `false`.
static func aplicar_raiz(raiz: Window, variante: Variante) -> bool:
	if variante != Variante.A:
		return false
	if _usos_raiz == 0:
		_original_raiz = Vector2i(raiz.content_scale_stretch, raiz.content_scale_aspect)
	_usos_raiz += 1
	raiz.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	raiz.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	return true


## Devolve um uso; o ultimo restaura `stretch` e `aspect` originais do raiz.
static func restaurar_raiz(raiz: Window, aplicou: bool) -> void:
	if not aplicou or _usos_raiz <= 0:
		return
	_usos_raiz -= 1
	if _usos_raiz == 0:
		raiz.content_scale_stretch = _original_raiz.x as Window.ContentScaleStretch
		raiz.content_scale_aspect = _original_raiz.y as Window.ContentScaleAspect


## Monta `raiz > container > mundo` (sem entrar na arvore). A: o container nasce na origem da area visivel (`area`) com o
## tamanho dela (arredondado para cima, o raiz corta o excesso) e o `SubViewport` o cobre; B e OFF: o tamanho do quadro.
## O `SubViewport` e Nearest e recebe o mundo como filho; `area` vazia = o quadro.
static func criar(variante: Variante, janela: Vector2, quadro: Vector2, area: Rect2 = Rect2()) -> Montagem:
	var m: Montagem = Montagem.new()
	m.variante = variante
	m.raiz = Node.new()
	m.raiz.name = NOME_RAIZ
	m.container = SubViewportContainer.new()
	m.container.name = NOME_CONTAINER
	m.container.stretch = false
	m.container.mouse_filter = Control.MOUSE_FILTER_STOP
	m.container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	m.container.scale = Vector2.ONE * escala_no_raiz(variante, janela, quadro)
	m.mundo = SubViewport.new()
	m.mundo.name = NOME_MUNDO
	ajustar_tamanho(m, variante, quadro, area)
	m.mundo.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	m.container.add_child(m.mundo)
	m.raiz.add_child(m.container)
	return m


## Posicao e tamanho do container e do `SubViewport`: A cobre a area visivel (origem dela, tamanho arredondado para cima);
## B e OFF ficam na origem com o tamanho do quadro. Usado na montagem e quando a janela muda de tamanho.
static func ajustar_tamanho(m: Montagem, variante: Variante, quadro: Vector2, area: Rect2) -> void:
	var cobre: bool = variante == Variante.A and area.size.x >= quadro.x and area.size.y >= quadro.y
	var origem: Vector2 = area.position if cobre else Vector2.ZERO
	var tamanho_mundo: Vector2 = area.size.ceil() if cobre else quadro
	m.container.position = origem
	m.container.size = tamanho_mundo
	m.mundo.size = Vector2i(tamanho_mundo)
