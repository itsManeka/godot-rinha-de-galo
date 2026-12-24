extends Node

# Catalogo de racas: um .tres por raca em dados/galos/ (as normais, depois as especiais e os adversarios de historia). Lista explicita de
# preload (o export web lista `.tres.remap`, nao `.tres`). Cada getter devolve uma copia (duplicate) do catalogo.
var catalogo: Array[Galo] = [
	preload("res://dados/galos/rhode_island_red.tres"),
	preload("res://dados/galos/indio_gigante.tres"),
	preload("res://dados/galos/shamo.tres"),
	preload("res://dados/galos/brahma.tres"),
	preload("res://dados/galos/asil.tres"),
	preload("res://dados/galos/plymouth_rock.tres"),
	preload("res://dados/galos/american_game.tres"),
	preload("res://dados/galos/indio_combatente.tres"),
	preload("res://dados/galos/leghorn.tres"),
	preload("res://dados/galos/polonesa.tres"),
	preload("res://dados/galos/silkie.tres"),
	preload("res://dados/galos/frizzle.tres"),
	preload("res://dados/galos/canela_preta.tres"),
	preload("res://dados/galos/peloco.tres"),
	preload("res://dados/galos/modern_game.tres"),
	preload("res://dados/galos/serama.tres"),
	preload("res://dados/galos/cochin.tres"),
	preload("res://dados/galos/sultan.tres"),
	preload("res://dados/galos/sussex.tres"),
	preload("res://dados/galos/old_english_game.tres"),
	preload("res://dados/galos/gigante_negro.tres"),
	preload("res://dados/galos/barbuda.tres"),
	preload("res://dados/galos/sumatra.tres"),
	preload("res://dados/galos/onagadori.tres"),
	preload("res://dados/galos/ayam_cemani.tres"),
	preload("res://dados/galos/sweater.tres"),
	preload("res://dados/galos/hatch.tres"),
	preload("res://dados/galos/kelso.tres"),
	preload("res://dados/galos/albany.tres"),
	preload("res://dados/galos/roundhead.tres"),
	preload("res://dados/galos/malaio.tres"),
	preload("res://dados/galos/orpington.tres"),
	preload("res://dados/galos/new_hampshire.tres"),
	preload("res://dados/galos/australorp.tres"),
	preload("res://dados/galos/wyandotte.tres"),
	preload("res://dados/galos/marans.tres"),
	preload("res://dados/galos/caneludo_catole.tres"),
	preload("res://dados/galos/cornish.tres"),
	preload("res://dados/galos/bankiva.tres"),
	preload("res://dados/galos/phoenix.tres"),
	preload("res://dados/galos/sebright.tres"),
	preload("res://dados/galos/araucana.tres"),
	preload("res://dados/galos/ameraucana.tres"),
	preload("res://dados/galos/hell_galo.tres"),
	preload("res://dados/galos/e_galo.tres"),
	preload("res://dados/galos/galo_sem_cabeca.tres"),
	preload("res://dados/galos/galo_16_bits.tres"),
	preload("res://dados/galos/galo_3d.tres"),
	preload("res://dados/galos/galo_esquisito.tres"),
	preload("res://dados/galos/fantasma_prateado.tres"),
	preload("res://dados/galos/raposa.tres"),
	preload("res://dados/galos/gamba.tres"),
	preload("res://dados/galos/gato_da_sorte.tres"),
	preload("res://dados/galos/ganso.tres"),
]

## Chance de o rival sorteado da luta de rua ser o Ganso (fora do plantel: so aparece ali).
const CHANCE_GANSO_NA_RUA: float = 0.04
const RACA_GANSO: String = "O Ganso"


# Sorteia um da lista e devolve uma copia; lista vazia devolve null (sem loop).
static func _sortear(lista: Array[Galo]) -> Galo:
	if lista.is_empty():
		return null
	return lista[randi() % lista.size()].duplicate() as Galo


func _filtrar(especial: bool) -> Array[Galo]:
	var filtrada: Array[Galo] = []
	for galo: Galo in catalogo:
		if galo.is_especial() == especial and not galo.fora_do_plantel and _ja_apareceu(galo):
			filtrada.append(galo)
	return filtrada


## As racas do ninhal so entram em sorteio depois do final da historia.
static func _ja_apareceu(galo: Galo) -> bool:
	return not galo.so_no_ninhal or Dados.pos_jogo_aberto()


## Sorteia uma raca (normal ou especial) que nao esteja em `racas_fora`; null quando nao sobra nenhuma.
func sortear_fora_de(especial: bool, racas_fora: PackedStringArray) -> Galo:
	var sobra: Array[Galo] = []
	for galo: Galo in _filtrar(especial):
		if not racas_fora.has(galo.get_raca()):
			sobra.append(galo)
	return _sortear(sobra)


func get_galo_aleatorio() -> Galo:
	var sorteaveis: Array[Galo] = []
	for galo: Galo in catalogo:
		if not galo.fora_do_plantel and _ja_apareceu(galo):
			sorteaveis.append(galo)
	return _sortear(sorteaveis)


func get_galo_por_raca(raca: String) -> Galo:
	for galo: Galo in catalogo:
		if galo.get_raca() == raca:
			return galo.duplicate() as Galo
	return null


## Racas que o jogador pode ter e que nao sao especiais, na ordem do catalogo.
func racas_comuns() -> PackedStringArray:
	var racas: PackedStringArray = []
	for galo: Galo in catalogo:
		if not galo.especial and not galo.fora_do_plantel:
			racas.append(galo.get_raca())
	return racas


func get_galo_aleatorio_normal() -> Galo:
	return _sortear(_filtrar(false))


## Rival da luta de rua: quase sempre uma raca normal; com `chance_do_ganso`, o Ganso. Usa o RNG global, como o resto
## dos sorteios (a seed de debug reproduz o rival).
func sortear_rival_da_rua(chance_do_ganso: float = CHANCE_GANSO_NA_RUA) -> Galo:
	if randf() < chance_do_ganso:
		return get_galo_por_raca(RACA_GANSO)
	return get_galo_aleatorio_normal()


func get_galo_aleatorio_especial() -> Galo:
	return _sortear(_filtrar(true))
