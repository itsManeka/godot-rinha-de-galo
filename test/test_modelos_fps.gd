extends GutTest

# Fps do import dos .glb das racas (f886 T1). As chaves do clipe `lose` do galo_3d (0.08/0.18/0.29 s) caem fora da grade
# de 1/30: com animation/fps=30 o Animation importado nao tem a chave exata e este teste reprova.

const PASTA_MODELOS := "res://assets/modelos/"
const CAMINHO_GLB_GALO := "res://assets/modelos/galo_3d/galo_3d.glb"
const CLIPE := "lose"
const FPS_ESPERADO: int = 1000
## 21 racas (lista explicita em test_modelos_malha_leve.gd, `RACAS_ESPERADAS`); `galo_esquisito_sem` falta ate a arte chegar.
const TOTAL_RACAS: int = 21
const TOLERANCIA_S: float = 0.0001
const CABECALHO_GLB: int = 12
const CABECALHO_CHUNK: int = 8


func _imports_glb() -> Array[String]:
	var achados: Array[String] = []
	var raiz: DirAccess = DirAccess.open(PASTA_MODELOS)
	if raiz == null:
		return achados
	raiz.list_dir_begin()
	var pasta: String = raiz.get_next()
	while pasta != "":
		if raiz.current_is_dir() and not pasta.begins_with("."):
			var sub: DirAccess = DirAccess.open(PASTA_MODELOS + pasta)
			if sub != null:
				sub.list_dir_begin()
				var arquivo: String = sub.get_next()
				while arquivo != "":
					if arquivo.ends_with(".glb.import"):
						achados.append(PASTA_MODELOS + pasta + "/" + arquivo)
					arquivo = sub.get_next()
				sub.list_dir_end()
		pasta = raiz.get_next()
	raiz.list_dir_end()
	return achados


func _fps_do_import(caminho: String) -> int:
	for linha: String in FileAccess.get_file_as_string(caminho).split("\n"):
		var limpa: String = linha.strip_edges()
		if limpa.begins_with("animation/fps="):
			return limpa.get_slice("=", 1).to_int()
	return -1


func _json_do_glb(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < CABECALHO_GLB + CABECALHO_CHUNK:
		return {}
	var tamanho_json: int = bytes.decode_u32(CABECALHO_GLB)
	var inicio: int = CABECALHO_GLB + CABECALHO_CHUNK
	var texto: String = bytes.slice(inicio, inicio + tamanho_json).get_string_from_utf8()
	var dados: Variant = JSON.parse_string(texto)
	return dados as Dictionary if dados is Dictionary else {}


# Chaves do clipe lidas do binario do .glb: sampler.input -> accessor (float32) -> bufferView, sem passar pela producao.
func _tempos_no_glb(caminho: String, clipe: String) -> Array[float]:
	var saida: Array[float] = []
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(caminho)
	var gltf: Dictionary = _json_do_glb(bytes)
	assert_false(gltf.is_empty(), "C2384 %s tem chunk JSON GLB legivel" % caminho)
	if gltf.is_empty():
		return saida
	var inicio_bin: int = CABECALHO_GLB + CABECALHO_CHUNK + bytes.decode_u32(CABECALHO_GLB) + CABECALHO_CHUNK
	var animacoes: Array = gltf.get("animations", [])
	var accessors: Array = gltf.get("accessors", [])
	var views: Array = gltf.get("bufferViews", [])
	for anim: Variant in animacoes:
		if not anim is Dictionary or (anim as Dictionary).get("name", "") != clipe:
			continue
		var samplers: Array = (anim as Dictionary).get("samplers", [])
		for sampler: Variant in samplers:
			if not sampler is Dictionary:
				continue
			var acc: Dictionary = accessors[int((sampler as Dictionary).get("input", -1))] as Dictionary
			var view: Dictionary = views[int(acc.get("bufferView", 0))] as Dictionary
			var quantidade: int = int(acc.get("count", 0))
			var inicio: int = inicio_bin + int(view.get("byteOffset", 0)) + int(acc.get("byteOffset", 0))
			assert_lte(inicio + quantidade * 4, bytes.size(), "C2384 accessor de tempos dentro do BIN do .glb")
			if inicio + quantidade * 4 > bytes.size():
				return saida
			for i: int in quantidade:
				saida.append(bytes.decode_float(inicio + i * 4))
	return saida


func _achar_player(no: Node) -> AnimationPlayer:
	if no is AnimationPlayer:
		return no as AnimationPlayer
	for filho: Node in no.get_children():
		var achado: AnimationPlayer = _achar_player(filho)
		if achado != null:
			return achado
	return null


# Chaves do Animation depois do import (o que o jogo de fato toca).
func _tempos_importados(caminho_cena: String, clipe: String) -> Array[float]:
	var saida: Array[float] = []
	var cena: PackedScene = load(caminho_cena) as PackedScene
	assert_not_null(cena, "C2384 %s carrega como cena" % caminho_cena)
	if cena == null:
		return saida
	var no: Node = cena.instantiate()
	add_child_autofree(no)
	var ap: AnimationPlayer = _achar_player(no)
	assert_not_null(ap, "C2384 %s tem AnimationPlayer" % caminho_cena)
	if ap == null or not ap.has_animation(clipe):
		assert_true(false, "C2384 clipe %s ausente no import de %s" % [clipe, caminho_cena])
		return saida
	var anim: Animation = ap.get_animation(clipe)
	for faixa: int in anim.get_track_count():
		for chave: int in anim.track_get_key_count(faixa):
			saida.append(anim.track_get_key_time(faixa, chave))
	return saida


func _distancia_minima(tempo: float, lista: Array[float]) -> float:
	var menor: float = INF
	for outro: float in lista:
		menor = minf(menor, absf(outro - tempo))
	return menor


func test_C2382_todo_glb_import_tem_animation_fps_1000() -> void:
	var imports: Array[String] = _imports_glb()
	assert_eq(imports.size(), TOTAL_RACAS, "C2382 12 .glb.import em assets/modelos/*/ (achados: %d)" % imports.size())
	for caminho: String in imports:
		var raca: String = caminho.get_base_dir().get_file()
		var fps: int = _fps_do_import(caminho)
		assert_eq(fps, FPS_ESPERADO, "C2382 raca %s: animation/fps=%d (esperado %d)" % [raca, fps, FPS_ESPERADO])


func test_C2383_project_godot_tem_importer_defaults_fps_1000() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://project.godot"), OK, "C2383 project.godot carrega")
	assert_true(cfg.has_section_key("importer_defaults", "scene"), "C2383 [importer_defaults] scene existe no project.godot")
	var scene: Variant = cfg.get_value("importer_defaults", "scene", {})
	assert_true(scene is Dictionary, "C2383 scene e um Dictionary")
	if not scene is Dictionary:
		return
	var fps: float = float((scene as Dictionary).get("animation/fps", -1))
	assert_eq(fps, float(FPS_ESPERADO), "C2383 importer_defaults scene animation/fps = %d" % FPS_ESPERADO)


# Bake do GLTFDocument com o fps que o proprio .import declara (le o texto, sem depender do cache de import): com fps=30
# as chaves do lose caem na grade de 1/30 e somem; com 1000 sobrevivem. Mutar o .import reprova aqui na mesma rodada GUT.
func _tempos_com_fps_do_import(caminho: String, clipe: String) -> Array[float]:
	var saida: Array[float] = []
	var fps: int = _fps_do_import(caminho.replace(".glb", ".glb.import"))
	assert_gt(fps, 0, "C2384 %s tem animation/fps no .import" % caminho)
	var doc: GLTFDocument = GLTFDocument.new()
	var estado: GLTFState = GLTFState.new()
	var erro: int = doc.append_from_file(ProjectSettings.globalize_path(caminho), estado)
	assert_eq(erro, OK, "C2384 GLTFDocument le %s" % caminho)
	if erro != OK:
		return saida
	var no: Node = doc.generate_scene(estado, float(fps))
	assert_not_null(no, "C2384 bake de %s com fps %d" % [caminho, fps])
	if no == null:
		return saida
	add_child_autofree(no)
	var ap: AnimationPlayer = _achar_player(no)
	assert_not_null(ap, "C2384 bake de %s tem AnimationPlayer" % caminho)
	if ap == null or not ap.has_animation(clipe):
		assert_true(false, "C2384 clipe %s ausente no bake com fps %d" % [clipe, fps])
		return saida
	var anim: Animation = ap.get_animation(clipe)
	for faixa: int in anim.get_track_count():
		for chave: int in anim.track_get_key_count(faixa):
			saida.append(anim.track_get_key_time(faixa, chave))
	return saida


func test_C2384_chaves_do_lose_do_galo_3d_batem_com_o_glb_no_import() -> void:
	var do_glb: Array[float] = _tempos_no_glb(CAMINHO_GLB_GALO, CLIPE)
	assert_gt(do_glb.size(), 0, "C2384 o clipe %s do galo_3d tem chaves no .glb" % CLIPE)
	var importados: Array[float] = _tempos_importados(CAMINHO_GLB_GALO, CLIPE)
	var bakeados: Array[float] = _tempos_com_fps_do_import(CAMINHO_GLB_GALO, CLIPE)
	for tempo: float in do_glb:
		var distancia: float = _distancia_minima(tempo, importados)
		assert_lt(distancia, TOLERANCIA_S, "C2384 chave %.4f s do clipe %s sem par no Animation importado (diferenca %.6f s)" % [tempo, CLIPE, distancia])
		var distancia_bake: float = _distancia_minima(tempo, bakeados)
		assert_lt(distancia_bake, TOLERANCIA_S, "C2384 chave %.4f s do clipe %s sem par no bake do .import (diferenca %.6f s)" % [tempo, CLIPE, distancia_bake])
