extends GutTest

# Projecao do chao e constante da camera (f685 T4). Modulo puro: ProjecaoChao (scripts/ProjecaoChao.gd).
# A constante do angulo vive so nesse arquivo; a guarda abaixo varre os .gd do jogo e reprova duplicata.

const TOL: float = 0.001
const CENTRO: Vector2 = Vector2(160, 88)
const ARQUIVO_MODULO: String = "scripts/ProjecaoChao.gd"
const PADROES_CAMERA: Array[String] = ["deg_to_rad(50", "ANGULO_CAMERA_GRAUS ="]


func test_centro_fica_no_centro() -> void:
	var p: Vector2 = ProjecaoChao.plano_para_tela(CENTRO)
	assert_eq(p, CENTRO, "o centro (160,88) projeta nele mesmo")


func test_ponto_no_eixo_horizontal_nao_muda_y() -> void:
	var p: Vector2 = ProjecaoChao.plano_para_tela(Vector2(240, 88))
	assert_almost_eq(p.x, 240.0, TOL, "x de (240,88) inalterado")
	assert_almost_eq(p.y, 88.0, TOL, "y de (240,88) inalterado")


func test_ponto_no_eixo_vertical_usa_seno_do_angulo() -> void:
	var p: Vector2 = ProjecaoChao.plano_para_tela(Vector2(160, 168))
	var esperado_y: float = 88.0 + 80.0 * sin(deg_to_rad(50.0))
	assert_almost_eq(p.x, 160.0, TOL, "x de (160,168) inalterado")
	assert_almost_eq(p.y, esperado_y, TOL, "y = 88 + 80*sin(50 graus) (~149,3)")


func test_inversa_devolve_o_ponto_original() -> void:
	var pontos: Array[Vector2] = [Vector2.ZERO, Vector2(10, 20), Vector2(300, 5), Vector2(160, 170), Vector2(-40, 130), Vector2(33.5, 71.25)]
	for v: Vector2 in pontos:
		var volta: Vector2 = ProjecaoChao.tela_para_plano(ProjecaoChao.plano_para_tela(v))
		assert_almost_eq(volta.x, v.x, TOL, "x ida e volta de %s" % str(v))
		assert_almost_eq(volta.y, v.y, TOL, "y ida e volta de %s" % str(v))


func test_angulo_da_constante_e_50_graus() -> void:
	assert_almost_eq(ProjecaoChao.ANGULO_CAMERA_GRAUS, 50.0, TOL, "ponto de partida do angulo da camera")


func test_constante_igual_ao_pitch_deg_da_arte_do_ringue() -> void:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ringue/ringue_padrao.json"))
	assert_true(dados is Dictionary, "ringue_padrao.json legivel")
	var kiln: Dictionary = (dados as Dictionary).get("spritekiln", {}) as Dictionary
	var camera: Dictionary = kiln.get("camera", {}) as Dictionary
	assert_almost_eq(float(camera.get("pitch_deg", -1.0)), ProjecaoChao.ANGULO_CAMERA_GRAUS, TOL, "pitch_deg da arte == ANGULO_CAMERA_GRAUS")


func test_constante_unica_no_jogo() -> void:
	var arquivos: Array[String] = []
	_arquivos_gd("res://", arquivos)
	assert_gt(arquivos.size(), 0, "achou os .gd do jogo")
	var achados: Array[String] = []
	var declaracoes: int = 0
	for arq in arquivos:
		var rel: String = arq.trim_prefix("res://")
		var texto: String = FileAccess.get_file_as_string(arq)
		if rel == ARQUIVO_MODULO:
			declaracoes += _contar(texto, "const ANGULO_CAMERA_GRAUS")
			continue
		for padrao: String in PADROES_CAMERA:
			if texto.find(padrao) >= 0:
				achados.append("%s (%s)" % [rel, padrao])
	assert_eq(declaracoes, 1, "a constante do angulo e declarada uma vez, em %s" % ARQUIVO_MODULO)
	assert_eq(achados.size(), 0, "angulo de camera duplicado fora do modulo: %s" % "; ".join(PackedStringArray(achados)))


func _contar(texto: String, trecho: String) -> int:
	var n: int = 0
	var pos: int = texto.find(trecho)
	while pos >= 0:
		n += 1
		pos = texto.find(trecho, pos + trecho.length())
	return n


func _arquivos_gd(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		var caminho: String = pasta.path_join(nome)
		if dir.current_is_dir():
			if not nome.begins_with(".") and not (caminho in ["res://addons", "res://test"]):
				_arquivos_gd(caminho, saida)
		elif nome.ends_with(".gd"):
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()
