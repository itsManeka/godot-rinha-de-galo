extends GutTest

# Posse da cena na troca (f856 T1): o Ringue que era a `current_scene` e reparentado para o mundo em SubViewport; a posse passa
# para a raiz da montagem (MundoLuta), senao a troca de cena nao libera a luta. O fim da luta troca de cena pelo seam `trocar_cena`.

const CENA_RINGUE := "res://Ringue.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"

var _cena_anterior: Node = null
var _tipo_luta: Variant = null
var _resultado_anterior: Variant = null
var _aposta_anterior: float = 0.0
var _ringue_criado: Ringue = null
var _pedidos: Array[String] = []


func before_each() -> void:
	_cena_anterior = get_tree().current_scene
	_tipo_luta = Global.tipo_luta_iniciado
	_resultado_anterior = Global.get_resultado_luta()
	_aposta_anterior = Global.get_valor_aposta()
	_ringue_criado = null
	_pedidos.clear()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	get_tree().paused = false
	if _ringue_criado != null and is_instance_valid(_ringue_criado):
		var raiz_montagem: Node = _ringue_criado.mundo.raiz if _ringue_criado.mundo != null else null
		var pai: Node = _ringue_criado.get_parent()
		get_tree().current_scene = null
		if raiz_montagem != null and is_instance_valid(raiz_montagem):
			raiz_montagem.queue_free()
		elif pai != null:
			_ringue_criado.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().current_scene = _cena_anterior
	Global.set_dados_luta(_resultado_anterior, _aposta_anterior)
	Global.set_tipo_luta_iniciado(_tipo_luta)
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	ControlesToque.esquecer_toque_real()


func _novo(variante: MundoSubViewport.Variante) -> Ringue:
	var r: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	r.variante_mundo = variante
	r.trocar_cena = func(destino: String) -> void: _pedidos.append(destino)
	_ringue_criado = r
	return r


## Ringue filho do root e `current_scene` (o fluxo real da luta), na variante pedida, com a mudanca de pai ja feita.
func _ringue_cena_atual(variante: MundoSubViewport.Variante) -> Ringue:
	var r: Ringue = _novo(variante)
	get_tree().root.add_child(r)
	get_tree().current_scene = r
	await wait_physics_frames(3)
	return r


func test_C2301_ringue_que_era_cena_atual_no_mundo_A_passa_a_posse_a_raiz_da_montagem() -> void:
	var r: Ringue = await _ringue_cena_atual(MundoSubViewport.Variante.A)
	assert_not_null(r.mundo, "C2301 o mundo A tem montagem")
	assert_not_null(get_tree().current_scene, "C2301 current_scene nao fica null depois de entrar no mundo")
	assert_eq(get_tree().current_scene, r.mundo.raiz, "C2301 current_scene e a raiz da montagem (MundoLuta)")


func test_C2302_ringue_que_era_cena_atual_no_mundo_B_passa_a_posse_a_raiz_da_montagem() -> void:
	var r: Ringue = await _ringue_cena_atual(MundoSubViewport.Variante.B)
	assert_not_null(r.mundo, "C2302 o mundo B tem montagem")
	assert_not_null(get_tree().current_scene, "C2302 current_scene nao fica null depois de entrar no mundo")
	assert_eq(get_tree().current_scene, r.mundo.raiz, "C2302 current_scene e a raiz da montagem B")


func test_C2303_ringue_que_nao_era_cena_atual_nao_muda_current_scene() -> void:
	var antes: Node = get_tree().current_scene
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var r: Ringue = _novo(MundoSubViewport.Variante.A)
	pai.add_child(r)
	await wait_physics_frames(3)
	assert_not_null(r.mundo, "C2303 o Ringue entrou no mundo")
	assert_eq(get_tree().current_scene, antes, "C2303 current_scene identico ao anterior (o Ringue nao era a cena atual)")
	# Filho do root mas outra cena e a atual: a posse nao e dele e nao muda
	var outra: Node = Node.new()
	get_tree().root.add_child(outra)
	get_tree().current_scene = outra
	var r2: Ringue = _novo(MundoSubViewport.Variante.A)
	get_tree().root.add_child(r2)
	await wait_physics_frames(3)
	assert_not_null(r2.mundo, "C2303 o 2o Ringue entrou no mundo")
	assert_eq(get_tree().current_scene, outra, "C2303 filho do root que nao era a cena atual: current_scene segue a outra cena")
	get_tree().current_scene = null
	outra.free()


func test_C2304_timeout_do_fim_chama_o_trocar_cena_injetado_com_o_destino() -> void:
	var r: Ringue = _novo(MundoSubViewport.Variante.OFF)
	add_child_autofree(r)
	await wait_physics_frames(2)
	r.timer_terminou.stop()
	r.resultado_luta = Global.resultado.PERDEU
	r._on_TimerTerminou_timeout()
	assert_eq(_pedidos.size(), 1, "C2304 o fim da luta pede 1 troca de cena pelo seam trocar_cena")
	assert_eq(_pedidos[0] if _pedidos.size() > 0 else "", CENA_RESULTADO, "C2304 o caminho vem de prepara_destino()")


func test_C2305_mundo_off_mantem_o_ringue_como_cena_atual() -> void:
	var r: Ringue = await _ringue_cena_atual(MundoSubViewport.Variante.OFF)
	assert_null(r.mundo, "C2305 off nao monta container")
	assert_eq(get_tree().current_scene, r, "C2305 o Ringue segue sendo a cena atual")
	assert_eq(r.get_parent(), get_tree().root, "C2305 o Ringue nao foi reparentado")
