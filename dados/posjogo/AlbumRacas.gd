class_name AlbumRacas
extends RefCounted

## O album de racas do Sindicato: uma pagina por familia, com as racas comuns (os especiais dos chefes nao tem
## familia). TEVE: esta no plantel. VIU: ja enfrentou (ou o ovo dela esta guardado). DESCONHECIDA: nunca cruzou.

enum Estado { DESCONHECIDA, VIU, TEVE }


## Racas comuns da familia, na ordem do catalogo.
static func racas_da_familia(familia: String) -> PackedStringArray:
	var racas: PackedStringArray = []
	for galo: Galo in GaloManager.catalogo:
		if galo.familia == familia and not galo.especial and not galo.fora_do_plantel:
			racas.append(galo.raca)
	return racas


## Racas enfrentadas nas lutas ja feitas da campanha.
static func enfrentadas(campanha: CampanhaDef, lutas_feitas: PackedStringArray) -> PackedStringArray:
	var racas: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if lutas_feitas.has(luta.id) and not racas.has(luta.raca):
				racas.append(luta.raca)
	return racas


static func estado(raca: String, teve: PackedStringArray, viu: PackedStringArray) -> Estado:
	if teve.has(raca):
		return Estado.TEVE
	return Estado.VIU if viu.has(raca) else Estado.DESCONHECIDA


## Vector2i(quantas da lista o jogador ja teve, total).
static func contagem(racas: PackedStringArray, teve: PackedStringArray) -> Vector2i:
	var tidas: int = 0
	for raca: String in racas:
		if teve.has(raca):
			tidas += 1
	return Vector2i(tidas, racas.size())


static func contagem_total(teve: PackedStringArray) -> Vector2i:
	return contagem(GaloManager.racas_comuns(), teve)


static func completa(familia: String, teve: PackedStringArray) -> bool:
	var p: Vector2i = contagem(racas_da_familia(familia), teve)
	return p.y > 0 and p.x == p.y
