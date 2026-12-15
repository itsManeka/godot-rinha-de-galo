extends GutTest

# Primeiro ataque ao entrar na luta (f688 T4): 1 `ataque` (acao unica) logo apos a entrada no Ringue real conta como 1
# ataque iniciado, no Jogador e na chave `jogador.ataques` da ponte. O Jogador roda a fisica real (gatilho
# `just_pressed` em MOVIMENTO); so o adversario fica parado, para nenhum golpe dele interferir.

const CENA_RINGUE: String = "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _galo_inimigo_anterior: Galo = null
var _tipo_luta: Variant = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_galo_inimigo_anterior = Global.galo_inimigo
	_tipo_luta = Global.tipo_luta_iniciado
	Input.action_release("ataque")
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Input.action_release("ataque")
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_galo_inimigo_anterior)
	Global.tipo_luta_iniciado = _tipo_luta


## Ringue real recem-entrado: jogador com a fisica ligada, inimigo parado (sem IA nem timers).
func _ringue_recem_entrado() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.inimigo.set_physics_process(false)
	ringue.inimigo.set_process(false)
	ringue.inimigo.timer_atacar.stop()
	ringue.inimigo.timer_troca_estado.stop()
	ringue.inimigo.timer_perambular.stop()
	return ringue


## Uma unica pressao de `ataque` (Space), solta no quadro seguinte ao registro.
func _um_ataque(ringue: Ringue) -> void:
	await wait_physics_frames(1)
	Input.action_press("ataque")
	await wait_physics_frames(3)
	Input.action_release("ataque")
	await wait_physics_frames(2)
	assert_false(ringue.terminou, "fixture: a luta segue em curso")


func test_C436_ataque_unico_logo_na_entrada_conta_um_no_jogador() -> void:
	var ringue: Ringue = _ringue_recem_entrado()
	assert_eq(ringue.jogador.ataques_iniciados, 0, "fixture: comeca em 0 ao entrar")
	await _um_ataque(ringue)
	assert_eq(ringue.jogador.ataques_iniciados, 1, "C436: 1 ataque unico logo na entrada = ataques_iniciados 1")


func test_C437_ataque_unico_logo_na_entrada_publica_um_na_ponte() -> void:
	var ringue: Ringue = _ringue_recem_entrado()
	assert_eq(GameState.montar()["jogador"]["ataques"], 0, "fixture: ponte comeca em 0 ao entrar")
	await _um_ataque(ringue)
	var ponte: Dictionary = GameState.montar()
	assert_eq(ponte["fase"], PonteEstado.FASE_LUTA, "fixture: a ponte esta na fase luta")
	assert_eq(ponte["jogador"]["ataques"], 1, "C437: 1 ataque unico logo na entrada = jogador.ataques 1 na ponte")
