extends GutTest

## Diorama da prova de rota Blender (f679 T7): painel 2D fora do SubViewport do mundo, carga headless, declaracao no
## LEIAME e icone renderizado do proprio `.glb`. A aparencia (legibilidade, galo visivel) e julgada pela imagem capturada.

const DIORAMA: PackedScene = preload("res://prova/Diorama.tscn")
const DIORAMA_SCRIPT: GDScript = preload("res://prova/Diorama.gd")
const PROVA_SCRIPT: GDScript = preload("res://prova/Prova.gd")
const LEIAME: String = "res://prova/LEIAME.md"
const ARQUIVOS_DO_DIORAMA: Array[String] = ["res://prova/Diorama.gd", "res://prova/Diorama.tscn"]


func _novo_diorama() -> Node:
	var diorama: Node = DIORAMA.instantiate()
	add_child_autofree(diorama)
	return diorama


func test_C158_painel_2d_fica_em_canvaslayer_fora_do_subviewport_sem_environment_do_mundo() -> void:
	var diorama: Node = _novo_diorama()
	var camada: CanvasLayer = diorama.call("camada_interface") as CanvasLayer
	assert_not_null(camada, "o painel 2D tem CanvasLayer")
	assert_eq(camada.get_parent(), diorama, "CanvasLayer do painel deve ser filho do Diorama, fora do SubViewport do mundo")
	var mundo: SubViewport = diorama.call("mundo") as SubViewport
	assert_ne(camada.get_viewport(), mundo, "painel 2D nao pode desenhar no viewport do mundo")
	assert_ne(camada.get_viewport(), diorama.call("viewport_do_icone"), "painel 2D nao desenha no viewport do icone")
	var no: Node = camada
	while no != null:
		assert_false(no is SubViewport, "ancestral do painel e SubViewport: %s" % no.name)
		assert_false(no is WorldEnvironment, "ancestral do painel e WorldEnvironment: %s" % no.name)
		no = no.get_parent()
	assert_eq(camada.find_children("*", "WorldEnvironment", true, false).size(), 0, "painel sem WorldEnvironment")
	assert_eq(camada.find_children("*", "SubViewport", true, false).size(), 0, "painel sem SubViewport")
	assert_gt(camada.find_children("*", "Control", true, false).size(), 0, "painel tem controles de UI")
	var ambiente: WorldEnvironment = diorama.get_node("Mundo/Ambiente") as WorldEnvironment
	assert_true(ambiente.environment.fog_enabled, "o mundo 3D tem fog (que o painel nao recebe)")
	assert_ne(mundo.msaa_3d, Viewport.MSAA_DISABLED, "o mundo 3D tem MSAA (que o painel nao recebe)")


func test_C159_diorama_carrega_headless_e_o_escolhido_esta_declarado_no_leiame() -> void:
	var diorama: Node = _novo_diorama()
	assert_not_null(diorama.get("vendedor"), "vendedor presente no diorama")
	assert_not_null(diorama.get("galo_balcao"), "galo.glb instanciado sobre o balcao")
	assert_true(FileAccess.file_exists(LEIAME), "LEIAME da prova existe")
	var texto: String = FileAccess.get_file_as_string(LEIAME)
	assert_true(texto.contains("## Diorama"), "LEIAME tem a secao Diorama")
	var nome: String = DIORAMA_SCRIPT.NOME_DIORAMA
	assert_ne(nome, "", "o diorama tem nome")
	assert_true(texto.contains(nome), "LEIAME declara o diorama escolhido: %s" % nome)


func test_C160_icone_e_a_viewport_texture_do_modelo_e_nao_arte_2d_de_assets() -> void:
	var diorama: Node = _novo_diorama()
	var textura: Texture2D = diorama.call("textura_do_icone") as Texture2D
	assert_true(textura is ViewportTexture, "textura do icone deve ser ViewportTexture")
	var viewport: SubViewport = diorama.call("viewport_do_icone") as SubViewport
	assert_eq(textura, viewport.get_texture(), "a textura do icone e a do SubViewport que renderiza o modelo")
	var modelo: Node3D = diorama.get("modelo_icone") as Node3D
	assert_not_null(modelo, "o SubViewport do icone tem o modelo")
	assert_true(viewport.is_ancestor_of(modelo), "o modelo do icone vive dentro do SubViewport do icone")
	assert_eq(modelo.scene_file_path, PROVA_SCRIPT.CAMINHO_GALO, "o icone renderiza o proprio .glb da prova")
	assert_gt(modelo.find_children("*", "MeshInstance3D", true, false).size(), 0, "o modelo do icone tem malha")
	for arquivo: String in ARQUIVOS_DO_DIORAMA:
		assert_false(
			FileAccess.get_file_as_string(arquivo).contains("res://assets"), "arte 2D de assets/ referenciada em %s" % arquivo
		)
