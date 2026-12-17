extends GutTest

# f853 T4: o `ReiDosGalos` segue com o painel de hoje (156x118, retrato, 8 rotulos, `Rolagem` de 77 de largura) mesmo com
# a base `PainelGalo.tscn` mudando de geometria (T3): todo campo que a cena herdava do painel esta fixado na instancia do Rei.

const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const CAMPEOES: int = 5

# Offsets (esq, topo, dir, base) do `PainelGalo.tscn` do HEAD, como o Rei os mostrava antes da f853 (cena instanciada)
const OFFSETS_DO_REI: Dictionary = {
	"Raca": [12.0, 10.0, 144.0, 32.0],
	"Retrato": [0.0, 20.0, 96.0, 116.0],
	"TamanhoTexto": [75.0, 32.0, 137.0, 44.0],
	"Tamanho": [136.0, 32.0, 154.0, 44.0],
	"ForcaTexto": [75.0, 46.0, 137.0, 58.0],
	"Forca": [136.0, 46.0, 154.0, 58.0],
	"VelocidadeTexto": [75.0, 60.0, 137.0, 72.0],
	"Velocidade": [136.0, 60.0, 154.0, 72.0],
	"ResistenciaTexto": [75.0, 74.0, 137.0, 86.0],
	"Resistencia": [136.0, 74.0, 154.0, 86.0],
	"Rolagem": [73.0, -30.0, 150.0, -6.0],
}

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo


func _rei(fase: int) -> Control:
	Global.campeao = fase
	var no: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	await wait_process_frames(3)
	return no


func test_c2263_offsets_herdados_do_painel_no_rei_iguais_aos_do_head() -> void:
	# Fora da arvore: `_ready` do painel nao roda e nao reescreve o topo da `Rolagem`
	var rei: Control = (load(CENA_REI) as PackedScene).instantiate() as Control
	autofree(rei)
	for nome_no: String in OFFSETS_DO_REI:
		var no: Control = rei.get_node("PainelGalo/%s" % nome_no) as Control
		var esperado: Array = OFFSETS_DO_REI[nome_no]
		var lido: Array = [no.offset_left, no.offset_top, no.offset_right, no.offset_bottom]
		assert_eq(lido, esperado, "%s: offsets (esq, topo, dir, base) %s diferem do HEAD %s" % [nome_no, lido, esperado])
	var rolagem: Control = rei.get_node("PainelGalo/Rolagem") as Control
	assert_eq([rolagem.anchor_top, rolagem.anchor_bottom], [1.0, 1.0], "Rolagem: ancoras vertical presas na base da placa")


func test_c2264_rolagem_do_rei_e_multiplo_da_linha_e_tem_ao_menos_uma_linha_nos_5_campeoes() -> void:
	for fase: int in range(CAMPEOES):
		var rei: Control = await _rei(fase)
		var rolagem: ScrollContainer = rei.get_node("PainelGalo/Rolagem") as ScrollContainer
		var texto: RichTextLabel = rei.get_node("PainelGalo/Rolagem/Descricao") as RichTextLabel
		var linha: float = ceilf(texto.get_theme_font("normal_font").get_height(texto.get_theme_font_size("normal_font_size"))) + float(texto.get_theme_constant("line_separation"))
		assert_eq(fmod(rolagem.size.y, linha), 0.0, "campeao %d: Rolagem.size.y %s nao e multiplo da linha %s" % [fase, rolagem.size.y, linha])
		assert_gte(rolagem.size.y, linha, "campeao %d: Rolagem.size.y %s menor que uma linha (%s)" % [fase, rolagem.size.y, linha])
