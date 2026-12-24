extends GutTest
## Inimigo usa GaloVisual. O corpo segue no plano (fisica e colisao); o visual e top_level, sem scale e sem rotacao. Sem
## GPU (GUT headless) o quadro nao e montado; o mapa estado->clipe e o tempo do golpe usam um quadro espiao injetado.

const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const CENA_JOGADOR: String = "res://jogador/Jogador.tscn"
const PASTA_GALOS: String = "res://dados/galos/"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const DELTA: float = 1.0 / 60.0
const PASSO_FINO: float = 0.01
const TOL: float = 0.001
const IA_SEED: int = 42

## Sorteio da raca (C283): racas sorteadas por `get_galo_aleatorio_normal` com seed 1234, 8 chamadas seguidas.
const RACA_SEED: int = 1234


class EspiaoModelo extends Modelo3D:
	var duracoes: Dictionary = {}

	func duracao(clipe: String) -> float:
		return float(duracoes.get(clipe, 0.0))


class EspiaoQuadro extends QuadroLinhas:
	var clipes: Array[String] = []
	var tempos: Array[float] = []
	var giros: Array[float] = []

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func tocar(clipe: String, tempo: float) -> bool:
		clipes.append(clipe)
		tempos.append(tempo)
		return true


var _sem_visual: bool = false


func before_each() -> void:
	Global.set_galo_selecionado(load(GALO_RHODE) as Galo)
	Global.set_galo_inimigo(load(GALO_PLYMOUTH) as Galo)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	_sem_visual = Lutador.sem_visual


func after_each() -> void:
	Lutador.sem_visual = _sem_visual
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	Global.set_tipo_luta_iniciado(null)
	randomize()
	# Dois quadros antes do autofree liberar o visual montado (ver `_com_espiao`).
	await wait_process_frames(2)


## Distancia angular (graus) entre `obtido` (reduzido a 0..360) e `esperado`, sem o salto do corte 0/360.
func _dif_mod360(obtido: float, esperado: float) -> float:
	return absf(wrapf(fposmod(obtido, 360.0) - esperado, -180.0, 180.0))


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


func _inimigo() -> Inimigo:
	var e: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	e.set_physics_process(false)
	e.fisica_manual = true
	return e


func _com_espiao(e: Inimigo, duracoes: Dictionary) -> EspiaoQuadro:
	# Com GPU o _ready montou o quadro real; injetar o espiao o libera. Dois quadros antes, para o renderer ja ter
	# processado o quadro real (liberar no mesmo quadro da montagem imprime `Parameter "material" is null`).
	await wait_process_frames(2)
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.duracoes = duracoes
	espiao.add_child(cor)
	espiao.cor = cor
	e.visual.injetar_quadro(espiao)
	return espiao


func test_C281_colisao_efetiva_igual_ao_head_para_as_doze_racas() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 40, "40 .tres em dados/galos/")
	var posicao: Vector2 = Vector2(57.0, 33.0)
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		Global.set_galo_inimigo(galo)
		var e: Inimigo = _inimigo()
		e.global_position = posicao
		var t: float = galo.get_tamanho()
		# Calculo antigo: a colisao e a forma local do .tscn vezes o tamanho da raca, ao redor da posicao do corpo.
		var corpo: CollisionShape2D = e.get_node("Corpo") as CollisionShape2D
		var limite: CollisionShape2D = e.get_node("AreaLimite/Shape") as CollisionShape2D
		assert_almost_eq(corpo.global_transform.get_scale().x, t, TOL, "%s: escala x efetiva do Corpo = tamanho" % caminho)
		assert_almost_eq(corpo.global_transform.get_scale().y, t, TOL, "%s: escala y efetiva do Corpo = tamanho" % caminho)
		assert_almost_eq(corpo.global_position.x, posicao.x, TOL, "%s: Corpo na posicao do plano" % caminho)
		assert_almost_eq(limite.global_position.x, posicao.x - 6.0 * t, TOL, "%s: AreaLimite a -6 * tamanho do corpo" % caminho)
		assert_almost_eq(limite.global_transform.get_scale().x, t, TOL, "%s: escala efetiva da AreaLimite = tamanho" % caminho)
		assert_almost_eq(corpo.global_transform.get_rotation(), 1.5708, TOL, "%s: Corpo deitado como no HEAD" % caminho)
		var capsula: CapsuleShape2D = corpo.shape as CapsuleShape2D
		assert_eq(capsula.radius, 7.0, "%s: raio do Corpo no .tscn" % caminho)
		assert_eq(capsula.height, 26.0, "%s: altura do Corpo no .tscn" % caminho)
		assert_eq((limite.shape as CircleShape2D).radius, 7.0, "%s: raio da AreaLimite no .tscn" % caminho)
		# O visual nao herda scale nem rotacao do corpo.
		assert_eq(e.visual.global_transform.get_scale(), Vector2.ONE, "%s: visual sem scale efetivo" % caminho)
		assert_eq(e.visual.scale, Vector2.ONE, "%s: scale do no visual = ONE" % caminho)
		assert_eq(e.visual.sprite.scale, Vector2.ONE, "%s: scale do Sprite2D = ONE" % caminho)
		assert_eq(e.visual.global_transform.get_rotation(), 0.0, "%s: visual sem rotacao efetiva" % caminho)


## Para cada raca de dados/galos/: instancia o Inimigo e confere o scale do no `caminho_no` ("" = a raiz); `tamanho` = true
## espera Vector2(tamanho, tamanho), false espera Vector2.ONE.
func _confere_scale_nas_doze_racas(caminho_no: String, com_tamanho: bool, rotulo: String) -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 40, "40 .tres em dados/galos/")
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		Global.set_galo_inimigo(galo)
		var e: Inimigo = _inimigo()
		var alvo: Node2D = e if caminho_no == "" else e.get_node(caminho_no) as Node2D
		var esperado: Vector2 = Vector2(galo.get_tamanho(), galo.get_tamanho()) if com_tamanho else Vector2.ONE
		assert_eq(alvo.scale, esperado, "%s: %s" % [caminho, rotulo])


func test_C411_inimigo_scale_da_raiz_e_one_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("", false, "Inimigo.scale = ONE")


func test_C412_corpo_scale_igual_ao_tamanho_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("Corpo", true, "Corpo.scale = tamanho")


func test_C413_nenhuma_raca_tem_area_de_colisao_de_golpe() -> void:
	for caminho: String in _tres_do_disco():
		Global.set_galo_inimigo(load(caminho) as Galo)
		assert_null(_inimigo().get_node_or_null("AreaColisao"), "%s: o golpe e resolvido por distancia e cone" % caminho)


func test_C414_area_limite_scale_igual_ao_tamanho_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("AreaLimite", true, "AreaLimite.scale = tamanho")


func test_C281_visual_nao_gira_com_o_corpo_e_fica_na_posicao_projetada() -> void:
	var e: Inimigo = _inimigo()
	e.global_position = Vector2(200.0, 40.0)
	e.rotation = 1.0
	e._sincronizar_visual(DELTA)
	assert_eq(e.visual.global_transform.get_rotation(), 0.0, "corpo girado e visual parado")
	assert_eq(e.visual.sprite.rotation, 0.0, "Sprite2D sem rotacao")
	assert_eq(e.global_position, Vector2(200.0, 40.0), "corpo continua no plano (nao vai para a tela)")
	# A projecao do chao gira em torno do centro vigente do ringue (GeometriaRingue)
	var ponto: Vector2 = GeometriaRingue.plano_para_tela(e.global_position)
	var apoio: Vector2 = e.visual.apoio()
	assert_eq(e.visual.sprite.position, (ponto - apoio).round(), "Sprite2D na posicao projetada, arredondado")
	assert_eq(e.visual.z_index, roundi(ponto.y), "profundidade = y projetado")


## [estado, golpe carregado, clipe esperado]
func _mapa() -> Array:
	return [
		[Lutador.Estado.LIVRE, false, "idle"],
		[Lutador.Estado.PREPARANDO, false, "attack"],
		[Lutador.Estado.ATIVO, false, "attack"],
		[Lutador.Estado.RECUPERANDO, false, "attack"],
		[Lutador.Estado.CARREGANDO, false, "charge"],
		[Lutador.Estado.PREPARANDO, true, "heavy"],
		[Lutador.Estado.ATIVO, true, "heavy"],
		[Lutador.Estado.ESQUIVANDO, false, "dodge"],
		[Lutador.Estado.ATORDOADO, false, "hurt"],
	]


func test_C282_mapa_estado_clipe_do_inimigo() -> void:
	var e: Inimigo = _inimigo()
	for linha: Array in _mapa():
		e.estado = linha[0]
		e._pesado = linha[1]
		assert_eq(e.clipe_do_estado(), linha[2], "estado %s (pesado %s)" % [str(linha[0]), str(linha[1])])
	e.estado = Lutador.Estado.LIVRE
	e.velocidade = Vector2(60.0, 0.0)
	assert_eq(e.clipe_do_estado(), "walk", "LIVRE andando = walk")


func test_C282_o_visual_toca_o_clipe_do_estado_em_cada_quadro() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "attack": 0.5, "charge": 0.9, "heavy": 0.6, "dodge": 0.3, "hurt": 0.3})
	for linha: Array in _mapa():
		e.estado = linha[0]
		e._pesado = linha[1]
		e._sincronizar_visual(DELTA)
		assert_eq(e.visual.clipe_atual, linha[2], "estado %s toca o clipe %s" % [str(linha[0]), linha[2]])
		assert_eq(espiao.clipes.back(), linha[2], "estado %s: o quadro recebe o clipe %s" % [str(linha[0]), linha[2]])


func test_C282_clipe_attack_cabe_na_janela_do_golpe() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "attack": 1.0})
	var janela: float = e.janela_do_clipe("attack")
	assert_almost_eq(janela, 0.46, TOL, "janela = preparo + ativo + recuperacao")
	e.estado = Lutador.Estado.ATIVO
	e._sincronizar_visual(0.0)
	e._sincronizar_visual(janela / 2.0)
	assert_almost_eq(espiao.tempos.back(), 0.5, 0.01, "meia janela = meio clipe de 1,0 s")
	e._sincronizar_visual(janela / 2.0)
	assert_almost_eq(espiao.tempos.back(), 0.999, 0.01, "janela inteira = clipe inteiro (ultimo quadro)")
	assert_almost_eq(GaloVisual.escala_tempo_ataque(0.0, janela), 1.0, TOL, "sem duracao do kit (headless) o tempo nao muda")
	assert_almost_eq(GaloVisual.escala_tempo_ataque(janela / 2.0, janela), 0.5, TOL, "clipe de meia janela e esticado")


## Inimigo parado (flag de IA) com o golpe comecado por comando. Devolve [inimigo].
func _inimigo_golpeando() -> Inimigo:
	var e: Inimigo = _inimigo()
	var cmd: Comando = Comando.new()
	cmd.atacar = true
	e.passo(cmd, PASSO_FINO)
	return e


func _passos_ate_livre(e: Inimigo) -> int:
	var passos: int = 0
	while e.estado != Lutador.Estado.LIVRE and passos < 200:
		e.passo(Comando.new(), PASSO_FINO)
		passos += 1
	return passos


func test_C282_golpe_termina_ao_fim_da_janela() -> void:
	var e: Inimigo = _inimigo_golpeando()
	watch_signals(e)
	var janela: float = e.janela_do_clipe("attack")
	var decorrido: float = _passos_ate_livre(e) * PASSO_FINO
	assert_between(decorrido, janela - TOL, janela + 3.0 * PASSO_FINO, "o golpe dura a janela (%s s)" % decorrido)
	assert_signal_emit_count(e, "ataque_acabou", 1, "termina uma vez")


func test_C282_levar_golpe_cancela_o_golpe_sem_aviso_tardio_de_fim() -> void:
	var e: Inimigo = _inimigo_golpeando()
	var j: Jogador = add_child_autofree((load(CENA_JOGADOR) as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	j.global_position = e.global_position + Vector2(40.0, 0.0)
	watch_signals(e)
	e.receber_golpe(j, 1.0, 11.0)
	assert_eq(e.estado, Lutador.Estado.ATORDOADO, "golpe recebido interrompe o preparo")
	seed(77)
	var esperado: int = randi()
	seed(77)
	_passos_ate_livre(e)
	assert_eq(e.estado, Lutador.Estado.LIVRE, "solta do atordoamento")
	assert_signal_emit_count(e, "ataque_acabou", 0, "golpe cancelado nao avisa fim")
	assert_eq(randi(), esperado, "golpe cancelado: nenhum sorteio")


func test_C282_segundo_golpe_tambem_termina() -> void:
	var e: Inimigo = _inimigo()
	watch_signals(e)
	for volta: int in range(2):
		var cmd: Comando = Comando.new()
		cmd.atacar = true
		e.passo(cmd, PASSO_FINO)
		_passos_ate_livre(e)
		assert_signal_emit_count(e, "ataque_acabou", volta + 1, "golpe %d terminou" % (volta + 1))
		e.passo(Comando.new(), PASSO_FINO)
	assert_eq(e.ataques_iniciados, 2, "dois golpes")


func test_C282_yaw_deriva_do_angulo_do_look_at_nos_quatro_lados() -> void:
	# Faixa canonica -180..180 (GaloVisual): os valores 90/0/270/180 comparam por fposmod(., 360).
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(0.0), 90.0), 0.0, TOL, "adversario a direita (E) = 90")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(PI / 2.0), 0.0), 0.0, TOL, "adversario abaixo (S) = 0")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(PI), 270.0), 0.0, TOL, "adversario a esquerda (O) = 270")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(-PI / 2.0), 180.0), 0.0, TOL, "adversario acima (N) = 180")
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "walk": 1.0})
	e.rotation = PI / 2.0
	e._sincronizar_visual(DELTA)
	assert_almost_eq(_dif_mod360(espiao.giros.back(), 0.0), 0.0, TOL, "o yaw do quadro deriva da rotacao do corpo (S = 0)")
	e.rotation = PI
	e._sincronizar_visual(DELTA)
	assert_almost_eq(_dif_mod360(espiao.giros.back(), 270.0), 0.0, TOL, "o yaw do quadro deriva da rotacao do corpo (O = 270)")
	e.rotation = 0.7
	e._sincronizar_visual(DELTA)
	assert_almost_eq(espiao.giros.back(), GaloVisual.yaw_do_angulo(0.7), TOL, "Inimigo usa a mesma conta do GaloVisual (sem copia propria)")


func test_C407_inimigo_devolve_o_yaw_do_galo_visual_nos_4_lados_e_8_intermediarios() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "walk": 1.0})
	# angulo do plano (graus, 0 = +x) -> yaw pela conta 90 - graus, comparado mod 360
	var tabela: Array = [
		[0.0, 90.0], [90.0, 0.0], [180.0, 270.0], [-90.0, 180.0],
		[30.0, 60.0], [60.0, 30.0], [120.0, 330.0], [150.0, 300.0],
		[-30.0, 120.0], [-60.0, 150.0], [-120.0, 210.0], [-150.0, 240.0],
	]
	for linha: Array in tabela:
		e.rotation = deg_to_rad(float(linha[0]))
		e._sincronizar_visual(DELTA)
		var yaw: float = espiao.giros.back()
		assert_almost_eq(_dif_mod360(yaw, float(linha[1])), 0.0, 0.01, "angulo %s: yaw = %s mod 360 (obtido %s)" % [str(linha[0]), str(linha[1]), str(yaw)])
		assert_almost_eq(_dif_mod360(yaw, GaloVisual.yaw_do_angulo(e.rotation)), 0.0, TOL, "angulo %s: mesmo yaw do GaloVisual" % str(linha[0]))


## Roda 240 ticks da IA (seed dada) contra um jogador parado: [posicao, estado, golpes] a cada 20 ticks.
func _roda_ia(com_visual: bool) -> Array:
	Lutador.sem_visual = not com_visual
	seed(IA_SEED)
	var e: Inimigo = _inimigo()
	var j: Jogador = add_child_autofree((load(CENA_JOGADOR) as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	j.terminou = true
	j.oponente = e
	e.oponente = j
	j.global_position = Vector2(280.0, 133.0)
	e.global_position = Vector2(200.0, 133.0)
	assert_eq(e.visual != null, com_visual, "fixture: visual %s" % ("ligado" if com_visual else "desligado"))
	var registro: Array = []
	for i: int in range(240):
		e._physics_process(DELTA)
		if i % 20 == 19:
			registro.append([e.global_position, e.estado, e.ataques_iniciados])
	if com_visual:
		var ponto: Vector2 = GeometriaRingue.plano_para_tela(e.global_position)
		assert_eq(e.visual.sprite.position, (ponto - e.visual.apoio()).round(), "visual acompanhou o corpo ate o fim")
	return registro


func test_C280_ia_com_seed_anda_e_golpeia_igual_com_o_visual_ligado_ou_nao() -> void:
	var com: Array = _roda_ia(true)
	var sem: Array = _roda_ia(false)
	assert_eq(com.size(), 12, "12 checkpoints")
	assert_eq(com, sem, "o visual nao muda a luta")
	assert_ne((com.front() as Array)[0], (com.back() as Array)[0], "fixture: a IA se moveu")


func test_C283_inimigo_sorteia_a_raca_e_so_mais_a_seed_da_ia() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	seed(RACA_SEED)
	var seguidas: Array[String] = []
	for i: int in range(8):
		seguidas.append(GaloManager.get_galo_aleatorio_normal().get_raca())
	# O catalogo ganhou racas normais no M1: a lista literal de antes deixou de valer. Agora: toda raca sorteada e normal
	# e a sequencia com a mesma seed e a mesma do sorteio direto (o literal fica para a regra de tamanho do catalogo).
	for raca: String in seguidas:
		assert_true(GaloManager.get_galo_por_raca(raca) != null and not GaloManager.get_galo_por_raca(raca).is_especial(), "sorteio com seed %d devolveu normal: %s" % [RACA_SEED, raca])
	seed(RACA_SEED)
	var direto: Array[String] = []
	for i: int in range(8):
		direto.append(GaloManager.get_galo_aleatorio_normal().get_raca())
		randi()
	var depois_direto: int = randi()
	# Sem galo definido pela luta (`Global.get_galo_inimigo() == null`), o Inimigo sorteia a raca sozinho; o before_each
	# deixa o Plymouth definido, que faria todo Inimigo devolver o mesmo galo sem consumir o sorteio.
	Global.set_galo_inimigo(null)
	seed(RACA_SEED)
	var pelo_inimigo: Array[String] = []
	for i: int in range(8):
		pelo_inimigo.append(_inimigo().dados_galo.get_raca())
	var depois_inimigo: int = randi()
	assert_eq(pelo_inimigo, direto, "cada Inimigo consome a raca e depois um randi (a seed da IA)")
	assert_eq(depois_inimigo, depois_direto, "o visual nao consome RNG: proximo randi() igual")
