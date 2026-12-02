extends Node

## Captura local (com janela, nunca `--headless`) de UM quadro da cena da prova: grava `galo_real.png` (o quadro de
## 640x360 ampliado 2x, 1280x720, como aparece na tela) e `galo_4x.png` (o mesmo quadro ampliado 4x, so para
## inspecao), `rotacao_real.png`/`rotacao_4x.png` (rotacao 360, ver `Montagem.gd`) e `composta.png` (close 3/4 | camera do jogo | sprite 2D atual, ver `Composicao.gd`) e `andar_*`/`golpe_*` (real e 4x, dois lados). Uso: `<godot> --path . res://prova/Captura.tscn -- --saida=<pasta>`. A pasta fica fora do repo.

const PROVA: PackedScene = preload("res://prova/Prova.tscn")
const COMPOSICAO: GDScript = preload("res://prova/Composicao.gd")
const MONTAGEM: GDScript = preload("res://prova/Montagem.gd")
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
	var codigo_rotacao: int = await _capturar_rotacao(prova, pasta)
	if codigo_rotacao != 0:
		return codigo_rotacao
	var codigo_composta: int = await _capturar_composta(prova, quadro, pasta)
	if codigo_composta != 0:
		return codigo_composta
	return await _capturar_animacoes(prova, pasta)


## Andar e golpe (T5): cada clip e amostrado em `QUADROS_ANIMACAO` instantes do `AnimationPlayer` (camera do jogo e
## material da prova intactos) com o galo no lado direito (clip como esta) e no esquerdo (o mesmo clip, no espelhado
## em X); grava `<clip>_real.png` e `<clip>_4x.png` com os quadros do direito e depois os do esquerdo.
func _capturar_animacoes(prova: Node, pasta: String) -> int:
	var reprodutor: AnimationPlayer = prova.call("reprodutor") as AnimationPlayer
	if reprodutor == null:
		push_error("galo sem AnimationPlayer: o .glb perdeu as animacoes?")
		return 1
	var camera: Camera3D = prova.get_node("Mundo/Camera") as Camera3D
	camera.make_current()
	var ponto: Node3D = prova.get_node("Mundo/PontoGalo") as Node3D
	for clip: String in MONTAGEM.CLIPS:
		if not reprodutor.has_animation(clip):
			push_error("clip %s ausente do .glb" % clip)
			return 1
		var duracao: float = reprodutor.get_animation(clip).length
		var quadros: Array[Image] = []
		for lado: String in MONTAGEM.LADOS:
			ponto.scale = MONTAGEM.escala_do_lado(lado)
			reprodutor.play(MONTAGEM.clip_do_lado(clip, lado))
			for instante: float in MONTAGEM.tempos(duracao, MONTAGEM.QUADROS_ANIMACAO):
				reprodutor.seek(instante, true)
				reprodutor.pause()
				for _quadro: int in QUADROS_ESPERA:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var imagem: Image = prova.call("imagem_mundo") as Image
				if imagem == null or imagem.is_empty():
					push_error("quadro vazio (%s, %s, %s s)" % [clip, lado, instante])
					return 1
				quadros.append(imagem)
		var erro: Error = gravar_animacao(clip, quadros, pasta)
		if erro != OK:
			push_error("nao gravou a montagem de %s (erro %d)" % [clip, erro])
			return 1
	ponto.scale = Vector3.ONE
	reprodutor.stop()
	return 0


## Grava as montagens do clip em `pasta` (fora do repo: nunca em `res://`): `<clip>_real.png` (quadros 640x360 como
## renderizados) e `<clip>_4x.png` (cada quadro 4x maior), em grade de `MONTAGEM.COLUNAS` colunas.
static func gravar_animacao(clip: String, quadros: Array[Image], pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var real: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_REAL) as Image
	var erro: Error = real.save_png(pasta.path_join(clip + MONTAGEM.SUFIXO_REAL))
	if erro != OK:
		return erro
	var grande: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_AMPLIADO) as Image
	return grande.save_png(pasta.path_join(clip + MONTAGEM.SUFIXO_AMPLIADO))


## Gira o galo (via `PontoGalo`, camera do jogo e material da prova intactos) um angulo por quadro e grava as duas
## montagens da rotacao 360 (`rotacao_real.png` e `rotacao_4x.png`). Devolve o galo ao angulo 0 no fim.
func _capturar_rotacao(prova: Node, pasta: String) -> int:
	var ponto: Node3D = prova.get_node("Mundo/PontoGalo") as Node3D
	var quadros: Array[Image] = []
	for angulo: float in MONTAGEM.angulos(MONTAGEM.QUADROS):
		ponto.rotation_degrees.y = angulo
		for _quadro: int in QUADROS_ESPERA:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var imagem: Image = prova.call("imagem_mundo") as Image
		if imagem == null or imagem.is_empty():
			push_error("quadro da rotacao vazio (angulo %s)" % angulo)
			return 1
		quadros.append(imagem)
	ponto.rotation_degrees.y = 0.0
	var erro: Error = gravar_rotacao(quadros, pasta)
	if erro != OK:
		push_error("nao gravou a rotacao (erro %d)" % erro)
		return 1
	return 0


## Grava as montagens da rotacao em `pasta` (fora do repo: nunca em `res://`): tamanho real (quadros 640x360 como
## renderizados) e 4x (cada quadro 4x maior; a grade cresce na mesma proporcao).
static func gravar_rotacao(quadros: Array[Image], pasta: String) -> Error:
	if pasta.begins_with("res://"):
		return ERR_UNAUTHORIZED
	var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
	if erro_pasta != OK:
		return erro_pasta
	var real: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_REAL) as Image
	var erro: Error = real.save_png(pasta.path_join(MONTAGEM.ARQUIVO_REAL))
	if erro != OK:
		return erro
	var grande: Image = MONTAGEM.montar_ampliada(quadros, MONTAGEM.COLUNAS, MONTAGEM.FATOR_AMPLIADO) as Image
	return grande.save_png(pasta.path_join(MONTAGEM.ARQUIVO_AMPLIADO))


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
