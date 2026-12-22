extends GutTest

# f770 T11: Rei dos Galos na composicao (`rei_dos_galos*.yaml`). O retrato do campeao da vez (`<campeao>_retrato`) e a
# etiqueta vem de `Global.get_nome_campeao()` (C369-C372); `Voltar` e `Lutar` cabem em 320x180 sem cobrir nada (C373);
# a cena nao usa mais `personagens.png` (C374).

const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
# f854 T7: o Rei esta no quadro 480x270 inteiro (sem a area segura legada x 24-296, y 0-168)
const AREA_X_MIN: float = 0.0
const AREA_X_MAX: float = 480.0
const AREA_Y_MAX: float = 270.0
const CENTRO_ATLAS: String = "res://assets/composicao/%s_retrato/%s_retrato.png"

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


func _confere_variante(fase: int, slug: String, nome: String) -> void:
	var rei: Control = await _rei(fase)
	var campeao: TextureRect = rei.get_node("Campeao") as TextureRect
	var atlas: AtlasTexture = campeao.texture as AtlasTexture
	assert_not_null(atlas, "%s: o retrato e um recorte da folha" % nome)
	assert_eq(atlas.atlas.resource_path, CENTRO_ATLAS % [slug, slug], "%s: o retrato exibido e %s_retrato" % [nome, slug])
	assert_eq(Global.get_nome_campeao(), nome, "%s: Global.get_nome_campeao() devolve o nome" % nome)
	assert_eq((rei.get_node("Nome") as Label).text, nome, "%s: a etiqueta mostra o nome do campeao" % nome)


func test_C369_variante_laerte_retrato_e_etiqueta() -> void:
	await _confere_variante(4, "laerte", "Laerte")


func test_C370_variante_maneka_retrato_e_etiqueta() -> void:
	await _confere_variante(3, "maneka", "Maneka")


func test_C371_variante_viniboy_retrato_e_etiqueta() -> void:
	await _confere_variante(1, "viniboy", "Viniboy")


func test_C372_variante_wilk_retrato_e_etiqueta() -> void:
	await _confere_variante(2, "wilk", "Wilk")


func test_C373_voltar_e_lutar_cabem_na_tela_sem_se_cobrir() -> void:
	var rei: Control = await _rei(0)
	var voltar: Button = rei.get_node("Voltar") as Button
	var lutar: Button = rei.get_node("Lutar") as Button
	assert_eq(lutar.theme_type_variation, &"Cta", "C373: Lutar e a acao principal (cta)")
	for botao: Button in [voltar, lutar]:
		var r: Rect2 = botao.get_rect()
		assert_gte(r.position.x, AREA_X_MIN, "C373: %s dentro da area segura (x)" % botao.name)
		assert_lte(r.end.x, AREA_X_MAX, "C373: %s dentro da area segura (x fim)" % botao.name)
		assert_lte(r.end.y, AREA_Y_MAX, "C373: %s dentro da area segura (y fim)" % botao.name)
		assert_gte(r.size.x, ControlesToqueConfig.ALVO, "C373: %s largura >= ALVO" % botao.name)
		assert_gte(r.size.y, ControlesToqueConfig.ALVO, "C373: %s altura >= ALVO" % botao.name)
		for nome_no: String in ["PainelGalo", "Campeao"]:
			var no_rect: Rect2 = (rei.get_node(nome_no) as Control).get_rect()
			assert_false(r.intersects(no_rect), "C373: %s nao cobre o %s" % [nome_no, botao.name])
	assert_false(voltar.get_rect().intersects(lutar.get_rect()), "C373: Voltar e Lutar nao se intersectam")


func test_C374_cena_nao_usa_mais_personagens_e_o_painel_do_galo_segue_preenchido() -> void:
	var rei: Control = await _rei(0)
	assert_null(rei.get_node_or_null("Personagem"), "C374: o no Personagem antigo saiu")
	var recursos: Array[String] = []
	var cena: PackedScene = load(CENA_REI) as PackedScene
	var estado: SceneState = cena.get_state()
	for i: int in range(estado.get_node_count()):
		for p: int in range(estado.get_node_property_count(i)):
			var valor: Variant = estado.get_node_property_value(i, p)
			if valor is Texture2D:
				recursos.append((valor as Texture2D).resource_path)
	assert_false(recursos.has("res://assets/personagens.png"), "C374: personagens.png nao e referenciada pela cena")
	assert_eq((rei.get_node("PainelGalo/Raca") as Label).text, Global.get_galo_campeao().get_raca(), "C374: painel traz o galo do campeao")
	assert_eq((rei.get_node("Nome") as Label).text, "Wendel", "C374: etiqueta traz o nome do campeao")
