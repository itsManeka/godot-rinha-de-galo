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


## Fator de escala inteiro (>= 1) do quadro logico dentro da janela.
static func fator_escala(janela: Vector2, logico: Vector2) -> float:
	if logico.x <= 0.0 or logico.y <= 0.0:
		return 1.0
	return maxf(1.0, floorf(minf(janela.x / logico.x, janela.y / logico.y)))


## Tamanho da janela em px (leitura unica compartilhada com a ponte de estado).
static func tamanho_janela() -> Vector2i:
	return DisplayServer.window_get_size()


## Tamanho do quadro logico (viewport do projeto; padrao 320x180).
static func tamanho_logico() -> Vector2i:
	return Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 320)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 180))
	)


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
	var fator: float = fator_escala(janela_px, logico)
	if is_web:
		var css: Variant = parse_css(JavaScriptBridge.eval(JS_CSS_INSETS, true))
		if css == null:
			return SafeArea.zerados()
		var px: Dictionary = SafeArea.css_para_px(css["insets"], css["dpr"])
		return SafeArea.insets_logicos(janela_px, SafeArea.seguro_de_insets_px(janela_px, px), logico, fator)
	if OS.has_feature("android") or OS.has_feature("ios"):
		var seguro: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		return SafeArea.insets_logicos(janela_px, seguro, logico, fator)
	return SafeArea.zerados()
