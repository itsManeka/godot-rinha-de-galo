class_name Captura
extends Node

# Captura da prova 3D pixelado (f678 T4): grava PNGs do galo 3D (rotacao 360, andar/golpe dos dois lados, 3 racas lado a
# lado, a silhueta delas, o diorama e o icone), cada um em tamanho real (1x, a resolucao interna de Prova.RESOLUCAO) e ampliado 4x com Nearest.
# Roda so com janela/GPU local (o renderer dummy do --headless nao rasteriza):
#   <godot> --path <repo> res://prova/Captura.tscn -- --saida=<dir absoluto fora do repo>
# Tudo deterministico: sem RNG, sem timestamp. Os helpers estaticos sao puros e testados headless.

const ARG_SAIDA: String = "--saida="
const N_ROTACAO: int = 12
const N_ANIMACAO: int = 8
const FATOR_AMPLIACAO: int = 4
const COLUNAS_GRADE: int = 4
const COR_SILHUETA: Color = Color(0.05, 0.05, 0.07, 1.0)
const ANIMACOES: PackedStringArray = ["andar", "golpe"]
const LADOS: PackedStringArray = ["dir", "esq"]
const RACAS: PackedStringArray = ["galo_alto", "galo_pesado", "galo_comum"]
const RACAS_ESPACO_X: float = 1.1

var _saida: String = ""
var _mundo: SubViewport
var _raiz3d: Node3D
var _bases: Dictionary = {}


# Le `--saida=<dir>` dos argumentos de usuario. Devolve {"ok": bool, "caminho": String, "erro": String}; ausente, vazio,
# relativo, res://, user:// ou dentro do repo (raiz_repo) = erro e caminho vazio (nunca cai em res://).
static func caminho_saida(args: PackedStringArray, raiz_repo: String = "") -> Dictionary:
	var valor: String = ""
	var achou: bool = false
	for argumento: String in args:
		if argumento.begins_with(ARG_SAIDA):
			valor = argumento.substr(ARG_SAIDA.length()).strip_edges()
			achou = true
	if not achou or valor.is_empty():
		return _saida_erro("--saida=<dir> obrigatorio")
	if valor.begins_with("res://") or valor.begins_with("user://"):
		return _saida_erro("--saida nao pode ser res:// nem user://")
	if not valor.is_absolute_path():
		return _saida_erro("--saida deve ser caminho absoluto")
	if not raiz_repo.is_empty() and _dentro(valor, raiz_repo):
		return _saida_erro("--saida deve ficar fora do repo")
	return {"ok": true, "caminho": valor, "erro": ""}


static func _saida_erro(mensagem: String) -> Dictionary:
	return {"ok": false, "caminho": "", "erro": mensagem}


static func _normalizar(caminho: String) -> String:
	return caminho.replace("\\", "/").simplify_path().trim_suffix("/").to_lower()


static func _dentro(caminho: String, raiz: String) -> bool:
	var c: String = _normalizar(caminho)
	var r: String = _normalizar(raiz)
	return c == r or c.begins_with(r + "/")


# Copia da imagem ampliada `fator` vezes com Nearest (cada pixel vira um bloco fator x fator).
static func ampliar(img: Image, fator: int = FATOR_AMPLIACAO) -> Image:
	var copia: Image = img.duplicate() as Image
	copia.resize(img.get_width() * fator, img.get_height() * fator, Image.INTERPOLATE_NEAREST)
	return copia


# Angulos (graus) do giro no eixo Y: n quadros de 0 ate < 360, passo constante (360 nao repete o 0).
static func angulos_rotacao(n: int) -> PackedFloat32Array:
	var angulos: PackedFloat32Array = PackedFloat32Array()
	for i: int in n:
		angulos.append(360.0 * float(i) / float(n))
	return angulos


# Copia em que todo pixel com alfa > 0 vira `cor` solida; pixel transparente continua transparente.
static func silhueta(img: Image, cor: Color = COR_SILHUETA) -> Image:
	var copia: Image = img.duplicate() as Image
	var transparente: Color = Color(0.0, 0.0, 0.0, 0.0)
	for y: int in copia.get_height():
		for x: int in copia.get_width():
			copia.set_pixel(x, y, cor if copia.get_pixel(x, y).a > 0.0 else transparente)
	return copia


# Grade de quadros do mesmo tamanho, `colunas` por linha, em ordem de leitura.
static func montar_grade(quadros: Array[Image], colunas: int) -> Image:
	var largura: int = quadros[0].get_width()
	var altura: int = quadros[0].get_height()
	var linhas: int = (quadros.size() + colunas - 1) / colunas
	var grade: Image = Image.create_empty(largura * colunas, altura * linhas, false, Image.FORMAT_RGBA8)
	for i: int in quadros.size():
		var origem: Rect2i = Rect2i(0, 0, largura, altura)
		grade.blit_rect(quadros[i], origem, Vector2i((i % colunas) * largura, (i / colunas) * altura))
	return grade


static func nome_rotacao(i: int) -> String:
	return "rotacao_%02d" % i


static func nome_animacao(animacao: String, lado: String, i: int) -> String:
	return "%s_%s_%02d" % [animacao, lado, i]


static func nome_1x(base: String) -> String:
	return "%s_1x.png" % base


static func nome_4x(base: String) -> String:
	return "%s_4x.png" % base


# Bases (sem sufixo) de todos os quadros, em ordem fixa.
static func bases(n_rotacao: int, n_animacao: int) -> PackedStringArray:
	var lista: PackedStringArray = PackedStringArray()
	for i: int in n_rotacao:
		lista.append(nome_rotacao(i))
	lista.append("rotacao_grade")
	for animacao: String in ANIMACOES:
		for lado: String in LADOS:
			for i: int in n_animacao:
				lista.append(nome_animacao(animacao, lado, i))
	lista.append("racas")
	lista.append("silhueta_racas")
	lista.append("diorama")
	lista.append("icone")
	return lista


# Nomes de arquivo (1x e 4x de cada base): fixos, sem timestamp.
static func nomes(n_rotacao: int, n_animacao: int) -> PackedStringArray:
	var lista: PackedStringArray = PackedStringArray()
	for base: String in bases(n_rotacao, n_animacao):
		lista.append(nome_1x(base))
		lista.append(nome_4x(base))
	return lista


func _ready() -> void:
	var resultado: Dictionary = caminho_saida(OS.get_cmdline_user_args(), ProjectSettings.globalize_path("res://"))
	if not bool(resultado["ok"]):
		printerr("Captura: %s" % String(resultado["erro"]))
		get_tree().quit(2)
		return
	if DisplayServer.get_name() == "headless":
		printerr("Captura: precisa de janela/GPU (o --headless nao rasteriza o 3D)")
		get_tree().quit(3)
		return
	_saida = String(resultado["caminho"])
	DirAccess.make_dir_recursive_absolute(_saida)
	_criar_mundo()
	await _capturar_rotacao()
	await _capturar_animacoes()
	await _capturar_racas()
	await _capturar_diorama()
	print("Captura: %d arquivos em %s" % [nomes(N_ROTACAO, N_ANIMACAO).size(), _saida])
	get_tree().quit(0)


func _criar_mundo() -> void:
	_mundo = SubViewport.new()
	_mundo.size = Prova.RESOLUCAO
	_mundo.own_world_3d = true
	_mundo.transparent_bg = true
	_mundo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_mundo)
	_raiz3d = Node3D.new()
	_mundo.add_child(_raiz3d)
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = Prova.TAMANHO_ORTOGRAFICO
	camera.position = Vector3(0.0, 0.8, 5.0)
	_mundo.add_child(camera)
	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	_mundo.add_child(luz)


func _limpar() -> void:
	for filho: Node in _raiz3d.get_children():
		_raiz3d.remove_child(filho)
		filho.free()


func _montar(raca: String, posicao_x: float, giro_graus: float) -> Node3D:
	var parametros: ParametrosGalo = load("res://prova/racas/%s.tres" % raca) as ParametrosGalo
	var galo: Node3D = MontadorGalo.montar(parametros)
	galo.position = Vector3(posicao_x, 0.0, 0.0)
	galo.rotation_degrees = Vector3(0.0, giro_graus, 0.0)
	_raiz3d.add_child(galo)
	return galo


func _guardar_bases(galo: Node3D) -> void:
	_bases.clear()
	for nome_parte: String in PoseGalo.PARTES:
		var parte: Node3D = galo.get_node(nome_parte) as Node3D
		_bases[nome_parte] = parte.position


func _aplicar_pose(galo: Node3D, pose: Dictionary) -> void:
	for nome_parte: String in PoseGalo.PARTES:
		var parte: Node3D = galo.get_node(nome_parte) as Node3D
		var dados: Dictionary = pose[nome_parte]
		var base: Vector3 = _bases[nome_parte]
		var deslocamento: Vector3 = dados["posicao"]
		var rotacao: Vector3 = dados["rotacao"]
		parte.position = base + deslocamento
		parte.rotation = rotacao


func _foto() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return _mundo.get_texture().get_image()


func _gravar(img: Image, base: String) -> void:
	img.save_png(_saida.path_join(nome_1x(base)))
	ampliar(img).save_png(_saida.path_join(nome_4x(base)))


func _capturar_rotacao() -> void:
	_limpar()
	var galo: Node3D = _montar("galo_comum", 0.0, 0.0)
	var quadros: Array[Image] = []
	var angulos: PackedFloat32Array = angulos_rotacao(N_ROTACAO)
	for i: int in N_ROTACAO:
		galo.rotation_degrees = Vector3(0.0, angulos[i], 0.0)
		var img: Image = await _foto()
		_gravar(img, nome_rotacao(i))
		quadros.append(img)
	_gravar(montar_grade(quadros, COLUNAS_GRADE), "rotacao_grade")


func _capturar_animacoes() -> void:
	for animacao: String in ANIMACOES:
		for lado: String in LADOS:
			_limpar()
			var espelho: bool = lado == "esq"
			var giro: float = -Prova.GALO_GIRO_GRAUS if espelho else Prova.GALO_GIRO_GRAUS
			var galo: Node3D = _montar("galo_comum", 0.0, giro)
			_guardar_bases(galo)
			for i: int in N_ANIMACAO:
				var fase: float = float(i) / float(N_ANIMACAO)
				var pose: Dictionary = PoseGalo.pose_andar(fase, espelho) if animacao == "andar" else PoseGalo.pose_golpe(fase, espelho)
				_aplicar_pose(galo, pose)
				_gravar(await _foto(), nome_animacao(animacao, lado, i))


func _capturar_racas() -> void:
	_limpar()
	for i: int in RACAS.size():
		_montar(RACAS[i], (float(i) - 1.0) * RACAS_ESPACO_X, Prova.GALO_GIRO_GRAUS)
	var img: Image = await _foto()
	_gravar(img, "racas")
	_gravar(silhueta(img), "silhueta_racas")


# Diorama completo (3D + painel 2D) num quadro 320x180 e o icone do galo (32x32, enquadrado pelo helper do Diorama).
func _capturar_diorama() -> void:
	var quadro: SubViewport = SubViewport.new()
	quadro.size = Prova.QUADRO
	quadro.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(quadro)
	var cena: PackedScene = load("res://prova/Diorama.tscn") as PackedScene
	var diorama: Diorama = cena.instantiate() as Diorama
	quadro.add_child(diorama)
	for _i: int in 4:
		await RenderingServer.frame_post_draw
	_gravar(quadro.get_texture().get_image(), "diorama")
	_gravar(Diorama.enquadrar_icone(diorama.imagem_icone()), "icone")
	remove_child(quadro)
	quadro.free()
