extends Node2D

func get_galo_aleatorio() -> Galo:
	return get_child(randi() % get_child_count()).duplicate() as Galo

func get_galo_por_raca(raca: String) -> Galo:
	for galo in get_children():
		if galo.get_raca() == raca:
			return galo.duplicate() as Galo
	return null

func get_galo_aleatorio_normal() -> Galo:
	var galo: Galo = null
	while true:
		galo = get_galo_aleatorio()
		if !galo.is_especial():
			return galo
	return null

func get_galo_aleatorio_especial() -> Galo:
	var galo: Galo = null
	while true:
		galo = get_galo_aleatorio()
		if galo.is_especial():
			return galo
	return null
