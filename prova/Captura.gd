extends Node

## Captura local (com janela, nunca `--headless`) de UM quadro da cena da prova: grava `galo_real.png` (o quadro de
## 640x360 ampliado 2x, 1280x720, como aparece na tela) e `galo_4x.png` (o mesmo quadro ampliado 4x, so para
## inspecao). Uso: `<godot> --path . res://prova/Captura.tscn -- --saida=<pasta>`. A pasta fica fora do repo.

const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const FATOR_REAL: int = 2
const FATOR_AMPLIADO: int = 4
const QUADROS_ESPERA: int = 8
const ARGUMENTO_SAIDA: String = "--saida="


func _ready() -> void:
	var pasta: String = argumento_saida(OS.get_cmdline_user_args())
	if pasta == "":
		push_error("uso: Captura.tscn -- --saida=<pasta>")
		get_tree().quit(2)
		return
	var codigo: int = await _capturar(pasta)
	get_tree().quit(codigo)


## Valor de `--saida=<pasta>` nos argumentos de usuario; vazio se ausente.
static func argumento_saida(argumentos: PackedStringArray) -> String:
	for argumento: String in argumentos:
		if argumento.begins_with(ARGUMENTO_SAIDA):
			return argumento.trim_prefix(ARGUMENTO_SAIDA)
	return ""


## Copia da imagem ampliada `fator` vezes com filtro linear (a original nao muda).
static func ampliar(imagem: Image, fator: int) -> Image:
	var copia: Image = imagem.duplicate() as Image
	copia.resize(imagem.get_width() * fator, imagem.get_height() * fator, Image.INTERPOLATE_BILINEAR)
	return copia


func _capturar(pasta: String) -> int:
	var prova: Node = PROVA.instantiate()
	add_child(prova)
	for _quadro: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var quadro: Image = prova.call("imagem_mundo") as Image
	if quadro == null or quadro.is_empty():
		push_error("quadro vazio: sem GPU/janela?")
		return 1
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		push_error("nao criou a pasta %s (erro %d)" % [pasta, erro_pasta])
		return 1
	var destinos: Dictionary = {"galo_real.png": FATOR_REAL, "galo_4x.png": FATOR_AMPLIADO}
	for arquivo: String in destinos:
		var erro: Error = ampliar(quadro, destinos[arquivo] as int).save_png(pasta.path_join(arquivo))
		if erro != OK:
			push_error("nao gravou %s (erro %d)" % [arquivo, erro])
			return 1
	return 0
