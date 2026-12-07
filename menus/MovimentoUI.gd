class_name MovimentoUI
extends RefCounted

# Movimento basico da interface (f684 T9): tempos e deslocamentos do bloco `movimento` do assets/ui/ui.json.
# Posicoes sao inteiras: o tween so vai ate a posicao de repouso (ou repouso + px inteiro). Sem escala fracionaria.

const MS_APERTA: int = 80
const PX_APERTA: int = 1
const MS_SOLTA: int = 60
const MS_ENTRA_TELA: int = 140
const PX_ENTRA_TELA: int = 12
const MS_SAI_TELA: int = 90
const MS_POP: int = 120
const PX_POP: Array[int] = [-4, -2, 0]

const META_REPOUSO: StringName = &"movimento_ui_repouso"
const META_TWEEN: StringName = &"movimento_ui_tween"


static func entra_tela(no: Control) -> Tween:
	var repouso: Vector2 = _repouso(no)
	no.position = repouso + Vector2(PX_ENTRA_TELA, 0)
	var tween: Tween = _novo_tween(no)
	tween.tween_property(no, "position", repouso, MS_ENTRA_TELA / 1000.0)
	tween.tween_callback(_limpa_repouso.bind(no))
	return tween


static func sai_tela(no: Control, ao_terminar: Callable) -> Tween:
	var tween: Tween = _novo_tween(no)
	tween.tween_property(no, "modulate:a", 0.0, MS_SAI_TELA / 1000.0)
	tween.tween_callback(ao_terminar)
	return tween


static func aperta(no: Control) -> Tween:
	var repouso: Vector2 = _repouso(no)
	var tween: Tween = _novo_tween(no)
	tween.tween_property(no, "position", repouso + Vector2(0, PX_APERTA), MS_APERTA / 1000.0)
	return tween


static func solta(no: Control) -> Tween:
	var repouso: Vector2 = _repouso(no)
	var tween: Tween = _novo_tween(no)
	tween.tween_property(no, "position", repouso, MS_SOLTA / 1000.0)
	tween.tween_callback(_limpa_repouso.bind(no))
	return tween


static func pop(no: Control) -> Tween:
	var repouso: Vector2 = _repouso(no)
	var tween: Tween = _novo_tween(no)
	var passo: float = MS_POP / 1000.0 / PX_POP.size()
	for px: int in PX_POP:
		tween.tween_property(no, "position", repouso + Vector2(0, px), passo)
	tween.tween_callback(_limpa_repouso.bind(no))
	return tween


static func _repouso(no: Control) -> Vector2:
	if not no.has_meta(META_REPOUSO):
		no.set_meta(META_REPOUSO, no.position)
	return no.get_meta(META_REPOUSO) as Vector2


static func _limpa_repouso(no: Control) -> void:
	if is_instance_valid(no) and no.has_meta(META_REPOUSO):
		no.remove_meta(META_REPOUSO)


static func _novo_tween(no: Control) -> Tween:
	if no.has_meta(META_TWEEN):
		var anterior: Tween = no.get_meta(META_TWEEN) as Tween
		if anterior != null and anterior.is_valid():
			anterior.kill()
	var tween: Tween = no.create_tween()
	no.set_meta(META_TWEEN, tween)
	return tween
