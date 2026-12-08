extends GutTest
## f778 T6: o `.pck` do preset Web nao leva o kit de captura da esteira (`captura.*`, `LEIAME.md`,
## `project.godot.modelo`) nem o resto de `export/*`/`test/*`, mas leva o `Modelo3D.gd` (o jogo o usa).
## Dispara o Godot em processo separado com `--export-pack "Web"` e procura os caminhos no arquivo gerado
## (o indice do `.pck` guarda cada caminho em texto). O pack so e confiavel com o controle positivo: sem o
## `Modelo3D.gd` no pack, "ausente" passaria com um pack vazio.

const PASTA: String = "user://f778_export_pack"
const PRESET: String = "Web"
const PRESENTE: String = "addons/esteira3d/Modelo3D.gd"
const EXCLUIDOS: Array[String] = [
	"addons/esteira3d/captura.gd",
	"addons/esteira3d/captura.tscn",
	"addons/esteira3d/LEIAME.md",
	"addons/esteira3d/project.godot.modelo",
]

var _dir: String = ""
var _hex: String = ""
var _motivo: String = ""


func before_all() -> void:
	_dir = ProjectSettings.globalize_path(PASTA)
	DirAccess.make_dir_recursive_absolute(_dir)
	var pck: String = _dir.path_join("jogo.pck")
	if FileAccess.file_exists(pck):
		DirAccess.remove_absolute(pck)
	var args: PackedStringArray = [
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "--export-pack", PRESET, pck
	]
	var saida: Array = []
	var codigo: int = OS.execute(OS.get_executable_path(), args, saida, true)
	if codigo != 0 or not FileAccess.file_exists(pck):
		_motivo = "--export-pack nao rodou no ambiente (codigo %d): %s" % [codigo, str(saida).left(300)]
		return
	_hex = FileAccess.get_file_as_bytes(pck).hex_encode()
	DirAccess.remove_absolute(pck)


func after_all() -> void:
	if _dir != "":
		for arq: String in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir.path_join(arq))


func _no_pack(caminho: String) -> bool:
	var agulha: String = caminho.to_utf8_buffer().hex_encode()
	var i: int = _hex.find(agulha)
	while i != -1:
		if i % 2 == 0:
			return true
		i = _hex.find(agulha, i + 1)
	return false


func test_pack_leva_modelo3d_controle_positivo() -> void:
	if _motivo != "":
		pending(_motivo)
		return
	assert_gt(_hex.length(), 0, "pack vazio: o teste nao prova nada")
	assert_true(_no_pack(PRESENTE), "controle positivo: %s ausente do pack" % PRESENTE)


func test_pack_nao_leva_captura_leiame_nem_modelo_de_projeto() -> void:
	if _motivo != "":
		pending(_motivo)
		return
	assert_true(_no_pack(PRESENTE), "controle positivo: %s ausente do pack (pack vazio?)" % PRESENTE)
	for caminho: String in EXCLUIDOS:
		assert_false(_no_pack(caminho), "pack leva %s (exclude_filter do preset %s)" % [caminho, PRESET])
