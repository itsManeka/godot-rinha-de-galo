extends GutTest

## Imagem composta do gate (f679 T17): ordem e tamanho dos paineis, escala do sprite 2D, gravacao do `composta.png`.

const COMPOSICAO: GDScript = preload("res://prova/Composicao.gd")
const CAPTURA: GDScript = preload("res://prova/Captura.gd")
const PASTA_TESTE: String = "user://teste_composta"
const PASTA_PROIBIDA: String = "res://assets/x"


func _cheia(largura: int, altura: int, cor: Color) -> Image:
	var imagem: Image = Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	imagem.fill(cor)
	return imagem


func after_each() -> void:
	# limpa a saida do teste; a limpeza de assets/x so age se uma mutacao deixou escapar a gravacao
	for pasta: String in [PASTA_TESTE, PASTA_PROIBIDA]:
		for arquivo: String in ["composta.png", "comparacao.png"]:
			var caminho: String = pasta.path_join(arquivo)
			if FileAccess.file_exists(caminho):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(pasta)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pasta))


func test_C178_composta_tem_3_paineis_na_ordem_close_jogo_sprite_com_largura_e_altura_do_helper() -> void:
	var close: Image = _cheia(10, 8, Color.RED)
	var jogo: Image = _cheia(20, 6, Color.GREEN)
	var sprite: Image = _cheia(4, 4, Color.BLUE)
	var composta: Image = COMPOSICAO.compor(close, jogo, sprite)
	var margem: int = COMPOSICAO.MARGEM
	assert_eq(composta.get_width(), 10 + 20 + 4 + 4 * margem, "largura = soma dos paineis + 4 margens")
	assert_eq(composta.get_height(), 8 + 2 * margem, "altura = a do maior painel + 2 margens")
	var vertical: int = composta.get_height() >> 1
	assert_eq(composta.get_pixel(margem + 5, vertical), Color.RED, "1o painel (close) em vermelho")
	assert_eq(composta.get_pixel(2 * margem + 10 + 10, vertical), Color.GREEN, "2o painel (jogo) em verde")
	assert_eq(composta.get_pixel(3 * margem + 30 + 2, vertical), Color.BLUE, "3o painel (sprite) em azul")
	assert_eq(composta.get_pixel(2, 2), COMPOSICAO.FUNDO, "margem com a cor de fundo")


func test_C178_tamanho_do_helper_sem_paineis_e_com_um_painel() -> void:
	var vazio: Array[Vector2i] = []
	assert_eq(COMPOSICAO.tamanho(vazio), Vector2i(COMPOSICAO.MARGEM, 2 * COMPOSICAO.MARGEM), "sem paineis: so margens")
	var um: Array[Vector2i] = [Vector2i(5, 7)]
	assert_eq(COMPOSICAO.tamanho(um), Vector2i(5 + 2 * COMPOSICAO.MARGEM, 7 + 2 * COMPOSICAO.MARGEM), "um painel")


func test_C179_sprite_2d_sai_4x_na_altura_dos_paineis_3d_sem_suavizar_e_o_3d_segue_linear() -> void:
	assert_eq(COMPOSICAO.FATOR_SPRITE, 4, "sprite ampliado 4x (viewport 2D 320x180 -> 1280x720)")
	assert_eq(COMPOSICAO.FATOR_JOGO, 2, "painel do jogo ampliado 2x")
	assert_eq(COMPOSICAO.PAINEL_TAMANHO, Vector2i(1280, 720), "painel do sprite com o tamanho dos paineis 3D")
	assert_eq(COMPOSICAO.painel_sprite(_cheia(6, 6, Color.BLACK)).get_size(), COMPOSICAO.PAINEL_TAMANHO, "altura = a dos 3D")
	# folha 6x6 (3x3 celulas de 2x2): o quadro 4 (centro) tem esquerda vermelha e direita azul
	var folha: Image = _cheia(6, 6, Color.BLACK)
	folha.set_pixel(2, 2, Color.RED)
	folha.set_pixel(2, 3, Color.RED)
	folha.set_pixel(3, 2, Color.BLUE)
	folha.set_pixel(3, 3, Color.BLUE)
	var painel: Image = COMPOSICAO.painel_sprite(folha, Vector2i(16, 16))
	assert_eq(painel.get_size(), Vector2i(16, 16), "painel do tamanho pedido")
	# quadro 2x2 ampliado 4x = 8x8, centrado: origem (4, 4); vermelho em x 4..7, azul em x 8..11
	assert_eq(painel.get_pixel(7, 8), Color.RED, "borda esquerda sem mistura de cor")
	assert_eq(painel.get_pixel(8, 8), Color.BLUE, "borda direita sem mistura de cor")
	assert_eq(painel.get_pixel(4, 4), Color.RED, "quadro ampliado 4x comeca no centro do painel")
	assert_eq(painel.get_pixel(3, 4), COMPOSICAO.FUNDO_SPRITE, "fora do sprite, fundo neutro")
	assert_eq(painel.get_pixel(0, 0), COMPOSICAO.FUNDO_SPRITE, "canto do painel, fundo neutro")
	var faixa: Image = Image.create(2, 1, false, Image.FORMAT_RGBA8)
	faixa.set_pixel(0, 0, Color.BLACK)
	faixa.set_pixel(1, 0, Color.WHITE)
	var linear: Image = COMPOSICAO.painel_3d(faixa)
	assert_eq(linear.get_size(), Vector2i(4, 2), "painel 3D ampliado 2x")
	var meio: Color = linear.get_pixel(1, 0)
	assert_true(meio.r > 0.0 and meio.r < 1.0, "painel 3D ampliado com filtro linear (cinza intermediario)")


func test_C180_gravar_composta_recusa_pasta_dentro_do_projeto() -> void:
	var folha: Image = _cheia(6, 6, Color.BLACK)
	var erro: Error = CAPTURA.gravar_composta(_cheia(4, 4, Color.RED), _cheia(4, 4, Color.GREEN), folha, PASTA_PROIBIDA)
	assert_eq(erro, ERR_UNAUTHORIZED, "nunca grava dentro de res:// (assets so lidos)")
	assert_false(FileAccess.file_exists(PASTA_PROIBIDA.path_join("composta.png")), "nada gravado em assets")


func test_C181_captura_grava_composta_png_com_o_tamanho_do_helper_e_sem_saida_o_codigo_e_2() -> void:
	var close: Image = _cheia(8, 4, Color.RED)
	var jogo: Image = _cheia(8, 4, Color.GREEN)
	var folha: Image = _cheia(6, 6, Color.BLUE)
	var erro: Error = CAPTURA.gravar_composta(close, jogo, folha, PASTA_TESTE)
	assert_eq(erro, OK, "gravou composta.png")
	var lida: Image = Image.load_from_file(PASTA_TESTE.path_join("composta.png"))
	assert_not_null(lida, "composta.png existe e abre")
	var esperado: Vector2i = COMPOSICAO.tamanho(
		[Vector2i(16, 8), Vector2i(16, 8), COMPOSICAO.painel_sprite(folha).get_size()] as Array[Vector2i]
	)
	assert_eq(lida.get_size(), esperado, "tamanho da composta igual ao do helper")
	assert_eq(CAPTURA.CODIGO_SEM_SAIDA, 2, "sem --saida o codigo de saida e 2")
	assert_eq(CAPTURA.argumento_saida(PackedStringArray()), "", "sem --saida o argumento e vazio")


func test_C161_comparacao_sprite_e_3d_mesma_altura_lado_a_lado_largura_soma_mais_margem() -> void:
	var quadro: Image = _cheia(640, 360, Color.GREEN)
	var folha: Image = _cheia(6, 6, Color.BLUE)
	var comparada: Image = COMPOSICAO.comparar(quadro, folha)
	var painel: Vector2i = COMPOSICAO.PAINEL_TAMANHO
	var margem: int = COMPOSICAO.MARGEM
	assert_eq(comparada.get_size(), Vector2i(2 * painel.x + 3 * margem, painel.y + 2 * margem), "largura = soma dos dois paineis + 3 margens; altura = a do painel + 2 margens")
	var meio_y: int = margem + (painel.y >> 1)
	assert_eq(comparada.get_pixel(margem + (painel.x >> 1), meio_y), Color.GREEN, "painel 3D a esquerda, com o quadro do mundo")
	assert_eq(comparada.get_pixel(2 * margem + painel.x + (painel.x >> 1), meio_y), Color.BLUE, "sprite 2D a direita, na mesma altura")


func test_C161_gravar_comparacao_recusa_pasta_dentro_do_projeto() -> void:
	var erro: Error = CAPTURA.gravar_comparacao(_cheia(640, 360, Color.GREEN), _cheia(6, 6, Color.BLUE), PASTA_PROIBIDA)
	assert_eq(erro, ERR_UNAUTHORIZED, "comparacao.png nunca grava dentro de res:// (assets so lidos)")
	assert_false(FileAccess.file_exists(PASTA_PROIBIDA.path_join("comparacao.png")), "nada gravado em assets")
