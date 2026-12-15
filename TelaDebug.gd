class_name TelaDebug
extends RefCounted

## Entrada direta por parametro de debug (`-- --tela=<alvo>` nativo, `?tela=<alvo>` web; so build debug).
## `decide` e puro: recebe o valor bruto e a flag de build e devolve o alvo; `aplicar` monta o estado e troca a cena.
##
## Alvos (exatos, minusculos): `hud_ko` (luta ja terminada por K.O.), `rei_laerte|maneka|viniboy|wilk`,
## `selecao_<N>` e `aviario_<N>` (N galos semeados, 1..MAX_GALOS). Qualquer outro valor, vazio, null ou release
## devolve `{}` (sem alvo: nao abre cena nem toca o save).
## Alvo = `{"tipo": String, "campeao": int, "galos": int}` (campeao -1 e galos 0 quando nao se aplicam).

const TIPO_HUD_KO: String = "hud_ko"
const TIPO_REI: String = "rei"
const TIPO_SELECAO: String = "selecao"
const TIPO_AVIARIO: String = "aviario"

const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"

# Indice do campeao em `Global` (0 Wendel, 1 Viniboy, 2 Wilk, 3 Maneka, 4 Laerte)
const CAMPEOES: Dictionary = {"viniboy": 1, "wilk": 2, "maneka": 3, "laerte": 4}
const MAX_GALOS: int = 12
const MAX_DIGITOS: int = 2
const PREFIXO_REI: String = "rei_"
const PREFIXO_SELECAO: String = "selecao_"
const PREFIXO_AVIARIO: String = "aviario_"
const RACA_INIMIGO: String = "Galo 16 Bits"

# Save temporario do debug: o save real (`user://save.json`) nunca e tocado
const CAMINHO_SAVE_TEMPORARIO: String = "user://tela_debug_tmp.json"

# Lido pelo `Ringue` no fim do `_ready`: abre a luta ja terminada por K.O. (so o `hud_ko` liga)
static var forcar_ko: bool = false


static func decide(raw: Variant, is_debug: bool) -> Dictionary:
	if not is_debug or not (raw is String):
		return {}
	var texto: String = raw
	if texto == TIPO_HUD_KO:
		return _alvo(TIPO_HUD_KO, -1, 0)
	if texto.begins_with(PREFIXO_REI):
		var nome: String = texto.substr(PREFIXO_REI.length())
		if CAMPEOES.has(nome):
			return _alvo(TIPO_REI, CAMPEOES[nome], 0)
		return {}
	if texto.begins_with(PREFIXO_SELECAO):
		return _alvo_galos(TIPO_SELECAO, texto.substr(PREFIXO_SELECAO.length()))
	if texto.begins_with(PREFIXO_AVIARIO):
		return _alvo_galos(TIPO_AVIARIO, texto.substr(PREFIXO_AVIARIO.length()))
	return {}


static func _alvo(tipo: String, campeao: int, galos: int) -> Dictionary:
	return {"tipo": tipo, "campeao": campeao, "galos": galos}


static func _alvo_galos(tipo: String, digitos: String) -> Dictionary:
	if digitos.is_empty() or digitos.length() > MAX_DIGITOS or not digitos.is_valid_int():
		return {}
	for i: int in digitos.length():
		var codigo: int = digitos.unicode_at(i)
		if codigo < 48 or codigo > 57:
			return {}
	var quantidade: int = digitos.to_int()
	if quantidade < 1 or quantidade > MAX_GALOS:
		return {}
	return _alvo(tipo, -1, quantidade)


## Cena de destino do alvo (vazio para alvo vazio).
static func cena_do_alvo(alvo: Dictionary) -> String:
	match alvo.get("tipo", ""):
		TIPO_HUD_KO:
			return CENA_RINGUE
		TIPO_REI:
			return CENA_REI
		TIPO_SELECAO:
			return CENA_SELECAO
		TIPO_AVIARIO:
			return CENA_AVIARIO
	return ""


## Le o parametro `tela` do ambiente e decide o alvo (`{}` = sem alvo).
static func alvo_do_ambiente() -> Dictionary:
	return decide(DebugArgs.param("tela"), OS.is_debug_build())


## Monta o estado do alvo e chama `trocar` com a cena. O save vai para o temporario ANTES de qualquer mutacao
## de `Dados`; alvo vazio nao faz nada.
static func aplicar(alvo: Dictionary, trocar: Callable) -> void:
	var cena: String = cena_do_alvo(alvo)
	if cena.is_empty():
		return
	_isolar_save()
	var quantidade: int = int(alvo.get("galos", 0))
	var tipo: String = alvo["tipo"]
	if tipo == TIPO_SELECAO or tipo == TIPO_AVIARIO:
		for i: int in quantidade - 1:
			Dados.adiciona_galo(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
	forcar_ko = false
	if tipo == TIPO_HUD_KO:
		forcar_ko = true
		_prepara_luta(Global.tipo_luta.RINHA)
	elif tipo == TIPO_REI:
		Global.campeao = int(alvo["campeao"])
		_prepara_luta(Global.tipo_luta.REI_DOS_GALOS)
	trocar.call(cena)


static func _isolar_save() -> void:
	Dados.caminho_save = CAMINHO_SAVE_TEMPORARIO
	if FileAccess.file_exists(CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(CAMINHO_SAVE_TEMPORARIO)
	Dados._estado_inicial()


static func _prepara_luta(tipo_luta: Variant) -> void:
	Global.set_tipo_luta_iniciado(tipo_luta)
	Global.set_galo_selecionado(Dados.galos[0])
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca(RACA_INIMIGO))
