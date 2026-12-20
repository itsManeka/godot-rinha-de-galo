class_name FundoWeb
extends RefCounted

## Cor do `body` da pagina na web: fora da area do jogo a luta mostra a cor dominante do gramado (`#6e6038`) e os menus `#3c2214`. O
## `<style>` fixo do `head_include` so casa com um dos dois, entao a luta troca a cor ao entrar e restaura ao sair.
## Fora da web nao ha pagina: `aplicar` nao faz nada.

const COR_LUTA: String = "#6e6038"
const COR_MENUS: String = "#3c2214"


## Cor do `body` para a luta (`true`) ou para os menus (`false`).
static func cor_para(em_luta: bool) -> String:
	return COR_LUTA if em_luta else COR_MENUS


## Cor valida: exatamente `#rrggbb` (hex). So uma cor assim pode virar parte do script entregue ao `eval` do navegador.
static func cor_valida(cor: Variant) -> bool:
	if not (cor is String):
		return false
	var texto: String = cor as String
	if texto.length() != 7:
		return false
	var padrao: RegEx = RegEx.new()
	padrao.compile("^#[0-9a-fA-F]{6}$")
	return padrao.search(texto) != null


## Script JS que aplica a cor ao `body` e ao `html`; cor invalida = "" (nada a avaliar). `cor` so o teste passa: vazio usa a da fase.
static func script_para(em_luta: bool, cor: Variant = null) -> String:
	var escolhida: Variant = cor if cor != null else cor_para(em_luta)
	if not cor_valida(escolhida):
		return ""
	return "document.documentElement.style.backgroundColor='%s';document.body.style.backgroundColor='%s';" % [escolhida, escolhida]


## Aplica a cor so quando `web` (padrao: `OS.has_feature("web")`); devolve se chamou o JS. O `avaliar` injetavel e do teste.
## A validacao da cor fica aqui, no ponto onde a string chega ao `eval`: cor invalida = nao chama nada (devolve false).
static func aplicar(
	em_luta: bool, web: bool = OS.has_feature("web"), avaliar: Callable = Callable(), cor: Variant = null
) -> bool:
	if not web:
		return false
	var codigo: String = script_para(em_luta, cor)
	if codigo.is_empty():
		return false
	if avaliar.is_valid():
		avaliar.call(codigo)
	else:
		JavaScriptBridge.eval(codigo, true)
	return true
