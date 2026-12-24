class_name Ovos
extends RefCounted

## Ovos como item: o jogador guarda o `id` do ovo e a chocadeira o choca (`GranjaRegras`). Galo nao se compra: choca-se.
## Ids: "misterioso" (nasce uma raca da Corte dos Penachos que o jogador ainda nao tem), "chefe:<raca>" (nasce o Galo
## especial do chefe vencido) e "familia:<familia>:<raca>" (ovo da banca: a raca que nasce ja esta no id, para a
## silhueta mostrada na venda ser a que sai da chocadeira).

const MISTERIOSO: String = "misterioso"
const PREFIXO_CHEFE: String = "chefe:"
const PREFIXO_FAMILIA: String = "familia:"
const MAX_GUARDADOS: int = 99
## Racas que o ovo misterioso pode chocar, na ordem de preferencia (so as que ja tem arte no jogo entram no catalogo).
const RACAS_DO_MISTERIOSO: PackedStringArray = ["Polonesa", "Silkie", "Frizzle", "Serama", "Sultan", "Onagadori"]
## Segundos de chocadeira por tipo de ovo.
const SEGUNDOS_MISTERIOSO: int = 3600
const SEGUNDOS_CHEFE: int = 7200


static func de_chefe(raca: String) -> String:
	return PREFIXO_CHEFE + raca


## Ovo de familia (banca): `raca` tem de ser uma raca comum do catalogo da familia.
static func de_familia(familia: String, raca: String) -> String:
	return "%s%s:%s" % [PREFIXO_FAMILIA, familia, raca]


static func _partes_familia(id: String) -> PackedStringArray:
	return id.trim_prefix(PREFIXO_FAMILIA).split(":")


static func valido(id: String) -> bool:
	if id == MISTERIOSO:
		return true
	if id.begins_with(PREFIXO_FAMILIA):
		var partes: PackedStringArray = _partes_familia(id)
		if partes.size() != 2 or not Familias.valida(partes[0]):
			return false
		var galo: Galo = GaloManager.get_galo_por_raca(partes[1])
		return galo != null and not galo.especial and not galo.fora_do_plantel and galo.familia == partes[0]
	return id.begins_with(PREFIXO_CHEFE) and GaloManager.get_galo_por_raca(id.trim_prefix(PREFIXO_CHEFE)) != null


## Nome do ovo na tela.
static func nome(id: String) -> String:
	if id == MISTERIOSO:
		return "Ovo misterioso"
	if id.begins_with(PREFIXO_FAMILIA):
		return "Ovo: %s" % Familias.nome(_partes_familia(id)[0])
	return "Ovo de %s" % id.trim_prefix(PREFIXO_CHEFE)


static func segundos(id: String) -> int:
	return SEGUNDOS_CHEFE if id.begins_with(PREFIXO_CHEFE) else SEGUNDOS_MISTERIOSO


## Raca que nasce do ovo para quem ja tem `racas_do_plantel`. O misterioso da primeiro as racas dele e, esgotadas, uma
## raca comum que falte ao plantel: so repete quando o jogador ja tem todas. Sem raca dele no catalogo, devolve "".
static func raca_que_nasce(id: String, racas_do_plantel: PackedStringArray) -> String:
	if id.begins_with(PREFIXO_FAMILIA):
		return _partes_familia(id)[1] if valido(id) else ""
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
		if not racas_do_plantel.has(raca) and not GaloManager.get_galo_por_raca(raca).so_no_ninhal:
			return raca
	return no_catalogo[0] if not no_catalogo.is_empty() else ""
