class_name PonteEstado
extends RefCounted

# Ponte de estado para o smoke (`window.__GAME_STATE__`). Montador puro: recebe valores simples e devolve o dicionario,
# sem ler a arvore de cena. `publish` e o unico ponto com `JavaScriptBridge` do jogo e so age em web de debug; em
# headless, desktop e release e no-op. Contrato em `.claude/dev-stacks/godot.md` (workspace).
#
# Campos publicados: `fase` (menu|selecao|luta|resultado|rei|loja|aviario), `dinheiro` (float), `campeao` (int, -1 sem campeao),
# `campeao_nome` (String, "" sem campeao), `galo` (raca do galo selecionado, "" sem), `jogador.{x,y,ataques}` e
# `inimigo.{x,y}` (int; x/y arredondados, 0 fora da luta), `resultado` ("" ou ganhou|perdeu|empate|rei) e
# `tipo_luta` (rinha|rei|campanha|""), `tela.{largura,altura,logica_largura,logica_altura,escala}` (int; janela em px, quadro
# logico, `escala` = fator inteiro (floor); `fator` = fator efetivo do quadro na janela, float (fracionario sob A);
# `dpr` = devicePixelRatio x1000, int) e `safe.{esq,topo,dir,base}` (int; insets logicos), em toda fase. `fps.{atual,minimo}` (int;
# quadros por segundo da ultima janela de 1 s e o menor desde o inicio da medicao; 0 com a medicao desligada, o padrao)
# e `menu.sub` ("" | sobre | opcoes; "" fora da fase menu e no menu sem subtela aberta).
# So valor interno (enum, numero, raca do catalogo): sem texto livre no `eval`.

const FASE_MENU := "menu"
const FASE_SELECAO := "selecao"
const FASE_LUTA := "luta"
const FASE_RESULTADO := "resultado"
const FASE_REI := "rei"
const FASE_LOJA := "loja"
const FASE_AVIARIO := "aviario"
const FASE_GRANJA := "granja"
const FASE_CAMPANHA := "campanha"
const FASE_DIALOGO := "dialogo"

const RESULTADO_GANHOU := "ganhou"
const RESULTADO_PERDEU := "perdeu"
const RESULTADO_EMPATE := "empate"
const RESULTADO_REI := "rei"

const TIPO_LUTA_RINHA := "rinha"
const TIPO_LUTA_REI := "rei"
const TIPO_LUTA_CAMPANHA := "campanha"

# Subtela do menu inicial (`menu.sub`): "" = menu sem subtela; so existe com fase menu
const SUB_SOBRE := "sobre"
const SUB_OPCOES := "opcoes"
const SUBS_MENU: Array[String] = [SUB_SOBRE, SUB_OPCOES]

const FASES: Array[String] = [FASE_MENU, FASE_SELECAO, FASE_LUTA, FASE_RESULTADO, FASE_REI, FASE_LOJA, FASE_AVIARIO,
	FASE_GRANJA, FASE_CAMPANHA, FASE_DIALOGO
]
const RESULTADOS: Array[String] = [RESULTADO_GANHOU, RESULTADO_PERDEU, RESULTADO_EMPATE, RESULTADO_REI]
const TIPOS_LUTA: Array[String] = [TIPO_LUTA_RINHA, TIPO_LUTA_REI, TIPO_LUTA_CAMPANHA]

# `tela.dpr` e o devicePixelRatio em milesimos, inteiro (2,625 -> 2625; 1000 = dpr 1,0)
const DPR_MILESIMOS: float = 1000.0

# Chaves (caminho com ponto) que a ponte publica e que um `expect` de roteiro de smoke pode ler: fonte unica do
# validador dos roteiros; `build` tem de publicar cada uma delas
const CHAVES_PUBLICADAS: Array[String] = [
	"fase",
	"dinheiro",
	"campeao",
	"campeao_nome",
	"galo",
	"jogador.x",
	"jogador.y",
	"jogador.ataques",
	"inimigo.x",
	"inimigo.y",
	"resultado",
	"tipo_luta",
	"tela.largura",
	"tela.altura",
	"tela.logica_largura",
	"tela.logica_altura",
	"tela.escala",
	"tela.fator",
	"tela.dpr",
	"safe.esq",
	"safe.topo",
	"safe.dir",
	"safe.base",
	"fps.atual",
	"fps.minimo",
	"menu.sub",
]

# Quantas vezes `publish` chegou ao `JavaScriptBridge.eval` (so os testes leem: prova que headless nao chama a ponte)
static var avaliacoes_js: int = 0


# Monta o estado publicado. Fase, resultado e tipo de luta fora das constantes viram "" (nunca vao ao `eval`).
static func build(
	fase_atual: String,
	dinheiro_atual: float = 0.0,
	campeao_atual: int = -1,
	campeao_nome_atual: String = "",
	galo_raca: String = "",
	jogador_x: float = 0.0,
	jogador_y: float = 0.0,
	jogador_ataques: int = 0,
	inimigo_x: float = 0.0,
	inimigo_y: float = 0.0,
	resultado_luta: String = "",
	tipo_luta_atual: String = "",
	tela_largura: int = Quadro.tamanho().x,
	tela_altura: int = Quadro.tamanho().y,
	logica_largura: int = Quadro.tamanho().x,
	logica_altura: int = Quadro.tamanho().y,
	escala: int = 1,
	safe_esq: int = 0,
	safe_topo: int = 0,
	safe_dir: int = 0,
	safe_base: int = 0,
	fps_atual: int = 0,
	fps_minimo: int = 0,
	dpr: float = 1.0,
	fator: float = 1.0,
	menu_sub_atual: Variant = ""
) -> Dictionary:
	# `menu.sub`: so com fase menu e valor da lista (SUBS_MENU); qualquer outro (inclusive tipo errado) vira ""
	var sub_publicado: String = ""
	if fase_atual == FASE_MENU and typeof(menu_sub_atual) == TYPE_STRING and SUBS_MENU.has(str(menu_sub_atual)):
		sub_publicado = str(menu_sub_atual)
	return {
		"fase": fase_atual if FASES.has(fase_atual) else "",
		"dinheiro": dinheiro_atual,
		"campeao": campeao_atual,
		"campeao_nome": campeao_nome_atual,
		"galo": galo_raca,
		"jogador": {"x": roundi(jogador_x), "y": roundi(jogador_y), "ataques": jogador_ataques},
		"inimigo": {"x": roundi(inimigo_x), "y": roundi(inimigo_y)},
		"resultado": resultado_luta if RESULTADOS.has(resultado_luta) else "",
		"tipo_luta": tipo_luta_atual if TIPOS_LUTA.has(tipo_luta_atual) else "",
		"tela":
		{
			"largura": tela_largura,
			"altura": tela_altura,
			"logica_largura": logica_largura,
			"logica_altura": logica_altura,
			"escala": escala,
			"fator": fator,
			"dpr": roundi(dpr * DPR_MILESIMOS),
		},
		"safe": {"esq": safe_esq, "topo": safe_topo, "dir": safe_dir, "base": safe_base},
		"fps": {"atual": fps_atual, "minimo": fps_minimo},
		"menu": {"sub": sub_publicado},
	}


# Validador de chave de `expect` do roteiro de smoke: true se a ponte publica essa chave
static func chave_publicada(chave: String) -> bool:
	return CHAVES_PUBLICADAS.has(chave)


# Decisor puro da trava de publicacao: so web de debug publica (release ignora; headless/desktop nao tem web)
static func deve_publicar(is_web: bool, is_debug: bool) -> bool:
	return is_web and is_debug


# Texto exato entregue ao `eval`: o estado entra serializado por `JSON.stringify` (escapa aspas, barra e newline)
static func payload_js(estado: Dictionary) -> String:
	return "window.__GAME_STATE__ = %s" % JSON.stringify(estado)


# Publica o estado em `window.__GAME_STATE__` so em web de debug; em qualquer outro ambiente nao faz nada
static func publish(estado: Dictionary) -> void:
	if not deve_publicar(OS.has_feature("web"), OS.is_debug_build()):
		return
	# O estado so leva valor interno (int, float e strings constantes ou raca do catalogo). Campo de texto livre
	# exige rever a montagem deste eval.
	avaliacoes_js += 1
	JavaScriptBridge.eval(payload_js(estado), true)
