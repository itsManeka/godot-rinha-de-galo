extends GutTest

# Apresentacao do Canto (so visual): cada efeito nasce no sinal certo e some quando deve (laco do rasante e do espelho,
# pronto com a Garra cheia), e as funcoes puras de `ApresentacaoCanto` (orientacao, cor, ponto do corpo) batem com a regra.

const FX_CANTO: Array[String] = [
	ApresentacaoCanto.FX_RASANTE, ApresentacaoCanto.FX_PISAO, ApresentacaoCanto.FX_RAJADA,
	ApresentacaoCanto.FX_ESPELHO, ApresentacaoCanto.FX_DEVOLVE, ApresentacaoCanto.FX_PRONTO,
]

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador() -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	return l


## Efeitos ligados aos dois galos, sem `_process` (o teste chama `atualizar` a mao); o visual liga so depois do `ligar`.
func _efeitos(j: Lutador, a: Lutador) -> EfeitosDaLuta:
	var efeitos: EfeitosDaLuta = add_child_autofree(EfeitosDaLuta.new()) as EfeitosDaLuta
	efeitos.set_process(false)
	efeitos.ligar(j, a)
	Lutador.sem_visual = false
	return efeitos


func _quantos(efeitos: EfeitosDaLuta, nome: String) -> int:
	var total: int = 0
	for filho: Node in efeitos.get_children():
		if (filho as EfeitoLuta).texture.resource_path.get_file().get_basename() == nome:
			total += 1
	return total


func _do_nome(efeitos: EfeitosDaLuta, nome: String) -> EfeitoLuta:
	for filho: Node in efeitos.get_children():
		if (filho as EfeitoLuta).texture.resource_path.get_file().get_basename() == nome:
			return filho as EfeitoLuta
	return null


func test_todos_os_efeitos_do_canto_estao_no_manifesto_da_esteira() -> void:
	for nome: String in FX_CANTO:
		assert_false(
			ManifestoArte.peca(ManifestoArte.EFEITOS, nome + ".png").is_empty(), "%s listado no manifesto" % nome
		)


func test_pisao_solta_o_efeito_nos_pes_no_sinal_de_pisao() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_PISAO), 0, "sem pisao antes do sinal")
	j.canto_pisou.emit()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_PISAO), 1, "um pisao no sinal")
	assert_eq(_do_nome(efeitos, ApresentacaoCanto.FX_PISAO).position, efeitos._pe(j), "nos pes do galo")


func test_cada_bicada_da_rajada_solta_um_efeito() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	for i: int in 3:
		j.canto_bicou.emit(i + 1)
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_RAJADA), 3, "uma bicada por sinal (3)")


func test_devolucao_do_espelho_solta_no_corpo_de_quem_levou_o_golpe() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, a)
	j.canto_devolveu.emit(a)
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_DEVOLVE), 1, "uma devolucao")
	var esperado: Vector2 = ApresentacaoCanto.ponto_do_corpo(efeitos._pe(a), a.tamanho).round()
	assert_eq(_do_nome(efeitos, ApresentacaoCanto.FX_DEVOLVE).position, esperado, "no corpo de quem levou o golpe")


func test_rasante_laco_nasce_na_execucao_nao_repete_e_some_ao_sair() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_RASANTE), 0, "parado: nenhum rasante")
	j.estado = Lutador.Estado.CANTANDO
	j.canto_id = Canto.RASANTE
	j._execucao_iniciada = true
	efeitos.atualizar()
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_RASANTE), 1, "um laco de rasante, sem repetir")
	j.estado = Lutador.Estado.LIVRE
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_RASANTE), 0, "some quando o Canto termina")


func test_rasante_durante_o_grito_congelado_ainda_nao_aparece() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.estado = Lutador.Estado.CANTANDO
	j.canto_id = Canto.RASANTE
	j._execucao_iniciada = false
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_RASANTE), 0, "a execucao so comeca depois do grito")


func test_rasante_gira_e_espelha_pela_direcao_do_movimento() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.estado = Lutador.Estado.CANTANDO
	j.canto_id = Canto.RASANTE
	j._execucao_iniciada = true
	j.velocidade = Vector2(-300.0, 0.0)
	efeitos.atualizar()
	var laco: EfeitoLuta = _do_nome(efeitos, ApresentacaoCanto.FX_RASANTE)
	assert_true(laco.flip_h, "indo para a esquerda, espelhado")
	assert_almost_eq(laco.rotation, 0.0, 0.0001, "sem giro na horizontal")


func test_espelho_laco_dura_a_postura_e_some_ao_devolver() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.estado = Lutador.Estado.CANTANDO
	j.canto_id = Canto.ESPELHO
	j._execucao_iniciada = true
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_ESPELHO), 1, "laco do espelho na postura")
	j.estado = Lutador.Estado.RECUPERANDO
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_ESPELHO), 0, "some ao devolver (sai da postura)")


func test_pronto_marca_o_galo_so_com_garra_cheia_e_some_ao_cantar() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_PRONTO), 0, "sem Garra (Conexao 1): nada")
	j.aplicar_conexao(4, true, true)
	j.garra = Canto.GARRA_MAXIMA
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_PRONTO), 1, "Garra cheia: o pronto aparece")
	j.canto_usado = true
	efeitos.atualizar()
	assert_eq(_quantos(efeitos, ApresentacaoCanto.FX_PRONTO), 0, "cantou: o pronto some")


func test_orientacao_da_direita_nao_espelha_nem_gira() -> void:
	var giro: Dictionary = ApresentacaoCanto.orientacao(Vector2.RIGHT)
	assert_false(bool(giro["espelhado"]), "para a direita, sem espelho")
	assert_almost_eq(float(giro["rotacao"]), 0.0, 0.0001, "sem giro")


func test_orientacao_para_a_esquerda_espelha_e_mantem_a_direcao() -> void:
	var direcao: Vector2 = Vector2(-1.0, -1.0).normalized()
	var giro: Dictionary = ApresentacaoCanto.orientacao(direcao)
	assert_true(bool(giro["espelhado"]), "para a esquerda, espelhado")
	var aponta: Vector2 = Vector2.LEFT.rotated(float(giro["rotacao"]))
	assert_true(aponta.distance_to(direcao) < 0.001, "o desenho espelhado, girado, aponta para a direcao")


func test_orientacao_para_cima_e_direita_gira_sem_espelhar() -> void:
	var direcao: Vector2 = Vector2(1.0, -1.0).normalized()
	var giro: Dictionary = ApresentacaoCanto.orientacao(direcao)
	assert_false(bool(giro["espelhado"]), "para a direita, sem espelho")
	assert_true(Vector2.RIGHT.rotated(float(giro["rotacao"])).distance_to(direcao) < 0.001, "aponta para a direcao")


func test_orientacao_sem_direcao_fica_como_esta() -> void:
	var giro: Dictionary = ApresentacaoCanto.orientacao(Vector2.ZERO)
	assert_false(bool(giro["espelhado"]), "sem movimento, nada espelhado")
	assert_almost_eq(float(giro["rotacao"]), 0.0, 0.0001, "sem movimento, sem giro")


func test_direcao_do_galo_parado_usa_o_angulo_que_ele_encara() -> void:
	assert_true(ApresentacaoCanto.direcao_do_galo(Vector2.ZERO, PI / 2.0).distance_to(Vector2.DOWN) < 0.001)
	assert_true(ApresentacaoCanto.direcao_do_galo(Vector2(0.0, -50.0), 0.0).distance_to(Vector2.UP) < 0.001)


func test_cor_do_canto_apagada_sem_poder_e_pulsa_de_branco_a_dourado() -> void:
	assert_eq(ApresentacaoCanto.cor_do_canto(false, 0.7), ApresentacaoCanto.COR_APAGADA, "sem poder: apagada")
	assert_eq(ApresentacaoCanto.cor_do_canto(true, 0.0), Color.WHITE, "pode, fase 0: branco")
	assert_eq(ApresentacaoCanto.cor_do_canto(true, 1.0), ApresentacaoCanto.COR_BRILHO, "pode, fase 1: dourado")
	assert_eq(ApresentacaoCanto.cor_do_canto(true, 9.0), ApresentacaoCanto.COR_BRILHO, "fase fora da faixa: prende")


func test_ponto_do_corpo_sobe_18_px_no_galo_de_porte_1_e_escala_com_o_porte() -> void:
	assert_eq(ApresentacaoCanto.ponto_do_corpo(Vector2(100.0, 200.0), 1.0), Vector2(100.0, 182.0), "porte 1")
	assert_eq(ApresentacaoCanto.ponto_do_corpo(Vector2(100.0, 200.0), 2.0), Vector2(100.0, 164.0), "porte 2")
