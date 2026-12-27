extends GutTest

# Ferramenta de avaliacao (autoload `Avaliacao`): quando liga, nome do arquivo, registro, marca, gravacao nativa e
# pausa da janela. A captura da tela e o caminho web sao provados no navegador.

const SCRIPT: GDScript = preload("res://avaliacao/Avaliacao.gd")
const PASTA_TMP: String = "user://gut_avaliacoes"

var _pausa_antes: bool = false


func before_each() -> void:
	_pausa_antes = get_tree().paused


func after_each() -> void:
	get_tree().paused = _pausa_antes
	_apagar_pasta()


func _apagar_pasta() -> void:
	if not DirAccess.dir_exists_absolute(PASTA_TMP):
		return
	for arquivo: String in DirAccess.get_files_at(PASTA_TMP):
		DirAccess.remove_absolute(PASTA_TMP.path_join(arquivo))
	DirAccess.remove_absolute(PASTA_TMP)


func _nova(debug: bool, arg: Variant, tem_tela: bool) -> Node:
	var no: Node = SCRIPT.new()
	no.leitor_debug = func() -> bool: return debug
	no.leitor_arg = func() -> Variant: return arg
	no.leitor_tela = func() -> bool: return tem_tela
	no.pasta = PASTA_TMP
	add_child_autofree(no)
	return no


func _imagem() -> Image:
	var imagem: Image = Image.create(96, 54, false, Image.FORMAT_RGBA8)
	imagem.fill(Color.RED)
	return imagem


func test_ligada_por_debug_ou_parametro_e_zero_desliga() -> void:
	assert_true(SCRIPT.ligada_por(true, null), "debug liga sem parametro")
	assert_false(SCRIPT.ligada_por(false, null), "release sem parametro")
	assert_true(SCRIPT.ligada_por(false, ""), "release com ?avaliar")
	assert_true(SCRIPT.ligada_por(false, "abc123"), "release com token")
	assert_false(SCRIPT.ligada_por(true, "0"), "0 desliga em debug")
	assert_false(SCRIPT.ligada_por(false, "0"), "0 desliga em release")


func test_nome_do_arquivo_com_zeros_a_esquerda() -> void:
	var quando: Dictionary = {"year": 2026, "month": 3, "day": 4, "hour": 5, "minute": 6, "second": 7}
	assert_eq(SCRIPT.nome_do_arquivo(quando), "20260304-050607")


func test_marca_normalizada_dentro_na_borda_e_fora() -> void:
	var area: Rect2 = Rect2(10.0, 20.0, 100.0, 50.0)
	assert_eq(SCRIPT.marca_normalizada(Vector2(60.0, 45.0), area), Vector2(0.5, 0.5))
	assert_eq(SCRIPT.marca_normalizada(Vector2(110.0, 70.0), area), Vector2.ONE)
	assert_null(SCRIPT.marca_normalizada(Vector2(9.0, 45.0), area), "fora a esquerda")
	assert_null(SCRIPT.marca_normalizada(Vector2(60.0, 71.0), area), "fora embaixo")
	assert_null(SCRIPT.marca_normalizada(Vector2.ZERO, Rect2()), "area vazia")


func test_monta_registro_junta_contexto_e_texto() -> void:
	var etiquetas: Array[String] = ["Arte", "Bug"]
	var registro: Dictionary = SCRIPT.monta_registro("Ótimo", etiquetas, Vector2(0.25, 0.75), {"fase": "luta"}, "a.png")
	assert_eq(registro["texto"], "Ótimo")
	assert_eq(registro["etiquetas"], etiquetas)
	assert_eq(registro["marca"], {"x": 0.25, "y": 0.75})
	assert_eq(registro["fase"], "luta")
	assert_eq(registro["arquivo_png"], "a.png")
	var sem_marca: Dictionary = SCRIPT.monta_registro("", etiquetas, null, {}, "b.png")
	assert_null(sem_marca["marca"])


func test_posicao_do_chip_respeita_os_insets() -> void:
	var visivel: Rect2 = Rect2(0.0, 0.0, 480.0, 270.0)
	var insets: Dictionary = {"esq": 20, "topo": 6, "dir": 0, "base": 0}
	assert_eq(SCRIPT.posicao_do_chip(visivel, insets), Vector2(20.0, SCRIPT.CHIP_Y + 6.0))


func test_desligada_nao_cria_nos_nem_processa_input() -> void:
	for caso: Array in [[false, null, true], [true, "0", true], [true, null, false]]:
		var no: Node = _nova(caso[0], caso[1], caso[2])
		assert_eq(no.get_child_count(), 0, "sem nos: %s" % str(caso))
		assert_false(no.is_processing_input(), "sem input: %s" % str(caso))
		no.abrir(_imagem())
		assert_false(no.esta_aberta(), "nao abre: %s" % str(caso))


func test_janela_pausa_e_devolve_a_pausa_anterior() -> void:
	var no: Node = _nova(true, null, true)
	for antes: bool in [false, true]:
		get_tree().paused = antes
		no.abrir(_imagem())
		assert_true(no.esta_aberta())
		assert_true(get_tree().paused, "pausado com a janela")
		no.fechar()
		assert_false(no.esta_aberta())
		assert_eq(get_tree().paused, antes, "pausa anterior %s" % antes)


func test_salvar_na_janela_grava_png_e_json() -> void:
	var no: Node = _nova(true, null, true)
	no.abrir(_imagem())
	(no.find_child("Campo", true, false) as TextEdit).text = "Ação rápida demais"
	no.salvar()
	no.fechar()
	var arquivos: PackedStringArray = DirAccess.get_files_at(PASTA_TMP)
	assert_eq(arquivos.size(), 2, "um PNG e um JSON")
	for arquivo: String in arquivos:
		var caminho: String = PASTA_TMP.path_join(arquivo)
		if arquivo.ends_with(".json"):
			var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(caminho))
			assert_eq(dados["texto"], "Ação rápida demais")
			assert_true(arquivos.has(str(dados["arquivo_png"])), "aponta para o PNG gravado")
			assert_true(dados.has("cena") and dados.has("estado") and dados.has("motor"), "leva o contexto")
		else:
			var lida: Image = Image.load_from_file(ProjectSettings.globalize_path(caminho))
			assert_eq(lida.get_size(), Vector2i(96, 54))


func test_gravar_duas_vezes_no_mesmo_segundo_nao_sobrescreve() -> void:
	var primeiro: String = SCRIPT.gravar_nativo(PASTA_TMP, "x", {}, _imagem())
	var segundo: String = SCRIPT.gravar_nativo(PASTA_TMP, "x", {}, _imagem())
	assert_ne(primeiro, segundo)
	assert_eq(DirAccess.get_files_at(PASTA_TMP).size(), 4)
