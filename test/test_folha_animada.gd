extends GutTest

# Leitor de folha da esteira (luta/FolhaAnimada.gd): clipes, direcoes, quadros, espelho e a escolha do quadro por tempo.
# Fixtures: assets/luta480/torcedor_*.json (folhas reais da plateia).

const AMOSTRA: String = """{
 "frames": {
  "idle_s_0": {"frame": {"x": 0, "y": 0, "w": 128, "h": 128}, "duration": 150},
  "idle_s_1": {"frame": {"x": 128, "y": 0, "w": 128, "h": 128}, "duration": 200},
  "cheer_s_0": {"frame": {"x": 0, "y": 128, "w": 128, "h": 128}, "duration": 100}
 },
 "meta": {
  "animations": {
   "idle": {"loop": true, "directions": {"s": {"row": 0, "frames": ["idle_s_0", "idle_s_1"]}}},
   "cheer": {"loop": false, "directions": {"s": {"row": 1, "frames": ["cheer_s_0"]}}}
  },
  "mirrors": {"w": "e"}
 }
}"""

const FOLHAS_E_REGIOES: Array[Dictionary] = [
	{"json": "res://assets/luta480/torcedor_chapeu.json", "rect": Rect2(128, 2048, 128, 128)},
	{"json": "res://assets/luta480/torcedor_careca.json", "rect": Rect2(256, 2816, 128, 128)},
	{"json": "res://assets/luta480/torcedor_palha.json", "rect": Rect2(384, 128, 128, 128)},
	{"json": "res://assets/luta480/torcedor_bone.json", "rect": Rect2(0, 2176, 128, 128)},
	{"json": "res://assets/luta480/torcedor_careca.json", "rect": Rect2(0, 512, 128, 128)},
	{"json": "res://assets/luta480/torcedor_bone.json", "rect": Rect2(128, 512, 128, 128)},
]


func test_vazio_e_default_nao_quebra() -> void:
	var folha: FolhaAnimada = FolhaAnimada.new()
	assert_eq(folha.clipes().size(), 0)
	assert_false(folha.tem_clipe("idle"))
	assert_eq(folha.quadros("idle", "s").size(), 0)
	assert_eq(folha.direcao_do_rect(Rect2(0, 0, 128, 128)), "", "sem quadro nenhum, nenhuma direcao casa")
	assert_eq(FolhaAnimada.de_dados(null).clipes().size(), 0, "sem dado: folha vazia")
	assert_eq(FolhaAnimada.de_dados("texto").clipes().size(), 0, "dado que nao e dicionario: folha vazia")
	assert_eq(FolhaAnimada.carregar("res://nao_existe.json").clipes().size(), 0, "arquivo ausente: folha vazia")


func test_comum_le_clipes_quadros_e_laco() -> void:
	var folha: FolhaAnimada = FolhaAnimada.de_texto(AMOSTRA)
	assert_true(folha.tem_clipe("idle"))
	assert_true(folha.laco("idle"), "idle em laco")
	assert_false(folha.laco("cheer"), "cheer toca uma vez")
	assert_eq(Array(folha.direcoes("idle")), ["s"])
	var quadros: Array[Dictionary] = folha.quadros("idle", "s")
	assert_eq(quadros.size(), 2)
	assert_eq(int(quadros[0]["ms"]), 150)
	assert_eq(quadros[1]["rect"], Rect2(128, 0, 128, 128), "o 2o quadro e o da coluna 128")


func test_espelho_usa_a_direcao_de_origem() -> void:
	var folha: FolhaAnimada = FolhaAnimada.de_texto(AMOSTRA)
	assert_true(folha.espelhada("w"))
	assert_false(folha.espelhada("s"))
	assert_eq(folha.direcao_base("w"), "e")
	assert_eq(folha.direcao_base("s"), "s")
	assert_eq(folha.quadros("idle", "w").size(), 0, "a origem 'e' nao existe nesta amostra: espelho vazio, sem erro")


func test_direcao_do_rect_casa_so_quadro_exato() -> void:
	var folha: FolhaAnimada = FolhaAnimada.de_texto(AMOSTRA)
	assert_eq(folha.direcao_do_rect(Rect2(0, 128, 128, 128)), "s", "quadro do cheer casa")
	assert_eq(folha.direcao_do_rect(Rect2(1, 0, 128, 128)), "", "retangulo deslocado nao casa")


func test_quadro_em_respeita_laco_e_fim() -> void:
	var lista: Array[Dictionary] = [{"rect": Rect2(), "ms": 150}, {"rect": Rect2(), "ms": 200}]
	assert_eq(FolhaAnimada.quadro_em(lista, 0.0, true), 0)
	assert_eq(FolhaAnimada.quadro_em(lista, 149.0, true), 0)
	assert_eq(FolhaAnimada.quadro_em(lista, 150.0, true), 1)
	assert_eq(FolhaAnimada.quadro_em(lista, 349.0, true), 1)
	assert_eq(FolhaAnimada.quadro_em(lista, 350.0, true), 0, "laco volta ao primeiro quadro")
	assert_eq(FolhaAnimada.quadro_em(lista, 349.0, false), 1, "sem laco ainda no ultimo")
	assert_eq(FolhaAnimada.quadro_em(lista, 350.0, false), -1, "sem laco, passou do fim")


func test_quadro_em_degenerado_nao_quebra() -> void:
	var vazia: Array[Dictionary] = []
	assert_eq(FolhaAnimada.quadro_em(vazia, 100.0, true), -1, "lista vazia")
	var zerada: Array[Dictionary] = [{"rect": Rect2(), "ms": 0}]
	assert_eq(FolhaAnimada.quadro_em(zerada, 100.0, true), 0, "duracao total zero: primeiro quadro")
	var lista: Array[Dictionary] = [{"rect": Rect2(), "ms": 100}]
	assert_eq(FolhaAnimada.quadro_em(lista, -50.0, true), 0, "tempo negativo vale zero")


func test_folhas_reais_da_plateia_tem_os_clipes_e_direcoes_da_cena() -> void:
	var folha: FolhaAnimada = FolhaAnimada.carregar("res://assets/luta480/torcedor_bone.json")
	for clipe: String in ["idle", "cheer", "boo", "sad", "talk", "walk"]:
		assert_true(folha.tem_clipe(clipe), "clipe %s na folha" % clipe)
	assert_true(folha.laco("idle"))
	assert_true(folha.laco("cheer"), "o JSON marca cheer em laco; a figura toca uma vez por golpe por conta propria")
	assert_false(folha.laco("sad"), "sad e o unico de uma vez no JSON")
	assert_eq(folha.quadros("idle", "s").size(), 8, "idle tem 8 quadros")
	assert_eq(folha.quadros("sad", "s").size(), 5, "sad tem 5 quadros")
	assert_eq(folha.quadros("idle", "w").size(), 8, "w espelha e: 8 quadros")
	assert_true(folha.espelhada("w"))


func test_cada_regiao_da_cena_casa_um_quadro_da_sua_folha() -> void:
	for par: Dictionary in FOLHAS_E_REGIOES:
		var folha: FolhaAnimada = FolhaAnimada.carregar(par["json"] as String)
		var direcao: String = folha.direcao_do_rect(par["rect"] as Rect2)
		assert_ne(direcao, "", "a regiao %s de %s casa um quadro" % [par["rect"], par["json"]])
