extends GutTest

## Rotacao 360 da prova (f679 T4): angulos, grade da montagem e a montagem 4x.

const MONTAGEM: GDScript = preload("res://prova/Montagem.gd")
const CAPTURA: GDScript = preload("res://prova/Captura.gd")
const PASTA_TESTE: String = "user://teste_rotacao"


func _cheia(largura: int, altura: int, cor: Color) -> Image:
	var imagem: Image = Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	imagem.fill(cor)
	return imagem


## `n` quadros 2x2, o quadro i com a cor de componente vermelha i/10 (distintos entre si).
func _quadros(n: int) -> Array[Image]:
	var quadros: Array[Image] = []
	for i: int in n:
		quadros.append(_cheia(2, 2, Color(float(i) / 10.0, 0.5, 0.25, 1.0)))
	return quadros


func after_each() -> void:
	for arquivo: String in [MONTAGEM.ARQUIVO_REAL, MONTAGEM.ARQUIVO_AMPLIADO]:
		var caminho: String = PASTA_TESTE.path_join(arquivo)
		if FileAccess.file_exists(caminho):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(PASTA_TESTE)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA_TESTE))


func test_C149_angulos_de_n_quadros_vao_de_0_a_360_exclusivo_com_passo_igual_e_ordem_crescente() -> void:
	var angulos: Array[float] = MONTAGEM.angulos(8)
	assert_eq(angulos.size(), 8, "8 quadros, 8 angulos")
	assert_eq(angulos[0], 0.0, "quadro 0 = 0 grau")
	assert_eq(angulos[7], 315.0, "ultimo = 360 - passo (360 nao repete o 0)")
	var passos_errados: int = 0
	for i: int in range(1, angulos.size()):
		if not is_equal_approx(angulos[i] - angulos[i - 1], 45.0):
			passos_errados += 1
	assert_eq(passos_errados, 0, "passos diferentes de 45 graus")
	var quatro: Array[float] = MONTAGEM.angulos(4)
	assert_eq(quatro[3], 270.0, "4 quadros: 0, 90, 180, 270")
	assert_eq(MONTAGEM.angulos(0).size(), 0, "zero quadros, nenhum angulo")
	assert_eq(MONTAGEM.angulos(1)[0], 0.0, "um quadro so: 0 grau")


func test_C150_montagem_poe_cada_quadro_na_coluna_e_linha_da_ordem_dos_angulos_e_o_tamanho_e_colunas_x_linhas_x_quadro() -> void:
	assert_eq(MONTAGEM.posicao(0, 4), Vector2i(0, 0), "quadro 0 na origem")
	assert_eq(MONTAGEM.posicao(3, 4), Vector2i(3, 0), "ultimo da 1a linha")
	assert_eq(MONTAGEM.posicao(5, 4), Vector2i(1, 1), "6o quadro: coluna 1, linha 1")
	assert_eq(MONTAGEM.tamanho(8, 4, Vector2i(2, 2)), Vector2i(8, 4), "4 colunas x 2 linhas x quadro 2x2")
	assert_eq(MONTAGEM.tamanho(5, 4, Vector2i(2, 2)), Vector2i(8, 4), "linha incompleta conta como linha")
	var montagem: Image = MONTAGEM.montar(_quadros(8), 4)
	assert_eq(montagem.get_size(), Vector2i(8, 4), "tamanho da montagem")
	var errados: int = 0
	for i: int in 8:
		var pos: Vector2i = MONTAGEM.posicao(i, 4)
		var cor: Color = montagem.get_pixel(pos.x * 2 + 1, pos.y * 2 + 1)
		if absf(cor.r - float(i) / 10.0) > 0.01:
			errados += 1
	assert_eq(errados, 0, "quadros fora da posicao da ordem dos angulos")
	assert_eq(MONTAGEM.montar([] as Array[Image], 4).get_size(), Vector2i(1, 1), "sem quadros: imagem minima")


func test_C153_tempos_do_clip_vao_de_0_a_duracao_exclusiva_e_o_lado_esquerdo_e_o_direito_espelhado() -> void:
	var tempos: Array[float] = MONTAGEM.tempos(1.0, 8)
	assert_eq(tempos.size(), 8, "8 quadros, 8 instantes")
	assert_eq(tempos[0], 0.0, "primeiro instante = 0")
	assert_eq(tempos[7], 0.875, "ultimo = duracao - passo (o laco nao repete o 0)")
	assert_eq(MONTAGEM.tempos(1.0, 0).size(), 0, "zero quadros, nenhum instante")
	assert_eq(MONTAGEM.escala_do_lado("direito"), Vector3.ONE, "direito: escala 1")
	assert_eq(MONTAGEM.escala_do_lado("esquerdo"), Vector3(-1.0, 1.0, 1.0), "esquerdo: espelhado em X")
	assert_eq(MONTAGEM.escala_do_lado("qualquer"), Vector3.ONE, "lado desconhecido cai no direito")
	assert_eq(MONTAGEM.CLIPS, ["andar", "golpe"] as Array[String], "clips da prova")
	assert_eq(MONTAGEM.LADOS.size(), 2, "dois lados")


func test_C153_gravar_animacao_grava_real_e_4x_e_nunca_em_res() -> void:
	var quadros: Array[Image] = _quadros(16)
	assert_eq(CAPTURA.gravar_animacao("andar", quadros, PASTA_TESTE), OK, "gravou as duas montagens do clip")
	var real: Image = Image.load_from_file(PASTA_TESTE.path_join("andar" + MONTAGEM.SUFIXO_REAL))
	var grande: Image = Image.load_from_file(PASTA_TESTE.path_join("andar" + MONTAGEM.SUFIXO_AMPLIADO))
	assert_not_null(real, "andar_real.png abre")
	assert_not_null(grande, "andar_4x.png abre")
	assert_eq(real.get_size(), Vector2i(8, 8), "real: 4 colunas x 4 linhas de quadros 2x2")
	assert_eq(grande.get_size(), real.get_size() * 4, "4x o tamanho do real")
	assert_eq(CAPTURA.gravar_animacao("andar", quadros, "res://assets/x"), ERR_UNAUTHORIZED, "nunca grava em res://")
	for arquivo: String in ["andar" + MONTAGEM.SUFIXO_REAL, "andar" + MONTAGEM.SUFIXO_AMPLIADO]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA_TESTE.path_join(arquivo)))


func test_ponto_no_plano_e_onde_o_raio_central_cruza_a_altura_do_galo() -> void:
	var ponto: Vector3 = MONTAGEM.ponto_no_plano(Vector3(1.0, 5.0, 8.0), Vector3(0.0, -0.5, -1.0), 0.3)
	assert_true(ponto.is_equal_approx(Vector3(1.0, 0.3, -1.4)), "t = 9.4: x fica, y cai para 0.3, z = 8 - 9.4; veio %s" % ponto)


func test_ponto_no_plano_com_raio_paralelo_ao_plano_devolve_a_origem_sem_dividir_por_zero() -> void:
	var origem: Vector3 = Vector3(2.0, 3.0, 4.0)
	assert_eq(MONTAGEM.ponto_no_plano(origem, Vector3(0.0, 0.0, -1.0), 0.3), origem, "direcao sem y: a origem")


func test_C151_montagem_4x_tem_exatamente_4x_a_largura_e_a_altura_da_montagem_de_tamanho_real() -> void:
	var quadros: Array[Image] = _quadros(8)
	var real: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_REAL)
	var grande: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_AMPLIADO)
	assert_eq(grande.get_width(), 4 * real.get_width(), "largura 4x a da montagem real")
	assert_eq(grande.get_height(), 4 * real.get_height(), "altura 4x a da montagem real")
	assert_eq(real.get_size(), Vector2i(8, 4), "real: quadros sem ampliar")
	var gravada: Error = CAPTURA.gravar_rotacao(quadros, PASTA_TESTE)
	assert_eq(gravada, OK, "gravou as duas montagens")
	var lida_real: Image = Image.load_from_file(PASTA_TESTE.path_join(MONTAGEM.ARQUIVO_REAL))
	var lida_grande: Image = Image.load_from_file(PASTA_TESTE.path_join(MONTAGEM.ARQUIVO_AMPLIADO))
	assert_not_null(lida_real, "rotacao_real.png abre")
	assert_not_null(lida_grande, "rotacao_4x.png abre")
	assert_eq(lida_grande.get_size(), lida_real.get_size() * 4, "arquivos: 4x o tamanho do real")
	assert_eq(CAPTURA.gravar_rotacao(quadros, "res://assets/x"), ERR_UNAUTHORIZED, "nunca grava dentro de res://")
