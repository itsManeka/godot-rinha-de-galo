extends GutTest

# Troca REAL de cena na saida da luta (f856 T2): o Ringue e a `current_scene` (filho do root), o fim da luta chama
# `change_scene_to_file` de verdade e, depois dos frames da troca, nenhum Ringue nem `MundoLuta` pode sobrar vivo na arvore.
# O runner do GUT nunca e a `current_scene`, entao nunca e liberado; o `after_each` libera a cena destino e devolve a posse.

const CENA_RINGUE := "res://Ringue.tscn"
const CENA_DESTINO := "res://test/fixtures/cena_destino_vazia.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const NOME_RAIZ_MUNDO := "MundoLuta"
const FRAMES_TROCA: int = 4

var _cena_original: Node = null
var _forcada_original: int = -1
var _tipo_luta: Variant = null
var _resultado_anterior: Variant = null
var _aposta_anterior: float = 0.0
var _campeao_anterior: int = -1
var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null


func before_all() -> void:
	_cena_original = get_tree().current_scene
	_forcada_original = MundoSubViewport.forcada


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_resultado_anterior = Global.get_resultado_luta()
	_aposta_anterior = Global.get_valor_aposta()
	_campeao_anterior = Global.campeao
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	await _limpar()
	Global.set_dados_luta(_resultado_anterior, _aposta_anterior)
	Global.set_tipo_luta_iniciado(_tipo_luta)
	Global.campeao = _campeao_anterior
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	ControlesToque.esquecer_toque_real()


## Libera o que a luta deixou (cena destino, raizes de mundo, Ringue solto no root) e devolve a posse e a variante forcada.
func _limpar() -> void:
	get_tree().paused = false
	var cena: Node = get_tree().current_scene
	get_tree().current_scene = null
	if cena != null and is_instance_valid(cena) and cena != _cena_original:
		cena.queue_free()
	for raiz: Node in _raizes_de_mundo():
		raiz.queue_free()
	for ringue: Ringue in _ringues_vivos():
		if ringue.get_parent() == get_tree().root:
			ringue.queue_free()
	await wait_physics_frames(2)
	get_tree().current_scene = _cena_original
	MundoSubViewport.forcada = _forcada_original
	GameState.ringue = null


## Libera a cena destino da luta anterior (o jogador volta ao jogo): a proxima luta nasce com `current_scene` vazia.
func _liberar_destino() -> void:
	var destino: Node = get_tree().current_scene
	get_tree().current_scene = null
	if destino != null and is_instance_valid(destino) and destino != _cena_original:
		destino.queue_free()
	await wait_physics_frames(2)


## Todo Ringue na arvore (inclusive dentro de SubViewport e com `queue_free` pendente: so some no frame que processa).
func _ringues_vivos() -> Array[Ringue]:
	var achados: Array[Ringue] = []
	_varrer_ringues(get_tree().root, achados)
	return achados


func _varrer_ringues(no: Node, achados: Array[Ringue]) -> void:
	if no is Ringue:
		achados.append(no as Ringue)
	for filho: Node in no.get_children():
		_varrer_ringues(filho, achados)


## Raizes de mundo filhas do root: o `MundoLuta` e qualquer no renomeado pelo conflito de nome que carregue o container do mundo.
func _raizes_de_mundo() -> Array[Node]:
	var raizes: Array[Node] = []
	for filho: Node in get_tree().root.get_children():
		if filho.name == NOME_RAIZ_MUNDO or filho.get_node_or_null(MundoSubViewport.NOME_CONTAINER) != null:
			raizes.append(filho)
	return raizes


## Luta nascida como no fluxo real: Ringue filho do root, `current_scene`, mundo montado; timers e IA parados (a saida e do teste).
func _iniciar_luta(variante: MundoSubViewport.Variante, com_cena_fixture: bool = true) -> WeakRef:
	MundoSubViewport.forcada = variante
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	if com_cena_fixture:
		ringue.trocar_cena = func(_destino: String) -> void: get_tree().change_scene_to_file(CENA_DESTINO)
	get_tree().root.add_child(ringue)
	get_tree().current_scene = ringue
	await wait_physics_frames(3)
	ringue.timer_aposta.stop()
	ringue.timer_empate.stop()
	ringue.timer_terminou.stop()
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	ringue.inimigo.set_process(false)
	ringue.inimigo.timer_atacar.stop()
	ringue.inimigo.timer_troca_estado.stop()
	ringue.inimigo.timer_perambular.stop()
	return weakref(ringue)


## Saida da luta: pelo fim (`_on_TimerTerminou_timeout`) ou pelo botao Inicio da pausa (`ir_para_inicio`).
func _sair(ref: WeakRef, pelo_timer: bool) -> void:
	var ringue: Ringue = ref.get_ref() as Ringue
	assert_not_null(ringue, "a luta existe antes de sair")
	if ringue == null:
		return
	if pelo_timer:
		ringue.resultado_luta = Global.resultado.PERDEU
		ringue._on_TimerTerminou_timeout()
	else:
		ringue.ir_para_inicio()


func _afirmar_limpo(rotulo: String, ref: WeakRef, destino: String) -> void:
	assert_null(ref.get_ref(), "%s o Ringue foi liberado (weakref invalido)" % rotulo)
	assert_eq(_ringues_vivos().size(), 0, "%s nenhum Ringue vivo na arvore" % rotulo)
	assert_eq(_raizes_de_mundo().size(), 0, "%s nenhuma raiz de mundo no root" % rotulo)
	assert_null(get_tree().root.get_node_or_null(NOME_RAIZ_MUNDO), "%s /root/MundoLuta ausente" % rotulo)
	var cena: Node = get_tree().current_scene
	assert_not_null(cena, "%s ha uma cena atual depois da troca" % rotulo)
	var caminho: String = cena.scene_file_path if cena != null else ""
	assert_eq(caminho, destino, "%s current_scene e o destino" % rotulo)


## Duas lutas seguidas na variante: a 1a sai pelo fim, a 2a (depois de liberar o destino) pelo Inicio.
func _duas_lutas(variante: MundoSubViewport.Variante, rotulo: String) -> void:
	var primeira: WeakRef = await _iniciar_luta(variante)
	_sair(primeira, true)
	await wait_physics_frames(FRAMES_TROCA)
	_afirmar_limpo("%s luta 1 (fim)" % rotulo, primeira, CENA_DESTINO)
	await _liberar_destino()
	var segunda: WeakRef = await _iniciar_luta(variante)
	_sair(segunda, false)
	await wait_physics_frames(FRAMES_TROCA)
	_afirmar_limpo("%s luta 2 (inicio)" % rotulo, segunda, CENA_DESTINO)


func test_C2306_mundo_A_luta_1_saindo_pelo_timer_nao_deixa_ringue_nem_mundo_luta() -> void:
	var ref: WeakRef = await _iniciar_luta(MundoSubViewport.Variante.A)
	assert_eq(get_tree().current_scene.name, NOME_RAIZ_MUNDO, "C2306 na luta em mundo A a posse e do MundoLuta")
	_sair(ref, true)
	await wait_physics_frames(FRAMES_TROCA)
	_afirmar_limpo("C2306", ref, CENA_DESTINO)


func test_C2307_mundo_A_luta_2_saindo_por_ir_para_inicio_nao_acumula_ringues() -> void:
	await _duas_lutas(MundoSubViewport.Variante.A, "C2307 mundo A")


func test_C2308_mundo_B_duas_lutas_e_duas_saidas_sem_ringue_nem_mundo_luta() -> void:
	await _duas_lutas(MundoSubViewport.Variante.B, "C2308 mundo B")


func test_C2309_mundo_off_duas_lutas_e_duas_saidas_sem_ringue() -> void:
	await _duas_lutas(MundoSubViewport.Variante.OFF, "C2309 mundo off")


func test_C2310_destino_rei_dos_galos_com_troca_real_libera_a_luta_e_avanca_o_campeao() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.campeao = 0
	var ref: WeakRef = await _iniciar_luta(MundoSubViewport.Variante.A, false)
	var ringue: Ringue = ref.get_ref() as Ringue
	assert_true(ringue.is_rei_dos_galos, "C2310 a luta e do Rei dos Galos")
	ringue.resultado_luta = Global.resultado.GANHOU
	# Sem seam: o `trocar_cena` padrao do Ringue chama `change_scene_to_file` com o caminho de `prepara_destino()`
	ringue._on_TimerTerminou_timeout()
	await wait_physics_frames(FRAMES_TROCA)
	_afirmar_limpo("C2310", ref, CENA_REI)
	assert_eq(Global.get_campeao(), 1, "C2310 o campeao avancou de 0 para 1 como prepara_destino manda")


func test_C2312_ringue_com_queue_free_pendente_conta_como_vivo_ate_o_frame_da_troca() -> void:
	var ref: WeakRef = await _iniciar_luta(MundoSubViewport.Variante.A)
	var raiz: Node = (ref.get_ref() as Ringue).mundo.raiz
	_sair(ref, true)
	# A troca tira a cena atual do root na hora, mas a liberacao so acontece no fim do frame: antes dele o Ringue segue vivo
	# (weakref valido, `queue_free` pendente na raiz do mundo); so depois dos frames e que nao sobra nada
	assert_not_null(ref.get_ref(), "C2312 antes do frame da troca o weakref ainda aponta o Ringue (liberacao pendente)")
	assert_true(raiz.is_queued_for_deletion(), "C2312 a raiz do mundo esta na fila de liberacao")
	await wait_physics_frames(FRAMES_TROCA)
	assert_null(ref.get_ref(), "C2312 depois dos frames o weakref e invalido")
	assert_eq(_ringues_vivos().size(), 0, "C2312 depois dos frames a varredura conta 0")
	_afirmar_limpo("C2312", ref, CENA_DESTINO)


# Fica por ultimo: o isolamento vale para o caso que acabou de rodar e para os anteriores (o `after_each` deles ja devolveu tudo)
func test_C2311_isolamento_devolve_current_scene_e_variante_forcada_e_nao_libera_o_runner() -> void:
	assert_eq(get_tree().current_scene, _cena_original, "C2311 current_scene e a original no inicio do caso")
	assert_eq(MundoSubViewport.forcada, _forcada_original, "C2311 variante forcada e a original no inicio do caso")
	assert_eq(_raizes_de_mundo().size(), 0, "C2311 nenhum MundoLuta herdado dos casos anteriores")
	assert_eq(_ringues_vivos().size(), 0, "C2311 nenhum Ringue herdado dos casos anteriores")
	var ref: WeakRef = await _iniciar_luta(MundoSubViewport.Variante.A)
	_sair(ref, true)
	await wait_physics_frames(FRAMES_TROCA)
	await _limpar()
	assert_eq(get_tree().current_scene, _cena_original, "C2311 depois da limpeza current_scene volta a original")
	assert_eq(MundoSubViewport.forcada, _forcada_original, "C2311 depois da limpeza a variante forcada volta a original")
	assert_eq(_raizes_de_mundo().size(), 0, "C2311 depois da limpeza nenhum MundoLuta no root")
	assert_true(is_inside_tree(), "C2311 o runner do GUT segue na arvore (nunca e liberado)")
