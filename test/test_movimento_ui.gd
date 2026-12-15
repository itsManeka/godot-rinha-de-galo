extends GutTest

# Movimento basico da interface (f684 T9). Os tempos esperados sao lidos do ui.json (copia de T1), nunca do codigo.
# Tempo simulado: o tween e avancado com custom_step, sem await de relogio real (nenhum quadro passa no teste).

const UI_JSON: String = "res://assets/ui/ui.json"


func _movimento() -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(UI_JSON))
	assert_true(dados is Dictionary, "ui.json e um objeto JSON")
	var raiz: Dictionary = dados as Dictionary
	var mov: Dictionary = raiz["movimento"]
	return mov


func _no_em(pos: Vector2) -> Control:
	var no: Control = add_child_autofree(Control.new())
	no.position = pos
	return no


func test_C304_constantes_de_movimento_iguais_ao_ui_json() -> void:
	var mov: Dictionary = _movimento()
	assert_eq(MovimentoUI.MS_APERTA, int(mov["aperta"]["segura_ms"]), "aperta.segura_ms do ui.json")
	assert_eq(MovimentoUI.PX_APERTA, int(mov["solta"]["passa"]), "aperta desloca solta.passa px")
	assert_eq(MovimentoUI.MS_SOLTA, int(mov["solta"]["ms"]), "solta.ms do ui.json")
	assert_eq(MovimentoUI.MS_ENTRA_TELA, int(mov["entra_tela"]["ms"]), "entra_tela.ms do ui.json")
	assert_eq(MovimentoUI.PX_ENTRA_TELA, int(mov["entra_tela"]["px"]), "entra_tela.px do ui.json")
	assert_eq(MovimentoUI.MS_SAI_TELA, int(mov["sai_tela"]["ms"]), "sai_tela.ms do ui.json")
	assert_eq(MovimentoUI.MS_POP, int(mov["pop"]["ms"]), "pop.ms do ui.json")
	var px_pop: Array = mov["pop"]["px"]
	assert_eq(MovimentoUI.PX_POP.size(), px_pop.size(), "pop.px tem o mesmo numero de passos")
	for i: int in range(px_pop.size()):
		assert_eq(MovimentoUI.PX_POP[i], int(px_pop[i]), "pop.px[%d] do ui.json" % i)


func test_C305_entra_tela_termina_em_posicao_inteira_de_repouso() -> void:
	var no: Control = _no_em(Vector2(40, 30))
	var tween: Tween = MovimentoUI.entra_tela(no)
	assert_eq(no.position, Vector2(52, 30), "deslocamento inicial = 12 px exatos")
	tween.custom_step(0.07)
	assert_true(no.position.x > 40.0 and no.position.x < 52.0, "no meio do tween o no esta entre o inicio e o repouso")
	tween.custom_step(1.0)
	assert_eq(no.position, Vector2(40, 30), "posicao final = repouso")
	assert_eq(no.position.x, floorf(no.position.x), "x final e inteiro")
	assert_eq(no.position.y, floorf(no.position.y), "y final e inteiro")


func test_C306_sai_tela_dispara_callback_em_ate_90_ms() -> void:
	var no: Control = _no_em(Vector2.ZERO)
	var disparos: Array = []
	var tween: Tween = MovimentoUI.sai_tela(no, func() -> void: disparos.append(true))
	var tempo_do_disparo: float = -1.0
	for i: int in range(200):
		tween.custom_step(0.001)
		if disparos.size() == 1:
			tempo_do_disparo = tween.get_total_elapsed_time()
			break
	assert_eq(disparos.size(), 1, "callback de troca de cena disparou")
	assert_true(tempo_do_disparo > 0.0 and tempo_do_disparo <= MovimentoUI.MS_SAI_TELA / 1000.0 + 0.002, "callback em <= 90 ms de tempo simulado (medido em passos de 1 ms: %s s)" % tempo_do_disparo)


func test_degenerado_pop_termina_no_repouso_sem_fracao() -> void:
	var no: Control = _no_em(Vector2(10, 20))
	var tween: Tween = MovimentoUI.pop(no)
	tween.custom_step(1.0)
	assert_eq(no.position, Vector2(10, 20), "pop volta ao repouso inteiro")
