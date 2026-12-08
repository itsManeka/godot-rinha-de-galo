extends GutTest

# Fim de luta com o galo 3D (f685 T9): quem sai do ringue toca `lose`, o outro `powerup`; empate = os dois `idle`.
# O clipe de fim fica no ultimo quadro durante o `tempo_ko`. O quadro de cada galo e um espiao (nada depende de GPU).

const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
const DELTA: float = 0.1
const DURACAO: float = 1.0
const DURACOES: Dictionary = {"idle": 1.0, "walk": 1.0, "attack": 1.0, "lose": 1.0, "powerup": 1.0}


class EspiaoModelo extends Modelo3D:
	var duracoes: Dictionary = {}

	func duracao(clipe: String) -> float:
		return float(duracoes.get(clipe, 0.0))


class EspiaoQuadro extends QuadroLinhas:
	var clipes: Array[String] = []
	var tempos: Array[float] = []

	func girar(_yaw_graus: float) -> void:
		pass

	func tocar(clipe: String, tempo: float) -> bool:
		clipes.append(clipe)
		tempos.append(tempo)
		return true


var _galo_anterior: Galo = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_tipo_luta_iniciado(null)


func _espiao(visual: GaloVisual) -> EspiaoQuadro:
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.duracoes = DURACOES
	espiao.add_child(cor)
	espiao.cor = cor
	visual.injetar_quadro(espiao)
	return espiao


## Ringue montado com os dois galos sob espiao; o loop da engine dos galos fica parado (o teste chama a mao).
func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	ringue.inimigo.set_process(false)
	ringue.inimigo.timer_atacar.stop()
	ringue.inimigo.timer_troca_estado.stop()
	ringue.inimigo.timer_perambular.stop()
	return ringue


func _quadro_do(ringue: Ringue, jogador: bool) -> EspiaoQuadro:
	var visual: GaloVisual = ringue.jogador.visual if jogador else ringue.inimigo.visual
	return _espiao(visual)


## Um quadro de jogo depois do fim: o jogador avanca na fisica, o inimigo no _process.
func _avancar(ringue: Ringue, dt: float) -> void:
	ringue.jogador._physics_process(dt)
	ringue.inimigo._process(dt)


func test_C291_jogador_fora_do_ringue_perde_e_o_inimigo_comemora() -> void:
	var ringue: Ringue = _ringue()
	var qj: EspiaoQuadro = _quadro_do(ringue, true)
	var qi: EspiaoQuadro = _quadro_do(ringue, false)
	ringue._on_saiu_do_ringue(ringue.jogador.area_colisao)
	_avancar(ringue, DELTA)
	assert_eq(ringue.resultado_luta, Global.resultado.PERDEU, "jogador fora = PERDEU")
	assert_eq(qj.clipes.back(), "lose", "jogador fora toca lose")
	assert_eq(qi.clipes.back(), "powerup", "inimigo toca powerup")
	assert_eq(ringue.jogador.visual.clipe_atual, "lose", "visual do jogador em lose")
	assert_eq(ringue.inimigo.visual.clipe_atual, "powerup", "visual do inimigo em powerup")


func test_C291_inimigo_fora_do_ringue_perde_e_o_jogador_comemora() -> void:
	var ringue: Ringue = _ringue()
	var qj: EspiaoQuadro = _quadro_do(ringue, true)
	var qi: EspiaoQuadro = _quadro_do(ringue, false)
	ringue._on_saiu_do_ringue(ringue.inimigo.get_node("AreaColisao") as Area2D)
	_avancar(ringue, DELTA)
	assert_eq(ringue.resultado_luta, Global.resultado.GANHOU, "inimigo fora = GANHOU")
	assert_eq(qj.clipes.back(), "powerup", "jogador toca powerup")
	assert_eq(qi.clipes.back(), "lose", "inimigo fora toca lose")


func test_C424_decisor_semderrota_debug_com_valor_vazio_ou_1_liga() -> void:
	assert_true(Ringue.sem_derrota_por_flag(true, ""), "C424: debug + valor vazio liga")
	assert_true(Ringue.sem_derrota_por_flag(true, "1"), "C424: debug + 1 liga")


func test_C425_decisor_semderrota_debug_sem_flag_desliga() -> void:
	assert_false(Ringue.sem_derrota_por_flag(true, null), "C425: debug + null desliga")


func test_C426_decisor_semderrota_release_com_flag_desliga() -> void:
	assert_false(Ringue.sem_derrota_por_flag(false, "1"), "C426: release + 1 desliga")
	assert_false(Ringue.sem_derrota_por_flag(false, ""), "C426: release + vazio desliga")


func test_C427_semderrota_saida_do_jogador_nao_termina_a_luta() -> void:
	var ringue: Ringue = _ringue()
	ringue.sem_derrota = true
	ringue._on_saiu_do_ringue(ringue.jogador.area_colisao)
	assert_false(ringue.terminou, "C427: com a flag a saida do jogador nao termina a luta")
	assert_null(ringue.resultado_luta, "C427: com a flag resultado_luta segue null")


func test_C428_sem_a_flag_saida_do_jogador_da_perdeu() -> void:
	var ringue: Ringue = _ringue()
	assert_false(ringue.sem_derrota, "C428: sem flag no debug do teste")
	ringue._on_saiu_do_ringue(ringue.jogador.area_colisao)
	assert_true(ringue.terminou, "C428: sem a flag a luta termina")
	assert_eq(ringue.resultado_luta, Global.resultado.PERDEU, "C428: sem a flag o jogador fora = PERDEU")


func test_C429_semderrota_saida_do_inimigo_ainda_da_ganhou() -> void:
	var ringue: Ringue = _ringue()
	ringue.sem_derrota = true
	ringue._on_saiu_do_ringue(ringue.inimigo.get_node("AreaColisao") as Area2D)
	assert_true(ringue.terminou, "C429: a saida do inimigo termina a luta mesmo com a flag")
	assert_eq(ringue.resultado_luta, Global.resultado.GANHOU, "C429: inimigo fora com a flag = GANHOU")


func test_C292_tempo_esgotado_empata_com_os_dois_em_idle_e_destino_inalterado() -> void:
	var ringue: Ringue = _ringue()
	var qj: EspiaoQuadro = _quadro_do(ringue, true)
	var qi: EspiaoQuadro = _quadro_do(ringue, false)
	ringue.inimigo.estado = Inimigo.BUSCAR
	ringue.tempo = 1
	ringue._on_timeout()
	_avancar(ringue, DELTA)
	assert_true(ringue.terminou, "tempo esgotado termina a luta")
	assert_eq(ringue.resultado_luta, Global.resultado.EMPATE, "resultado = EMPATE")
	assert_eq(qj.clipes.back(), "idle", "jogador em idle no empate")
	assert_eq(qi.clipes.back(), "idle", "inimigo em idle no empate (nao walk do BUSCAR)")
	assert_eq(ringue.prepara_destino(), CENA_RESULTADO, "destino da rinha inalterado")


func test_C293_clipe_de_fim_fica_no_ultimo_quadro_durante_o_tempo_ko() -> void:
	var ringue: Ringue = _ringue()
	var qj: EspiaoQuadro = _quadro_do(ringue, true)
	var qi: EspiaoQuadro = _quadro_do(ringue, false)
	ringue.inimigo.estado = Inimigo.BUSCAR
	ringue._on_saiu_do_ringue(ringue.jogador.area_colisao)
	for i: int in range(15):
		_avancar(ringue, DELTA)
	var ultimo: float = DURACAO - 0.001
	assert_almost_eq(qj.tempos.back(), ultimo, 0.0005, "lose segura o ultimo quadro")
	assert_almost_eq(qi.tempos.back(), ultimo, 0.0005, "powerup segura o ultimo quadro")
	assert_eq(qj.clipes.count("lose"), qj.clipes.size(), "jogador so toca lose (nao volta a idle)")
	assert_eq(qi.clipes.count("powerup"), qi.clipes.size(), "inimigo so toca powerup (BUSCAR nao sobrescreve)")
	for k: int in range(1, qj.tempos.size()):
		assert_true(qj.tempos[k] >= qj.tempos[k - 1], "lose do jogador nao reinicia (quadro %d)" % k)
	for k: int in range(1, qi.tempos.size()):
		assert_true(qi.tempos[k] >= qi.tempos[k - 1], "powerup do inimigo nao reinicia (quadro %d)" % k)
	assert_gt(qj.tempos.size(), 1, "o visual do jogador seguiu avancando depois de terminou")
