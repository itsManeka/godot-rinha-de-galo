class_name Ovos
extends RefCounted

## Ovos como item: o jogador guarda o `id` do ovo e a chocadeira o choca (`GranjaRegras`). Galo nao se compra: choca-se.
## Ids: "misterioso" (nasce uma raca da Corte dos Penachos que o jogador ainda nao tem) e "chefe:<raca>" (nasce o Galo
## especial do chefe vencido).

const MISTERIOSO: String = "misterioso"
const PREFIXO_CHEFE: String = "chefe:"
const MAX_GUARDADOS: int = 99
## Racas que o ovo misterioso pode chocar, na ordem de preferencia (so as que ja tem arte no jogo entram no catalogo).
const RACAS_DO_MISTERIOSO: PackedStringArray = ["Polonesa", "Silkie", "Frizzle", "Serama", "Sultan", "Onagadori"]
## Segundos de chocadeira por tipo de ovo.
const SEGUNDOS_MISTERIOSO: int = 3600
const SEGUNDOS_CHEFE: int = 7200


static func de_chefe(raca: String) -> String:
	return PREFIXO_CHEFE + raca


static func valido(id: String) -> bool:
	if id == MISTERIOSO:
		return true
	return id.begins_with(PREFIXO_CHEFE) and GaloManager.get_galo_por_raca(id.trim_prefix(PREFIXO_CHEFE)) != null


## Nome do ovo na tela.
static func nome(id: String) -> String:
	if id == MISTERIOSO:
		return "Ovo misterioso"
	return "Ovo de %s" % id.trim_prefix(PREFIXO_CHEFE)


static func segundos(id: String) -> int:
	return SEGUNDOS_MISTERIOSO if id == MISTERIOSO else SEGUNDOS_CHEFE


## Raca que nasce do ovo para quem ja tem `racas_do_plantel`. O misterioso da primeiro as racas dele e, esgotadas, uma
## raca comum que falte ao plantel: so repete quando o jogador ja tem todas. Sem raca dele no catalogo, devolve "".
static func raca_que_nasce(id: String, racas_do_plantel: PackedStringArray) -> String:
	if id != MISTERIOSO:
		return id.trim_prefix(PREFIXO_CHEFE)
	var no_catalogo: PackedStringArray = []
	for raca: String in RACAS_DO_MISTERIOSO:
		if GaloManager.get_galo_por_raca(raca) != null:
			no_catalogo.append(raca)
	for raca: String in no_catalogo:
		if not racas_do_plantel.has(raca):
			return raca
	# Ja tem todas as do ovo: qualquer raca comum do catalogo que ainda falte no plantel; so repete se nao faltar nenhuma
	for raca: String in GaloManager.racas_comuns():
		if not racas_do_plantel.has(raca):
			return raca
	return no_catalogo[0] if not no_catalogo.is_empty() else ""
