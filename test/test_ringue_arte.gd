extends GutTest

# Ringue e plateia da esteira (f685 T8): fisica inalterada, arte na camera da T4, ordem de desenho, plateia fora da
# elipse e limpeza dos assets antigos. Fixtures: assets/ringue/ringue_padrao.{png,json}, assets/plateia/torcedor_*.png.

const CENA_RINGUE := "res://Ringue.tscn"
const JSON_RINGUE := "res://assets/ringue/ringue_padrao.json"
const PNG_RINGUE := "res://assets/ringue/ringue_padrao.png"
const CENTRO := Vector2(160, 88)
const RAIO_RINGOUT: float = 80.0
const RAIO_LIMITE_IA: float = 64.0
const TOLERANCIA_RAIO_PX: float = 6.0
const TORCEDORES_ESPERADOS: int = 11
const ARTE_ANTIGA: Array[String] = ["ring.png", "chao.png", "character.png"]

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _campeao_anterior: int = -1


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_campeao_anterior = Global.campeao
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.campeao = 0
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.campeao = _campeao_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func _json(caminho: String) -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert_true(dados is Dictionary, "json lido: %s" % caminho)
	return dados as Dictionary if dados is Dictionary else {}


func _raio_da(area: Node, nome_forma: String) -> float:
	var forma: CollisionShape2D = area.get_node(nome_forma) as CollisionShape2D
	return (forma.shape as CircleShape2D).radius


func test_C284_fisica_do_ringue_inalterada_lida_da_cena_instanciada() -> void:
	var ringue: Ringue = _ringue()
	var area: CollisionShape2D = ringue.get_node("Ringue/AreaRingue") as CollisionShape2D
	var limite: CollisionShape2D = ringue.get_node("LimiteIA/AreaLimiteIA") as CollisionShape2D
	assert_eq((area.shape as CircleShape2D).radius, RAIO_RINGOUT, "C284 AreaRingue r=80")
	assert_eq(area.global_position, CENTRO, "C284 AreaRingue em (160,88)")
	assert_eq((limite.shape as CircleShape2D).radius, RAIO_LIMITE_IA, "C284 LimiteIA r=64")
	assert_eq(limite.global_position, CENTRO, "C284 LimiteIA em (160,88)")


func test_C285_pitch_da_arte_copiada_igual_a_constante_da_camera() -> void:
	var kiln: Dictionary = _json(JSON_RINGUE).get("spritekiln", {}) as Dictionary
	var camera: Dictionary = kiln.get("camera", {}) as Dictionary
	assert_almost_eq(float(camera.get("pitch_deg", -1.0)), ProjecaoChao.ANGULO_CAMERA_GRAUS, 0.001, "C285 pitch_deg do ringue_padrao.json == constante de camera")


func _z_efetivo(no: CanvasItem) -> int:
	var z: int = 0
	var atual: Node = no
	while atual is CanvasItem:
		var item: CanvasItem = atual as CanvasItem
		z += item.z_index
		if not item.z_as_relative:
			break
		atual = atual.get_parent()
	return z


func test_C286_hud_acima_de_galos_e_plateia_e_galos_ordenados_por_y() -> void:
	var ringue: Ringue = _ringue()
	assert_true(ringue.y_sort_enabled, "C286 Ringue ordena os filhos pelo y (galo com y maior fica por cima)")
	assert_eq(_z_efetivo(ringue.jogador), _z_efetivo(ringue.inimigo), "C286 galos no mesmo z: quem decide e o y")
	var z_galos: int = maxi(_z_efetivo(ringue.jogador), _z_efetivo(ringue.inimigo))
	var z_plateia: int = -999
	for pessoa: Node in ringue.pessoas.get_children():
		z_plateia = maxi(z_plateia, _z_efetivo(pessoa as CanvasItem))
	var hud: Array[CanvasItem] = [ringue.label_tempo, ringue.label_fim, ringue.aposta, ringue.controles]
	for item: CanvasItem in hud:
		assert_gt(_z_efetivo(item), z_galos, "C286 %s acima dos galos" % item.name)
		assert_gt(_z_efetivo(item), z_plateia, "C286 %s acima da plateia" % item.name)
	var chao: CanvasItem = ringue.get_node("Chao") as CanvasItem
	var arte: CanvasItem = ringue.get_node("Ringue/RingueSprite") as CanvasItem
	assert_lt(_z_efetivo(chao), _z_efetivo(arte), "C286 chao abaixo da arte do ringue")
	assert_lt(_z_efetivo(arte), z_galos, "C286 arte do ringue abaixo dos galos")


func test_C287_pessoas_oculta_no_rei_dos_galos_e_visivel_na_rinha() -> void:
	var rinha: Ringue = _ringue()
	assert_true(rinha.pessoas.visible, "C287 Pessoas visivel na rinha")
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	var rei: Ringue = _ringue()
	assert_false(rei.pessoas.visible, "C287 Pessoas oculta no Rei dos Galos")


func test_C288_plateia_fora_da_elipse_do_ringue_sem_consumir_rng() -> void:
	var estado_antes: int = Global.rng_plateia.state
	var ringue: Ringue = _ringue()
	var torcedores: Array[Node] = ringue.pessoas.get_children()
	assert_eq(torcedores.size(), TORCEDORES_ESPERADOS, "C288 quantidade de torcedores")
	var dentro: Array[String] = []
	var texturas: Dictionary = {}
	for no: Node in torcedores:
		var torcedor: Sprite2D = no as Sprite2D
		assert_not_null(torcedor, "C288 %s e Sprite2D" % no.name)
		assert_null(no.get_script(), "C288 %s sem script (sem sorteio)" % no.name)
		var no_plano: Vector2 = ProjecaoChao.tela_para_plano(torcedor.global_position)
		if no_plano.distance_to(CENTRO) <= RAIO_RINGOUT:
			dentro.append("%s (%.1f)" % [no.name, no_plano.distance_to(CENTRO)])
		texturas[torcedor.texture.resource_path] = true
	assert_eq(dentro.size(), 0, "C288 torcedor dentro da elipse do ringue: %s" % ", ".join(PackedStringArray(dentro)))
	assert_eq(texturas.size(), 4, "C288 os 4 tipos de torcedor aparecem")
	assert_eq(Global.rng_plateia.state, estado_antes, "C288 montar a plateia nao consome o rng_plateia")


func test_C289_raio_visual_da_arte_do_ringue_dentro_de_6_px_de_80() -> void:
	var imagem: Image = (load(PNG_RINGUE) as Texture2D).get_image()
	var menor: int = imagem.get_width()
	var maior: int = -1
	for y in imagem.get_height():
		for x in imagem.get_width():
			if imagem.get_pixel(x, y).a >= 0.5:
				menor = mini(menor, x)
				maior = maxi(maior, x)
	assert_gt(maior, menor, "C289 a arte tem pixels opacos")
	var raio: float = float(maior - menor + 1) / 2.0
	var diferenca: float = raio - RAIO_RINGOUT
	var msg: String = "C289 raio visual %.1f px logicos, diferenca para 80 = %.1f px" % [raio, diferenca]
	gut.p(msg)
	print(msg)
	assert_lte(absf(diferenca), TOLERANCIA_RAIO_PX, "%s (acima de 6 px: G2 pergunta ao dono)" % msg)


func test_C290_arte_antiga_so_some_sem_referencia_e_galos_seguem() -> void:
	var arquivos: Array[String] = []
	_varrer("res://", arquivos)
	var referencias: Array[String] = []
	for arq: String in arquivos:
		var texto: String = FileAccess.get_file_as_string(arq)
		for antiga: String in ARTE_ANTIGA:
			if texto.find("res://assets/" + antiga) >= 0:
				referencias.append("%s -> %s" % [arq, antiga])
	assert_gt(arquivos.size(), 10, "C290 varreu os .tscn/.gd/.tres do jogo")
	for antiga: String in ARTE_ANTIGA:
		var existe: bool = FileAccess.file_exists("res://assets/" + antiga)
		var referenciada: bool = false
		for ref: String in referencias:
			if ref.ends_with("-> " + antiga):
				referenciada = true
		assert_true(existe or not referenciada, "C290 %s removido com referencia viva: %s" % [antiga, ", ".join(PackedStringArray(referencias))])
		assert_true(FileAccess.file_exists("res://assets/src/_orig/" + antiga) or existe, "C290 original de %s guardado em assets/src/_orig" % antiga)
	var galos: PackedStringArray = DirAccess.get_files_at("res://assets/galos")
	var pngs: int = 0
	for arq: String in galos:
		if arq.ends_with(".png"):
			pngs += 1
	assert_gt(pngs, 0, "C290 assets/galos/*.png seguem existindo")
	assert_not_null(GaloManager.catalogo[0].sprite, "C290 Galo.sprite segue existindo")


func _varrer(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not (caminho in ["res://addons", "res://test", "res://export"]):
				_varrer(caminho, saida)
		elif nome.ends_with(".gd") or nome.ends_with(".tscn") or nome.ends_with(".tres"):
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()
