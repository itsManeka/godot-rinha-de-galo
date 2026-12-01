extends GutTest

# Contadores de ataque recebido ligados aos sinais foi_atacado de Jogador/Inimigo (f642 T2).
# O teste emite o sinal real (nao chama o handler), para que a [connection] do Ringue.tscn seja exercitada.

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_C124_sinal_foi_atacado_do_jogador_soma_so_no_contador_do_jogador() -> void:
	var ringue: Ringue = _ringue()
	ringue.jogador.emit_signal("foi_atacado")
	assert_eq(ringue.ataques_recebidos_jogador, 1, "sinal do Jogador soma 1 em ataques_recebidos_jogador")
	assert_eq(ringue.ataques_recebidos_inimigo, 0, "sinal do Jogador nao soma em ataques_recebidos_inimigo")


func test_C125_sinal_foi_atacado_do_inimigo_soma_so_no_contador_do_inimigo() -> void:
	var ringue: Ringue = _ringue()
	ringue.inimigo.emit_signal("foi_atacado")
	assert_eq(ringue.ataques_recebidos_inimigo, 1, "sinal do Inimigo soma 1 em ataques_recebidos_inimigo")
	assert_eq(ringue.ataques_recebidos_jogador, 0, "sinal do Inimigo nao soma em ataques_recebidos_jogador")
