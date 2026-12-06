class_name QuadroLinhas
extends Node
## Quadro do esteira3d com as linhas internas e o contorno externo do motor (spritekiln/pixelize.py, compose).
## Tres SubViewports do tamanho do quadro: (1) o passe de cor (Modelo3D, tom.gdshader): so grava o codigo da faixa do
## tom, sem cor; (2) o passe de ids (Modelo3D com modo_ids, ids.gdshader: profundidade em R/G, id da superficie em B);
## (3) o pos-processo (linhas.gdshader) que le (1) e (2), decodifica a faixa e pinta a cor final na PALETA (material x
## faixa) montada aqui a partir do sidecar. `textura()` devolve esse quadro (ViewportTexture).
## Ordem de uso: montar(tamanho) -> carregar(glb, px) -> tocar/girar -> apontar(centro, pitch) -> luz/sombra.
## Nenhuma constante de personagem: cores e flags vem do sidecar; so o limiar de linha do motor e exportado.
## Renderer: Forward+ ou Compatibility (sem buffer de profundidade nem compositor: so SubViewport e canvas shader).
## Cor: sai sempre de um texel da paleta (filtro Nearest), entao nao depende da conta de cor do renderer.

## Limiar de profundidade (unidades do mundo) da linha interna: pixelize.py, `nd < depth - 0.06`.
@export var limiar_linha: float = 0.06
## Diagonal: pixelize.py exige salto maior, `nd < depth - 0.25`.
@export var limiar_diagonal: float = 0.25

## Colunas da paleta (tab_pal): 0..FAIXAS_MAX-1 = faixas do tom; depois, linha, contorno e emissivo. Espelha as
## constantes COL_* do linhas.gdshader.
const COL_LINHA: int = Modelo3D.FAIXAS_MAX
const COL_CONTORNO: int = Modelo3D.FAIXAS_MAX + 1
const COL_EMISSIVO: int = Modelo3D.FAIXAS_MAX + 2
const COLUNAS_PALETA: int = Modelo3D.FAIXAS_MAX + 3

var tamanho: Vector2i = Vector2i(96, 96)
var cor: Modelo3D = null
var ids: Modelo3D = null
var _vb: SubViewport = null
var _vi: SubViewport = null
var _vf: SubViewport = null
var _tr: TextureRect = null


## Cria os tres viewports do quadro (sem carregar modelo). Chame antes de carregar().
func montar(tam: Vector2i) -> void:
	tamanho = tam
	_vb = _viewport_3d()
	_vi = _viewport_3d()
	_vf = SubViewport.new()
	_vf.size = tam
	_vf.transparent_bg = true
	_vf.msaa_2d = Viewport.MSAA_DISABLED
	_vf.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vb)
	add_child(_vi)
	add_child(_vf)
	cor = Modelo3D.new()
	_vb.add_child(cor)
	ids = Modelo3D.new()
	ids.modo_ids = true
	_vi.add_child(ids)
	_tr = TextureRect.new()
	_tr.position = Vector2.ZERO
	_tr.size = Vector2(tam)
	_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tr.stretch_mode = TextureRect.STRETCH_SCALE
	_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tr.texture = _vb.get_texture()
	var pasta: String = (get_script() as Script).resource_path.get_base_dir()
	var mat := ShaderMaterial.new()
	mat.shader = load(pasta.path_join("linhas.gdshader")) as Shader
	_tr.material = mat
	_vf.add_child(_tr)


## Carrega o .glb nos dois modelos (cor e ids) e monta as tabelas do pos-processo. Falso = erro ja registrado.
func carregar(glb: String, px: float) -> bool:
	if _vb == null:
		push_error("QuadroLinhas: montar() antes de carregar()")
		return false
	if not cor.carregar(glb, px) or not ids.carregar(glb, px):
		return false
	_montar_tabelas()
	return true


## Toca o clipe nos dois modelos. Falso se o clipe nao existe.
func tocar(clipe: String, tempo: float) -> bool:
	var a: bool = cor.tocar(clipe, tempo)
	var b: bool = ids.tocar(clipe, tempo)
	return a and b


func girar(yaw_graus: float) -> void:
	cor.girar(yaw_graus)
	ids.girar(yaw_graus)


## Camera ortografica igual nos dois viewports: centro da spec e pitch (graus).
func apontar(centro: Vector3, pitch_graus: float) -> void:
	cor.camera_ortografica(_vb, tamanho, centro, pitch_graus)
	ids.camera_ortografica(_vi, tamanho, centro, pitch_graus)


## Luz do estilo (so no quadro de cor: o passo de ids nao tem sombra).
func luz_do_estilo() -> DirectionalLight3D:
	return cor.luz_do_estilo(_vb)


## Sombra de contato da spec (so no quadro de cor; o pos-processo a deixa aparecer onde o modelo nao cobre).
func sombra_de_contato() -> void:
	cor.sombra_de_contato(_vb)


## Quadro final: textura com tamanho do quadro, fundo transparente, pronta para um Sprite2D (filtro Nearest).
func textura() -> ViewportTexture:
	return _vf.get_texture()


func _viewport_3d() -> SubViewport:
	var v := SubViewport.new()
	v.size = tamanho
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return v


func _montar_tabelas() -> void:
	var sup := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for e: Dictionary in ids.superficies:
		sup.set_pixel(int(e["id"]), 0, Color(float(e["malha"]) / 255.0, float(e["material"]) / 255.0,
				1.0 if bool(e["linha"]) else 0.0, 0.0))
	var materiais: Dictionary = cor.sidecar["materiais"] as Dictionary
	var nomes: Array = materiais.keys()
	# linha = material (1..N, a mesma numeracao do passo de ids); coluna = faixa, linha, contorno ou emissivo
	var mats := Image.create(nomes.size() + 1, 1, false, Image.FORMAT_RGBA8)
	var paleta := Image.create(COLUNAS_PALETA, nomes.size() + 1, false, Image.FORMAT_RGBA8)
	for i: int in nomes.size():
		var dados: Dictionary = materiais[nomes[i]] as Dictionary
		var m: int = i + 1
		mats.set_pixel(m, 0, Color(1.0 if bool(dados["outline"]) else 0.0,
				1.0 if bool(dados["emissive"]) else 0.0, 0.0, 0.0))
		var ramp: Array = dados["ramp"] as Array
		for f: int in Modelo3D.FAIXAS_MAX:
			paleta.set_pixel(f, m, Color.html(ramp[mini(f, ramp.size() - 1)] as String))
		paleta.set_pixel(COL_LINHA, m, Color.html(dados["linha_tom"] as String))
		paleta.set_pixel(COL_CONTORNO, m, Color.html(dados["cor_contorno"] as String))
		if dados["band"] != null:
			paleta.set_pixel(COL_EMISSIVO, m, Color.html(ramp[int(dados["band"])] as String))
	# alvos das faixas em fracao (byte/255): o pos-processo decodifica o codigo pelo mais proximo
	var alvos := PackedFloat32Array()
	for alvo: int in Modelo3D.ALVOS_FAIXA:
		alvos.append(float(alvo) / 255.0)
	var mat := _tr.material as ShaderMaterial
	mat.set_shader_parameter("tex_cor", _vb.get_texture())
	mat.set_shader_parameter("tex_id", _vi.get_texture())
	mat.set_shader_parameter("tab_sup", ImageTexture.create_from_image(sup))
	mat.set_shader_parameter("tab_mat", ImageTexture.create_from_image(mats))
	mat.set_shader_parameter("tab_pal", ImageTexture.create_from_image(paleta))
	mat.set_shader_parameter("alvos", alvos)
	# limiares em fracao da faixa de profundidade do passo de ids (ids.gdshader)
	mat.set_shader_parameter("limiar_linha", limiar_linha / Modelo3D.PROF_FAIXA)
	mat.set_shader_parameter("limiar_diagonal", limiar_diagonal / Modelo3D.PROF_FAIXA)
