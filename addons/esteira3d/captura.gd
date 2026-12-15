extends Node
## Captura por linha de comando de quadros de um Modelo3D: PNG RGBA com fundo TRANSPARENTE.
##
## Lote (varios quadros, um processo so):
## Roda COM janela (o render precisa de GPU; --headless nao grava quadro):
##   Godot_console --path <projeto> -- --lote=<abs.json>
##   <abs.json> = {"modelo": "res://x.glb", "jobs": [
##       {"clipe": "idle", "tempo": 0.14, "yaw": 90, "pitch": 38, "centro": [0, 1.2, 0],
##        "px": 20, "tamanho": [96, 96], "saida": "<abs>.png"}, ...]}
##   "clipe": "" = sem animacao (pose de repouso). "px" = pixels do quadro por unidade de mundo (1 / scale da spec).
## Um quadro:
##   Godot_console --path <projeto> -- --modelo=res://x.glb --clipe=idle --tempo=0.14 --yaw=90 --pitch=38
##       --centro=0,1.2,0 --px=20 --tamanho=96x96 --saida=<abs>.png
## Sai com 0 se todos os quadros foram gravados, 1 se algum falhou, 2 se o lote/argumentos sao invalidos (validado
## inteiro antes do 1o quadro: nenhum PNG e gravado; a mensagem cita a chave e o indice do job).

const QUADROS_ESPERA: int = 3
const ARGUMENTO: String = "--"

var _codigo: int = 0


func _ready() -> void:
	var jobs: Array = []
	var modelo: String = ""
	var argumentos: Dictionary = _argumentos()
	if argumentos.has("lote"):
		var lote: Variant = JSON.parse_string(FileAccess.get_file_as_string(argumentos["lote"] as String))
		if not (lote is Dictionary):
			push_error("captura: lote invalido: %s" % argumentos["lote"])
			get_tree().quit(2)
			return
		var erro_lote: String = _validar_lote(lote as Dictionary)
		if erro_lote != "":
			push_error("captura: lote invalido: %s" % erro_lote)
			get_tree().quit(2)
			return
		modelo = (lote as Dictionary)["modelo"] as String
		jobs = (lote as Dictionary)["jobs"] as Array
	elif argumentos.has("modelo") and argumentos.has("saida"):
		modelo = argumentos["modelo"] as String
		jobs = [_job_de_argumentos(argumentos)]
		var erro_job: String = _validar_lote({"modelo": modelo, "jobs": jobs})
		if erro_job != "":
			push_error("captura: argumentos invalidos: %s" % erro_job)
			get_tree().quit(2)
			return
	else:
		push_error("captura: uso: --lote=<abs.json> ou --modelo=res://x.glb --saida=<abs.png> (ver cabecalho)")
		get_tree().quit(2)
		return
	for job: Variant in jobs:
		var ok: bool = await _capturar(modelo, job as Dictionary)
		if not ok:
			_codigo = 1
	print("CAPTURA_LOTE %d quadros codigo=%d" % [jobs.size(), _codigo])
	get_tree().quit(_codigo)


func _capturar(modelo: String, job: Dictionary) -> bool:
	var tamanho: Vector2i = Vector2i(int(job["tamanho"][0]), int(job["tamanho"][1]))
	var centro: Vector3 = Vector3(float(job["centro"][0]), float(job["centro"][1]), float(job["centro"][2]))
	var quadro := QuadroLinhas.new()
	add_child(quadro)
	quadro.montar(tamanho)
	var ok: bool = quadro.carregar(modelo, float(job["px"]))
	if ok:
		var clipe: String = str(job.get("clipe", ""))
		if clipe != "":
			ok = quadro.tocar(clipe, float(job.get("tempo", 0.0)))
		quadro.girar(float(job.get("yaw", 0.0)))
		quadro.apontar(centro, float(job.get("pitch", 38.0)))
		quadro.luz_do_estilo()
		if bool(job.get("sombra", true)):
			quadro.sombra_de_contato()
	if ok:
		for _i: int in QUADROS_ESPERA:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagem: Image = quadro.textura().get_image()
		if imagem == null or imagem.is_empty():
			push_error("captura: quadro vazio: %s" % job.get("saida", ""))
			ok = false
		else:
			var erro: Error = imagem.save_png(str(job["saida"]))
			if erro != OK:
				push_error("captura: nao gravou %s (erro %d)" % [job["saida"], erro])
				ok = false
	quadro.queue_free()
	await get_tree().process_frame
	return ok


## Valida o lote inteiro antes do 1o quadro. Devolve "" se valido, senao a mensagem com a chave e o indice do job.
func _validar_lote(lote: Dictionary) -> String:
	if not (lote.get("modelo") is String) or (lote["modelo"] as String) == "":
		return "chave 'modelo' ausente ou nao e String nao vazia"
	if not (lote.get("jobs") is Array):
		return "chave 'jobs' ausente ou nao e Array"
	var jobs: Array = lote["jobs"] as Array
	for i: int in jobs.size():
		if not (jobs[i] is Dictionary):
			return "job %d: nao e Dictionary" % i
		var job: Dictionary = jobs[i] as Dictionary
		if not _numeros(job.get("tamanho"), 2):
			return "job %d: chave 'tamanho' ausente ou nao e Array de 2 numeros" % i
		if not _numeros(job.get("centro"), 3):
			return "job %d: chave 'centro' ausente ou nao e Array de 3 numeros" % i
		if not _numero(job.get("px")) or float(job["px"]) <= 0.0:
			return "job %d: chave 'px' ausente ou nao e numero > 0" % i
		if not (job.get("saida") is String) or (job["saida"] as String) == "":
			return "job %d: chave 'saida' ausente ou nao e String nao vazia" % i
	return ""


func _numero(valor: Variant) -> bool:
	return valor is int or valor is float


func _numeros(valor: Variant, quantidade: int) -> bool:
	if not (valor is Array) or (valor as Array).size() != quantidade:
		return false
	for item: Variant in valor as Array:
		if not _numero(item):
			return false
	return true


func _job_de_argumentos(a: Dictionary) -> Dictionary:
	return {
		"clipe": a.get("clipe", ""),
		"tempo": float(a.get("tempo", 0.0)),
		"yaw": float(a.get("yaw", 0.0)),
		"pitch": float(a.get("pitch", 38.0)),
		"centro": Array(str(a.get("centro", "0,0,0")).split(",")).map(func(x: String) -> float: return x.to_float()),
		"px": float(a.get("px", 1.0)),
		"tamanho": Array(str(a.get("tamanho", "96x96")).split("x")).map(func(x: String) -> int: return x.to_int()),
		"saida": a["saida"],
	}


## Argumentos de usuario (depois de `--`) como diccionario: `--chave=valor`.
func _argumentos() -> Dictionary:
	var d: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(ARGUMENTO):
			var partes: PackedStringArray = arg.trim_prefix(ARGUMENTO).split("=", true, 1)
			d[partes[0]] = partes[1] if partes.size() > 1 else ""
	return d
