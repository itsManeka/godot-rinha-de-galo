extends GutTest

# Movimento e IA (f638 T5): Jogador e Inimigo leem aceleracao, friccao, freio, intervalos de IA e centro do ringue de
# Balanceamento.padrao(). Jogador/Inimigo sao criados com .new() (sem arvore) para os campos; a IA de perambular
# precisa de Timer, entao o Inimigo entra na arvore pela cena.

const CENA_INIMIGO := "res://inimigo/Inimigo.tscn"
const SEMENTE := 1234


func test_C91_jogador_e_inimigo_expoem_aceleracao_friccao_e_freio_do_recurso() -> void:
	var jogador: Jogador = autofree(Jogador.new()) as Jogador
	var inimigo: Inimigo = autofree(Inimigo.new()) as Inimigo
	assert_eq(jogador.ACELERACAO, 500.0, "Jogador.ACELERACAO vem do recurso")
	assert_eq(jogador.FRICCAO, 500.0, "Jogador.FRICCAO vem do recurso")
	assert_eq(jogador.FREIO_AO_SER_ATACADO, 200.0, "Jogador.FREIO_AO_SER_ATACADO vem do recurso")
	assert_eq(inimigo.ACELERACAO, 500.0, "Inimigo.ACELERACAO vem do recurso")
	assert_eq(inimigo.FRICCAO, 500.0, "Inimigo.FRICCAO vem do recurso")
	assert_eq(inimigo.FREIO_AO_SER_ATACADO, 200.0, "Inimigo.FREIO_AO_SER_ATACADO vem do recurso")


func test_C92_perambular_do_inimigo_cai_no_centro_do_ringue_com_a_ordem_de_sorteio_do_head() -> void:
	var inimigo: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	# Fora da area de controle o destino e sorteado no centro do ringue: x em randf_range(92, 225), depois y em
	# randf_range(50, 125), na mesma ordem do HEAD. Esperado calculado de um RNG com a mesma semente.
	# atualiza_perambular sorteia primeiro o tempo do timer (randf_range(0.5, 4)), depois x e y.
	# f855 T5: os limites legados deslocados pela diferenca entre o centro vigente e o legado (80, 45 no quadro 480x270).
	var desloc: Vector2 = GeometriaRingue.centro() - GeometriaRingue.CENTRO_LEGADO
	seed(SEMENTE)
	randf_range(0.5, 4.0)
	var ex: float = randf_range(92.0 + desloc.x, 225.0 + desloc.x)
	var ey: float = randf_range(50.0 + desloc.y, 125.0 + desloc.y)
	seed(SEMENTE)
	inimigo.set_dentro_area_controle(false)
	# Vector2 e float32: compara com tolerancia de 0.001 (o esperado e float64 do RNG).
	assert_almost_eq(inimigo.destino_perambular.x, ex, 0.001, "x do destino segue a 1a chamada randf_range(92, 225) + deslocamento")
	assert_almost_eq(inimigo.destino_perambular.y, ey, 0.001, "y do destino segue a 2a chamada randf_range(50, 125) + deslocamento")
	for _i in range(20):
		inimigo.atualiza_perambular()
		var d: Vector2 = inimigo.destino_perambular
		assert_between(d.x, 92.0 + desloc.x, 225.0 + desloc.x, "x do perambular dentro do centro do ringue")
		assert_between(d.y, 50.0 + desloc.y, 125.0 + desloc.y, "y do perambular dentro do centro do ringue")
