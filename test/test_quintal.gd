extends GutTest

## O quintal da granja: o galo que nasce na chocadeira entra no terreno ao lado dos que ja estavam.


func _galos(racas: Array[String]) -> Array[Galo]:
	var lista: Array[Galo] = []
	for raca: String in racas:
		lista.append(GaloManager.get_galo_por_raca(raca))
	return lista


func test_galo_recolhido_entra_no_terreno_sem_redesenhar_os_outros() -> void:
	var quintal: Quintal = add_child_autofree(Quintal.new()) as Quintal
	var galos: Array[Galo] = _galos(["Asil", "Brahma"])
	quintal.povoar(galos, 0)
	assert_eq(quintal.bichos.size(), 2)
	galos.append(GaloManager.get_galo_por_raca("Asil"))
	quintal.povoar(galos, 0)
	assert_eq(quintal.bichos.size(), 3)
	assert_eq(str(quintal.bichos[2]["raca"]), "Asil#2", "a chave conta o plantel inteiro")


func test_o_terreno_para_no_limite_de_galos() -> void:
	var quintal: Quintal = add_child_autofree(Quintal.new()) as Quintal
	var galos: Array[Galo] = _galos(["Asil", "Brahma", "Shamo", "Leghorn", "Silkie", "Frizzle", "Peloco"])
	quintal.povoar(galos, 0)
	quintal.povoar(galos, 0)
	assert_eq(quintal.bichos.size(), Quintal.MAX_GALOS)
