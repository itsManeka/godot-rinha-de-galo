extends Node

## Captura local (com janela, nunca `--headless`) de UM quadro da cena da prova: grava `galo_real.png` (o quadro de
## 640x360 ampliado 2x, 1280x720, como aparece na tela) e `galo_4x.png` (o mesmo quadro ampliado 4x, so para
## inspecao) e `composta.png` (close 3/4 | camera do jogo | sprite 2D atual, ver `Composicao.gd`). Uso: `<godot> --path . res://prova/Captura.tscn -- --saida=<pasta>`. A pasta fica fora do repo.

const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const COMPOSICAO: GDScript = preload("res://prova/Composicao.gd")
const ARQUIVO_COMPOSTA: String = "composta.png"
const CODIGO_SEM_SAIDA: int = 2
const FATOR_REAL: int = 2
const FATOR_AMPLIADO: int = 4
const QUADROS_ESPERA: int = 8
const ARGUMENTO_SAIDA: String = "--saida="


func _ready() -> void:
	var pasta: String = argumento_saida(OS.get_cmdline_user_args())
	if pasta == "":
		push_error("uso: Captura.tscn -- --saida=<pasta>")
		get_tree().quit(CODIGO_SEM_SAIDA)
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
	return await _capturar_composta(prova, quadro, pasta)


## Troca para a camera close, espera o render e grava `composta.png` (close | jogo | sprite 2D atual).
func _capturar_composta(prova: Node, quadro_jogo: Image, pasta: String) -> int:
	var close: Camera3D = prova.get_node("Mundo/CameraClose") as Camera3D
	close.make_current()
	for _quadro: int in QUADROS_ESPERA:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var quadro_close: Image = prova.call("imagem_mundo") as Image
	var textura: Texture2D = load(COMPOSICAO.CAMINHO_SPRITE) as Texture2D
	if quadro_close == null or quadro_close.is_empty() or textura == null:
		push_error("close ou sprite 2D indisponivel")
		return 1
	var folha: Image = textura.get_image()
	if folha.is_compressed():
		folha.decompress()
	var erro: Error = gravar_composta(quadro_close, quadro_jogo, folha, pasta)
	if erro != OK:
		push_error("nao gravou composta.png (erro %d)" % erro)
		return 1
	return 0


## Grava `composta.png` em `pasta` (fora do repo: nunca em `res://`, os sprites 2D so sao lidos).
static func gravar_composta(close_mundo: Image, jogo_mundo: Image, folha: Image, pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var composta: Image = COMPOSICAO.compor_gate(close_mundo, jogo_mundo, folha) as Image
	return composta.save_png(pasta.path_join(ARQUIVO_COMPOSTA))
