extends GutTest
## f778 T5: o `captura.gd` do kit valida o lote inteiro antes do 1o quadro (codigo 2, chave e indice na saida,
## nenhum PNG gravado). Roda o Godot em processo separado com uma cena montada em user:// que carrega a copia
## `addons/esteira3d/captura.gd` (a `captura.tscn` do kit aponta para `res://esteira3d/`, caminho do projeto de captura).

const PASTA: String = "user://f778_captura"
const MODELO: String = "res://assets/modelos/asil/asil.glb"
const CENA: String = (
	'[gd_scene format=3]\n\n'
	+ '[ext_resource type="Script" path="res://addons/esteira3d/captura.gd" id="1_c"]\n\n'
	+ '[node name="Captura" type="Node"]\nscript = ExtResource("1_c")\n'
)

var _dir: String = ""


func before_each() -> void:
	_dir = ProjectSettings.globalize_path(PASTA)
	DirAccess.make_dir_recursive_absolute(_dir)
	for arq: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(arq))
	var f: FileAccess = FileAccess.open(PASTA + "/captura.tscn", FileAccess.WRITE)
	f.store_string(CENA)
	f.close()


func after_each() -> void:
	for arq: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(arq))


func _job(saida: Variant) -> Dictionary:
	var job: Dictionary = {
		"clipe": "",
		"tempo": 0.0,
		"yaw": 90,
		"pitch": 38,
		"centro": [0, 1.2, 0],
		"px": 20,
		"tamanho": [48, 48],
	}
	if saida != null:
		job["saida"] = saida
	return job


func _rodar(lote: Variant, headless: bool) -> Dictionary:
	var f: FileAccess = FileAccess.open(PASTA + "/lote.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(lote))
	f.close()
	var args: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://")]
	if headless:
		# --quit-after: sem a validacao o captura.gd espera um quadro que o headless nunca desenha; o teto de quadros
		# encerra o filho (codigo 0, nunca 2) em vez de pendurar o teste.
		args.append_array(["--headless", "--quit-after", "300"])
	args.append_array([_dir.path_join("captura.tscn"), "--", "--lote=" + _dir.path_join("lote.json")])
	var saida: Array = []
	var codigo: int = OS.execute(OS.get_executable_path(), args, saida, true)
	return {"codigo": codigo, "saida": "\n".join(PackedStringArray(saida.map(func(x: Variant) -> String: return str(x))))}


func _pngs() -> PackedStringArray:
	var r: PackedStringArray = []
	for arq: String in DirAccess.get_files_at(_dir):
		if arq.ends_with(".png"):
			r.append(arq)
	return r


func _recusa(lote: Variant, chave: String, esperado_indice: String = "") -> void:
	var r: Dictionary = _rodar(lote, true)
	assert_eq(r["codigo"], 2, "lote invalido sai com codigo 2")
	assert_true((r["saida"] as String).contains("'%s'" % chave), "a saida cita a chave '%s': %s" % [chave, r["saida"]])
	if esperado_indice != "":
		assert_true((r["saida"] as String).contains(esperado_indice), "a saida cita %s" % esperado_indice)
	assert_eq(_pngs().size(), 0, "nenhum PNG gravado")


func test_lote_sem_modelo_sai_2_cita_modelo_sem_png() -> void:
	_recusa({"jobs": [_job(_dir.path_join("a.png"))]}, "modelo")


func test_lote_sem_jobs_sai_2_cita_jobs_sem_png() -> void:
	_recusa({"modelo": MODELO}, "jobs")


func test_lote_com_jobs_nao_array_sai_2_cita_jobs_sem_png() -> void:
	_recusa({"modelo": MODELO, "jobs": "nao-e-array"}, "jobs")


func test_lote_com_segundo_job_sem_saida_sai_2_cita_saida_e_indice_1_sem_png() -> void:
	var lote: Dictionary = {"modelo": MODELO, "jobs": [_job(_dir.path_join("a.png")), _job(null)]}
	_recusa(lote, "saida", "job 1")


func test_lote_valido_de_2_jobs_sai_0_e_grava_2_png_rgba() -> void:
	if DisplayServer.get_name() == "headless":
		pending("render exige GPU/janela: o GUT roda headless aqui; rode o arquivo com janela para provar o caminho feliz")
		return
	var lote: Dictionary = {
		"modelo": MODELO,
		"jobs": [_job(_dir.path_join("a.png")), _job(_dir.path_join("b.png"))],
	}
	var r: Dictionary = _rodar(lote, false)
	assert_eq(r["codigo"], 0, "lote valido sai com 0: %s" % r["saida"])
	var pngs: PackedStringArray = _pngs()
	assert_eq(pngs.size(), 2, "2 PNG gravados")
	for arq: String in pngs:
		var img: Image = Image.load_from_file(_dir.path_join(arq))
		assert_not_null(img, "PNG legivel: " + arq)
		if img != null:
			assert_eq(img.get_format(), Image.FORMAT_RGBA8, "PNG RGBA: " + arq)
