class_name FundoWeb
extends RefCounted

## Cor do `body` da pagina na web (f855 T5): fora da faixa extra a luta mostra o cenario (`#8a6a48`) e os menus `#3c2214`. O
## `<style>` fixo do `head_include` so casa com um dos dois, entao a luta troca a cor ao entrar e restaura ao sair.
## Fora da web nao ha pagina: `aplicar` nao faz nada.

const COR_LUTA: String = "#8a6a48"
const COR_MENUS: String = "#3c2214"


## Cor do `body` para a luta (`true`) ou para os menus (`false`).
static func cor_para(em_luta: bool) -> String:
	return COR_LUTA if em_luta else COR_MENUS


## Script JS que aplica a cor ao `body` e ao `html`.
static func script_para(em_luta: bool) -> String:
	var cor: String = cor_para(em_luta)
	return "document.documentElement.style.backgroundColor='%s';document.body.style.backgroundColor='%s';" % [cor, cor]


## Aplica a cor so quando `web` (padrao: `OS.has_feature("web")`); devolve se chamou o JS. O `avaliar` injetavel e do teste.
static func aplicar(em_luta: bool, web: bool = OS.has_feature("web"), avaliar: Callable = Callable()) -> bool:
	if not web:
		return false
	var codigo: String = script_para(em_luta)
	if avaliar.is_valid():
		avaliar.call(codigo)
	else:
		JavaScriptBridge.eval(codigo, true)
	return true
