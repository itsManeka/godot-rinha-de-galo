class_name Modelo3D
extends Node3D
## Modelo 3D do motor de sprites: carrega <nome>.glb e o sidecar <nome>.materiais.json (gerados por tools/malha.py)
## e aplica o estilo da spec: a luz escolhe a faixa do tom (tom.gdshader) e grava o codigo dela, a cor sai da paleta do
## QuadroLinhas; com `modo_ids = true`, em vez do tom cada superficie grava profundidade e id (ids.gdshader) para o
## pos-processo de linhas (QuadroLinhas.gd). Elevacao das pecas com `priority`, camera ortografica, luz e sombra de
## contato do estilo. Tudo vem do sidecar e de parametros: nenhuma constante de personagem aqui. Uso: ver LEIAME.md.

## Elevacao (em pixels do quadro) das pecas com `priority` (pupila, sobrancelha) para desenhar por cima da peca de
## trás no mesmo lugar, como o motor faz com a prioridade de desenho.
@export var elevacao_prioridade_px: float = 1.0
## Modo de passo de ids (QuadroLinhas): define antes de carregar().
var modo_ids: bool = false
## Superficies do modo de ids: [{id, malha, material, linha}] (ids 1-based; malha e material = indice no sidecar + 1).
var superficies: Array[Dictionary] = []
var sidecar: Dictionary = {}
var instancia: Node3D = null
var px_por_unidade: float = 20.0
var _ap: AnimationPlayer = null
var _shader_tom: Shader = null
var _shader_ids: Shader = null
var _cache: Dictionary = {}
var _malhas: Dictionary = {}

## Distancia da camera ortografica ate o centro da spec (so define a origem da profundidade do passo de ids).
const DISTANCIA_CAMERA: float = 50.0
## Profundidade do passo de ids: [distancia - PROF_CENTRO, distancia - PROF_CENTRO + PROF_FAIXA] em 16 bits.
const PROF_CENTRO: float = 3.0
const PROF_FAIXA: float = 6.0
## Id da superficie no canal B do passo de ids: 64 + id, faixa 64..255 (ids.gdshader). Ids 1..191.
const SUPERFICIES_MAX: int = 191
## Faixas de tom por material (ramp do sidecar, ate este limite). O passe de cor grava o codigo da faixa; o
## QuadroLinhas pinta a cor da paleta (6 colunas de faixa + linha, contorno e emissivo).
const FAIXAS_MAX: int = 6
## Alvo em bytes de cada faixa (0..FAIXAS_MAX-1), espacado na faixa 64..255 que o renderer nao deforma. A luz recebe o
## codigo que sai como o alvo (Forward+: o proprio alvo; Compatibility: a entrada da curva MAPA_LUZ); o pos-processo
## decodifica pelo alvo mais proximo (QuadroLinhas: uniforme `alvos`). Mudar aqui muda o shader e o pos-processo juntos.
const ALVOS_FAIXA: Array[int] = [80, 112, 144, 176, 208, 240]
## Renderer do viewport: o passo de ids grava o byte direto no Compatibility e linearizado no Forward+ (ids.gdshader).
## O passo de cor so grava o codigo da faixa; no Compatibility o codigo e escolhido pela curva medida (_codigo_da_faixa),
## e a cor final nunca passa pela conta de cor do renderer (o pos-processo pinta da paleta).
## O Mobile nao foi medido: tratado como Forward+.
var _compat: bool = false


## Carrega o .glb (caminho res://) e o sidecar ao lado. `px_por_unidade` = pixels do quadro por unidade de mundo
## (1 / camera.scale da spec). Devolve false se faltar algo (erro ja registrado).
func carregar(glb: String, px: float) -> bool:
	px_por_unidade = px
	_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var pasta: String = (get_script() as Script).resource_path.get_base_dir()
	_shader_tom = load(pasta.path_join("tom.gdshader")) as Shader
	_shader_ids = load(pasta.path_join("ids.gdshader")) as Shader
	var cena := load(glb) as PackedScene
	if cena == null:
		push_error("Modelo3D: glb nao carregou: %s" % glb)
		return false
	sidecar = _ler_json(glb.get_basename() + ".materiais.json")
	if sidecar.is_empty():
		return false
	if not _faixas_no_limite():
		return false
	instancia = cena.instantiate() as Node3D
	add_child(instancia)
	_ap = _achar_reprodutor()
	_aplicar_estilo()
	for nome: String in _malhas:
		var info: Dictionary = (sidecar["pecas"] as Dictionary)[nome] as Dictionary
		if info.get("when") != null:
			_malhas[nome].visible = bool(info["repouso"])
	return true


## Toca o clipe parado no `tempo` (segundos): a pose e a do quadro, sem avancar. Devolve false se o clipe nao existe.
func tocar(clipe: String, tempo: float) -> bool:
	if _ap == null or not _ap.has_animation(clipe):
		push_error("Modelo3D: clipe ausente: %s" % clipe)
		return false
	_ap.play(clipe)
	_ap.seek(tempo, true)
	_ap.pause()
	_aplicar_visibilidade(clipe, tempo)
	return true


## Pecas `when` (piscar, boca, bico aberto): visibilidade do quadro em que o `tempo` cai (sidecar `animacoes`).
func _aplicar_visibilidade(clipe: String, tempo: float) -> void:
	var anim: Variant = (sidecar.get("animacoes", {}) as Dictionary).get(clipe)
	if not (anim is Dictionary):
		return
	var frames_ms: Array = (anim as Dictionary)["frame_ms"] as Array
	var k: int = 0
	var acumulado: float = 0.0
	for i: int in frames_ms.size():
		if acumulado <= tempo * 1000.0 + 0.001:
			k = i
		acumulado += float(frames_ms[i])
	var vis: Dictionary = (anim as Dictionary)["visibilidade"] as Dictionary
	for nome: String in vis:
		if _malhas.has(nome):
			_malhas[nome].visible = int((vis[nome] as Array)[k]) == 1


func duracao(clipe: String) -> float:
	if _ap == null or not _ap.has_animation(clipe):
		return 0.0
	return _ap.get_animation(clipe).length


func clipes() -> PackedStringArray:
	return _ap.get_animation_list() if _ap != null else PackedStringArray()


## Gira o personagem em torno de Y (graus): 0 = frente para +Z (camera da spec), como `yaw` das direcoes.
func girar(yaw_graus: float) -> void:
	if instancia != null:
		instancia.rotation_degrees.y = yaw_graus


## Camera ortografica do estilo: centro da spec no meio do quadro, `pitch` acima do horizonte, quadro `tamanho`.
func camera_ortografica(pai: Node, tamanho: Vector2i, centro: Vector3, pitch_graus: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(tamanho.y) / px_por_unidade
	cam.near = 0.05
	cam.far = 500.0
	cam.environment = ambiente_transparente()
	pai.add_child(cam)
	var p := deg_to_rad(pitch_graus)
	cam.look_at_from_position(centro + Vector3(0.0, sin(p), cos(p)) * DISTANCIA_CAMERA, centro)
	cam.make_current()
	return cam


## Luz do estilo (`light.dir` da spec), com sombra. Uma luz so: o tom atribui o codigo da faixa (ver tom.gdshader).
func luz_do_estilo(pai: Node) -> DirectionalLight3D:
	var luz := DirectionalLight3D.new()
	luz.shadow_enabled = true
	pai.add_child(luz)
	var d: Vector3 = _vec3((sidecar["estilo"]["luz"] as Dictionary)["dir"])
	luz.look_at_from_position(d.normalized() * 10.0, Vector3.ZERO)
	return luz


func ambiente_transparente() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0  # o tom ja traz a luz inteira (a ambiente da spec entra no shader)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return env


## Sombra de contato: elipse da `shadow` da spec (rx, ry em px, alpha 0..255) no chao, sob o personagem. Vai no passe
## de cor como preto com alfa: o pos-processo a deixa aparecer onde o modelo nao cobre (cor do fundo, sem decodificar).
func sombra_de_contato(pai: Node) -> void:
	var s: Variant = (sidecar["estilo"] as Dictionary).get("sombra")
	if not (s is Dictionary):
		return
	var sd: Dictionary = s
	var cil := CylinderMesh.new()
	cil.top_radius = 1.0
	cil.bottom_radius = 1.0
	cil.height = 0.002
	cil.radial_segments = 48
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.0, 0.0, 0.0, float(sd["alpha"]) / 255.0)
	cil.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.scale = Vector3(float(sd["rx"]) / px_por_unidade, 1.0, float(sd["ry"]) / px_por_unidade)
	mi.position = Vector3(0.0, -0.001, 0.0)
	pai.add_child(mi)


## Codigo que o passe de cor grava para a faixa `i` (0..FAIXAS_MAX-1), em 0..1: a entrada da luz que sai como o alvo
## (ALVOS_FAIXA). Forward+: a entrada e o proprio alvo. Compatibility: a entrada da curva medida (SaidaCompat.MAPA_LUZ).
func _codigo_da_faixa(i: int) -> float:
	var alvo: int = ALVOS_FAIXA[i]
	var k: int = SaidaCompat.entrada_para(alvo, SaidaCompat.MAPA_LUZ) if _compat else alvo
	return float(k) / 255.0


func _faixas_no_limite() -> bool:
	for nome: String in sidecar["materiais"]:
		var ramp: Array = (sidecar["materiais"][nome] as Dictionary)["ramp"] as Array
		if ramp.size() > FAIXAS_MAX:
			push_error("Modelo3D: material %s com %d tons (limite do kit: %d faixas)" % [nome, ramp.size(), FAIXAS_MAX])
			return false
	return true


func _achar_reprodutor() -> AnimationPlayer:
	var achados: Array[Node] = instancia.find_children("*", "AnimationPlayer", true, false)
	return achados[0] as AnimationPlayer if not achados.is_empty() else null


func _aplicar_estilo() -> void:
	var pecas: Dictionary = sidecar["pecas"] as Dictionary
	var nomes_pecas: Array = pecas.keys()
	var nomes_mats: Array = (sidecar["materiais"] as Dictionary).keys()
	for malha: MeshInstance3D in instancia.find_children("*", "MeshInstance3D", true, false):
		var nome: String = String(malha.name)
		var info: Dictionary = pecas.get(nome, {}) as Dictionary
		var mats: Array = info.get("materiais", []) as Array
		_malhas[nome] = malha
		var prio: float = float(info.get("prioridade", 1.0))
		for s: int in malha.mesh.get_surface_count():
			if s >= mats.size():
				push_warning("Modelo3D: superficie %d de %s sem material no sidecar" % [s, malha.name])
				continue
			if modo_ids:
				var sup_id: int = superficies.size() + 1
				if sup_id > SUPERFICIES_MAX:
					push_error("Modelo3D: mais de %d superficies (limite do passo de ids)" % SUPERFICIES_MAX)
					return
				var mat_nome: String = mats[s] as String
				superficies.append({"id": sup_id, "malha": nomes_pecas.find(String(info.get("peca", nome))) + 1,
						"material": nomes_mats.find(mat_nome) + 1, "linha": bool(info.get("linha", false)),
						"mat_nome": mat_nome})
				malha.set_surface_override_material(s, _material_ids(sup_id, prio))
			else:
				malha.set_surface_override_material(s, _material_toon(mats[s] as String, prio))


## Material do passe de cor de um material da spec: faixa, limiares e gamma da spec, mais os parametros da luz do estilo
## e os codigos das faixas (ver _codigo_da_faixa). A cor nao sai daqui: quem a pinta e o QuadroLinhas (paleta).
func _material_toon(nome: String, prio: float) -> ShaderMaterial:
	var chave: String = "%s|%s" % [nome, str(prio)]
	if _cache.has(chave):
		return _cache[chave] as ShaderMaterial
	var dados: Dictionary = (sidecar["materiais"] as Dictionary)[nome] as Dictionary
	var ramp: Array = dados["ramp"] as Array
	var codigos := PackedFloat32Array()
	for i: int in FAIXAS_MAX:
		codigos.append(_codigo_da_faixa(i))
	var lo: int = 0
	var hi: int = ramp.size() - 1
	if dados["bands"] is Array:
		lo = int((dados["bands"] as Array)[0])
		hi = int((dados["bands"] as Array)[1])
	var limiares := PackedFloat32Array()
	var n_lim: int = 0
	if dados["thresholds"] is Array:
		for t: Variant in (dados["thresholds"] as Array):
			limiares.append(float(t))
		n_lim = limiares.size()
	while limiares.size() < 4:
		limiares.append(0.0)
	var luz: Dictionary = (sidecar["estilo"] as Dictionary)["luz"] as Dictionary
	var mat := ShaderMaterial.new()
	mat.shader = _shader_tom
	mat.set_shader_parameter("codigos", codigos)
	mat.set_shader_parameter("faixa_lo", lo)
	mat.set_shader_parameter("faixa_hi", hi)
	mat.set_shader_parameter("limiares", limiares)
	mat.set_shader_parameter("n_limiares", n_lim)
	mat.set_shader_parameter("gamma_luz", float(dados["gamma"]))
	mat.set_shader_parameter("luz_ambiente", float(luz["ambient"]))
	mat.set_shader_parameter("rim_mundo", _vec3(luz["rim"]).normalized())
	mat.set_shader_parameter("forca_rim", float(luz["rim_strength"]))
	# prioridade do motor: padrao 1.0; acima disso a peca desenha por cima do que esta atras dela no mesmo lugar
	mat.set_shader_parameter("elevacao", elevacao_prioridade_px / px_por_unidade if prio > 1.0 else 0.0)
	mat.set_shader_parameter("emissivo", bool(dados["emissive"]))
	_cache[chave] = mat
	return mat


## Material do passo de ids de uma superficie (ids.gdshader): id, faixa de profundidade e elevacao do tom.
func _material_ids(sup_id: int, prio: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader_ids
	mat.set_shader_parameter("superficie", float(sup_id))
	mat.set_shader_parameter("saida_srgb", not _compat)
	mat.set_shader_parameter("prof_base", DISTANCIA_CAMERA - PROF_CENTRO)
	mat.set_shader_parameter("prof_faixa", PROF_FAIXA)
	mat.set_shader_parameter("elevacao", elevacao_prioridade_px / px_por_unidade if prio > 1.0 else 0.0)
	return mat


func _vec3(a: Variant) -> Vector3:
	var arr: Array = a as Array
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


func _ler_json(caminho: String) -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not (dados is Dictionary):
		push_error("Modelo3D: sidecar ausente ou invalido: %s" % caminho)
		return {}
	return dados as Dictionary
