class_name DebugArgs
extends RefCounted

## Le os argumentos de usuario do Godot nativo (`godot ... -- --nome=valor`) para os parametros de debug.
## `find` e `fonte` sao puros: recebem a lista e o nome, nao leem o ambiente.
## `fonte` decide a origem: so em build debug fora do web le os args; release e web devolvem null sem ler.
## O `read_raw` do decisor passa `OS.get_cmdline_user_args()` a `fonte`.
##
## Saida: `String` com o valor de `--nome=valor` (`--nome` sem valor vira `""`, paridade com `?nome` do web),
## ou `null` se ausente. Casa o nome exato (`--seed` nao casa `--seedx` nem `--seed2=1`); o valor e tudo
## depois do primeiro `=` (`--a=b=c` -> `b=c`); repeticao: vale o primeiro; argumento sem `--` e ignorado.


## Valor de `--nome=valor` ou `""` para `--nome`; `null` se nao houver o argumento.
static func find(args: PackedStringArray, nome: String) -> Variant:
	var prefixo: String = "--" + nome + "="
	var nu: String = "--" + nome
	for arg: String in args:
		if arg.begins_with(prefixo):
			return arg.substr(prefixo.length())
		if arg == nu:
			return ""
	return null


## Decisor puro de um parametro de debug generico (`tela`, `fps`): release devolve null mesmo com o argumento presente;
## web debug usa o valor da query (`query_web`, String ou null); nativo debug le os args de usuario via `find`.
static func param_de(is_web: bool, is_debug: bool, args: PackedStringArray, query_web: Variant, nome: String) -> Variant:
	if not is_debug or not nome.is_valid_identifier():
		return null
	if is_web:
		return query_web if query_web is String else null
	return find(args, nome)


## Leitura do ambiente (unica com `JavaScriptBridge`; molde de `SeedSource.read_raw`): `?nome=` no web debug,
## `-- --nome=valor` no nativo debug, null no release. `nome` so aceita identificador (entra no `eval`).
static func param(nome: String) -> Variant:
	if not OS.is_debug_build() or not nome.is_valid_identifier():
		return null
	var query: Variant = null
	if OS.has_feature("web"):
		query = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s')" % nome, true)
	return param_de(OS.has_feature("web"), OS.is_debug_build(), OS.get_cmdline_user_args(), query, nome)


## Decisor da origem: web ou release nao leem args de usuario (null); nativo debug le via `find`.
static func fonte(is_web: bool, is_debug: bool, args: PackedStringArray, nome: String) -> Variant:
	if is_web or not is_debug:
		return null
	return find(args, nome)
