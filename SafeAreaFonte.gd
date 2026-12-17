class_name SafeAreaFonte
extends RefCounted

## Porta de entrada unica da safe area (ADR 0006): escolhe a fonte e entrega insets logicos `{esq, topo, dir, base}` (int).
## - override de debug (`-- --safe=e,t,d,b` nativo, `?safe=e,t,d,b` web): valores ja em px logicos; release ignora;
## - web: `env(safe-area-inset-*)` por `JavaScriptBridge` (CSS px -> px do canvas por `SafeArea.css_para_px`);
## - Android/iOS: `DisplayServer.get_display_safe_area()`;
## - desktop/headless: insets 0.
## `decide_override`, `parse_override`, `parse_css` e `fator_escala` sao puros. O `JavaScriptBridge` so e chamado em web.

const JS_QUERY_SAFE: String = "new URLSearchParams(window.location.search).get('safe')"
const JS_CSS_INSETS: String = (
	"(function(){var d=document.createElement('div');"
	+ "d.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) "
	+ "env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';"
	+ "document.body.appendChild(d);var s=getComputedStyle(d);"
	+ "var r=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom,window.devicePixelRatio].join(',');"
	+ "document.body.removeChild(d);return r;})()"
)
const JS_DPR: String = "window.devicePixelRatio"
const MAX_DIGITOS: int = 3

# Cache do `?safe` do web: a query string nao muda sem recarregar a pagina (o `env()` muda e segue lido a cada recalculo)
static var _query_lida: bool = false
static var _query_cache: Variant = null


## Override valido `{esq, topo, dir, base}` (int, px logicos) ou null: so 4 inteiros >= 0 separados por virgula.
static func parse_override(raw: Variant) -> Variant:
	if not (raw is String):
		return null
	var partes: PackedStringArray = (raw as String).split(",")
	if partes.size() != 4:
		return null
	var valores: Array[int] = []
	for parte: String in partes:
		if parte.is_empty() or parte.length() > MAX_DIGITOS or parte.begins_with("+") or not parte.is_valid_int():
			return null
		var valor: int = parte.to_int()
		if valor < 0:
			return null
		valores.append(valor)
	return {"esq": valores[0], "topo": valores[1], "dir": valores[2], "base": valores[3]}


## Decisor puro do override: release -> null; web le `query` (valor de `?safe`), nativo le `args` via `DebugArgs`.
static func decide_override(is_web: bool, is_debug: bool, args: PackedStringArray, query: Variant) -> Variant:
	if not is_debug:
		return null
	if is_web:
		return parse_override(query)
	return parse_override(DebugArgs.fonte(false, true, args, "safe"))


## Interpreta a saida do JS: "esq,topo,dir,base,dpr" com valores `12px`. Devolve `{insets: {...css}, dpr}` ou null.
static func parse_css(raw: Variant) -> Variant:
	if not (raw is String):
		return null
	var campos: PackedStringArray = (raw as String).split(",")
	if campos.size() != 5:
		return null
	var numeros: Array[float] = []
	for campo: String in campos:
		var limpo: String = campo.strip_edges().trim_suffix("px")
		if not limpo.is_valid_float():
			return null
		numeros.append(limpo.to_float())
	if numeros[4] <= 0.0:
		return null
	if numeros[0] < 0.0 or numeros[1] < 0.0 or numeros[2] < 0.0 or numeros[3] < 0.0:
		return null
	return {
		"insets": {"esq": numeros[0], "topo": numeros[1], "dir": numeros[2], "base": numeros[3]},
		"dpr": numeros[4],
	}


## Fator de escala inteiro (>= 1) do quadro logico dentro da janela (publicado em `tela.escala`). Nao e o fator efetivo: sob B/off
## com janela menor que o quadro o efetivo (`MundoSubViewport.fator`, `tela.fator`) e a razao fracionaria, e este segue 1 (f862 T2).
static func fator_escala(janela: Vector2, logico: Vector2) -> float:
	if logico.x <= 0.0 or logico.y <= 0.0:
		return 1.0
	return maxf(1.0, floorf(minf(janela.x / logico.x, janela.y / logico.y)))


## Tamanho da janela em px (leitura unica compartilhada com a ponte de estado).
static func tamanho_janela() -> Vector2i:
	return DisplayServer.window_get_size()


## Tamanho do quadro logico (viewport do projeto, pela fonte unica `Quadro`).
static func tamanho_logico() -> Vector2i:
	return Quadro.tamanho()


## Area visivel (janela inteira na variante A, px logicos do raiz) e retangulo seguro (o quadro centrado nela), pela fonte `Quadro`.
static func area_visivel() -> Rect2:
	return Quadro.area_visivel()


static func retangulo_seguro() -> Rect2:
	return Quadro.retangulo_seguro()


## Fator de escala inteiro real agora (janela x quadro logico), o mesmo publicado em `tela.escala`.
static func fator_atual() -> int:
	return int(fator_escala(Vector2(tamanho_janela()), Vector2(tamanho_logico())))


## Fator de escala efetivo do quadro na janela, o mesmo de `MundoSubViewport.fator`: A (padrao) = menor razao janela/quadro,
## fracionaria; B e OFF = fator inteiro de `fator_escala` quando a razao e >= 1, a propria razao fracionaria quando e < 1.
## E o publicado em `tela.fator` e o que converte os insets.
static func fator_efetivo(variante: MundoSubViewport.Variante, janela: Vector2, logico: Vector2) -> float:
	return MundoSubViewport.fator(variante, janela, logico)


## Fator efetivo agora (variante escolhida pela chave de debug `mundo`, janela e quadro reais).
static func fator_efetivo_atual() -> float:
	return fator_efetivo(MundoSubViewport.variante_atual(), Vector2(tamanho_janela()), Vector2(tamanho_logico()))


## Insets logicos `{esq, topo, dir, base}` (int) para o retangulo seguro `seguro` (px da janela) pelo fator efetivo da
## variante: sob A a margem sai em px logicos pelo fator fracionario (nao pelo `floor`); sob B e OFF, como antes.
static func insets_para(
	variante: MundoSubViewport.Variante, janela: Vector2, seguro: Rect2, logico: Vector2
) -> Dictionary:
	return SafeArea.insets_logicos(janela, seguro, logico, fator_efetivo(variante, janela, logico))


## devicePixelRatio real: web le `window.devicePixelRatio` por `leitor` (Callable sem argumentos; padrao = JS);
## nativo/desktop/headless = 1,0. Leitura invalida (nao numerica, <= 0) = 1,0.
static func dpr_de(is_web: bool, leitor: Callable) -> float:
	if not is_web:
		return 1.0
	var lido: Variant = leitor.call()
	if not (lido is float or lido is int):
		return 1.0
	var dpr: float = float(lido)
	return dpr if dpr > 0.0 else 1.0


## dpr real agora (leitura fina do ambiente).
static func dpr_atual() -> float:
	return dpr_de(OS.has_feature("web"), Callable(SafeAreaFonte, "_ler_dpr_js"))


## dpr para a ponte de estado: so le (`leitor`, Callable sem argumentos que devolve float) quando a ponte publica; sem
## publicar (release, nativo) devolve o padrao 1,0 sem chamar o leitor (o dpr so serve ao build debug).
static func dpr_se_publica(publica: bool, leitor: Callable) -> float:
	if not publica:
		return 1.0
	return float(leitor.call())


## dpr da ponte de estado a partir do ambiente (`is_web`, `is_debug`): so web de debug le o `leitor`.
static func dpr_para_ponte(is_web: bool, is_debug: bool, leitor: Callable) -> float:
	return dpr_se_publica(PonteEstado.deve_publicar(is_web, is_debug), leitor)


static func _ler_dpr_js() -> Variant:
	return JavaScriptBridge.eval(JS_DPR, true)


## `?safe` lido 1x por `leitor` (Callable sem argumentos) e guardado; as chamadas seguintes devolvem o valor guardado.
static func query_safe(leitor: Callable) -> Variant:
	if not _query_lida:
		_query_cache = leitor.call()
		_query_lida = true
	return _query_cache


## Zera o cache do `?safe` (so os testes).
static func reset_query_safe() -> void:
	_query_lida = false
	_query_cache = null


static func _ler_query_js() -> Variant:
	return JavaScriptBridge.eval(JS_QUERY_SAFE, true)


## Insets logicos da safe area agora (leitura fina do ambiente; headless/desktop sem override = zerados).
static func insets_atuais() -> Dictionary:
	return _insets_do_ambiente(false)


## Insets do HUD da luta agora: medidos da borda da AREA VISIVEL (f855 T7b, o HUD ancora nela), nao da borda do quadro. Sob A em
## janela mais larga que 16:9 o quadro fica centrado e a faixa extra engole o inset quadro-relativo; aqui ela conta. Sob B/OFF e
## com override de debug (ja em px logicos) sai igual a `insets_atuais`.
static func insets_hud_atuais() -> Dictionary:
	return _insets_do_ambiente(true)


## Insets do HUD para o retangulo seguro `seguro` (px da janela): a area visivel (so a variante A a alarga alem do quadro) e o
## retangulo medido; sob B e OFF a area visivel e o proprio quadro, entao o resultado e o de `insets_para`.
static func insets_hud_para(
	variante: MundoSubViewport.Variante, janela: Vector2, seguro: Rect2, logico: Vector2
) -> Dictionary:
	var visivel: Vector2 = logico
	if variante == MundoSubViewport.Variante.A:
		visivel = Quadro.area_visivel_de(janela, logico).size
	return SafeArea.insets_logicos(janela, seguro, visivel, fator_efetivo(variante, janela, logico))


static func _insets_do_ambiente(para_hud: bool) -> Dictionary:
	var is_web: bool = OS.has_feature("web")
	var is_debug: bool = OS.is_debug_build()
	var query: Variant = null
	if is_web and is_debug:
		query = query_safe(Callable(SafeAreaFonte, "_ler_query_js"))
	var sobrescrito: Variant = decide_override(is_web, is_debug, OS.get_cmdline_user_args(), query)
	if sobrescrito != null:
		return sobrescrito
	var janela_px: Vector2 = Vector2(tamanho_janela())
	var logico: Vector2 = Vector2(tamanho_logico())
	var variante: MundoSubViewport.Variante = MundoSubViewport.variante_atual()
	if is_web:
		var css: Variant = parse_css(JavaScriptBridge.eval(JS_CSS_INSETS, true))
		if css == null:
			return SafeArea.zerados()
		var px: Dictionary = SafeArea.css_para_px(css["insets"], css["dpr"])
		var seguro_web: Rect2 = SafeArea.seguro_de_insets_px(janela_px, px)
		if para_hud:
			return insets_hud_para(variante, janela_px, seguro_web, logico)
		return insets_para(variante, janela_px, seguro_web, logico)
	if OS.has_feature("android") or OS.has_feature("ios"):
		var seguro: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		if para_hud:
			return insets_hud_para(variante, janela_px, seguro, logico)
		return insets_para(variante, janela_px, seguro, logico)
	return SafeArea.zerados()
