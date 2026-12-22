extends Control

## Cena de falas da campanha: mostra `Global.falas_pendentes` uma a uma e abre `Global.cena_apos_falas` depois da
## ultima. Toque em qualquer lugar, Enter ou Espaco avancam; "Pular" vai direto ao destino. A fala `QUEM: texto` mostra
## o nome em destaque; sem nome e narracao. Montada por codigo com o kit atual; retrato de quem fala depende de arte.

const AREA_PLACA: Rect2 = Rect2(24.0, 150.0, 432.0, 96.0)
const AREA_QUEM: Rect2 = Rect2(40.0, 160.0, 400.0, 14.0)
const AREA_TEXTO: Rect2 = Rect2(40.0, 178.0, 400.0, 44.0)
const AREA_TEXTO_NARRACAO: Rect2 = Rect2(40.0, 166.0, 400.0, 56.0)
const AREA_DICA: Rect2 = Rect2(40.0, 228.0, 400.0, 12.0)
const AREA_PULAR: Rect2 = Rect2(384.0, 12.0, 72.0, 34.0)
const AREA_CONTADOR: Rect2 = Rect2(24.0, 20.0, 120.0, 14.0)
const COR_FUNDO: Color = Color("17090a")
const TEXTO_DICA: String = "toque para continuar"
const ROTULO_PULAR: String = "Pular"

var falas: PackedStringArray = []
var indice: int = 0
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var rotulo_quem: Label = null
var rotulo_texto: Label = null
var rotulo_contador: Label = null
var botao_avancar: Button = null
var botao_pular: Button = null


func _ready() -> void:
	falas = Global.falas_pendentes
	PecasUI.fundo(self, COR_FUNDO)
	# Botao invisivel do tamanho da tela: o toque em qualquer lugar avanca e o foco recebe Enter/Espaco
	botao_avancar = Button.new()
	botao_avancar.name = "Avancar"
	botao_avancar.flat = true
	botao_avancar.size = PecasUI.QUADRO
	botao_avancar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	botao_avancar.pressed.connect(avancar)
	add_child(botao_avancar)
	PecasUI.placa(self, AREA_PLACA)
	rotulo_quem = PecasUI.rotulo_placa(self, "", AREA_QUEM)
	rotulo_texto = PecasUI.rotulo_placa(self, "", AREA_TEXTO, true)
	var dica: Label = PecasUI.rotulo_placa(self, TEXTO_DICA, AREA_DICA)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dica.modulate = Color(1.0, 1.0, 1.0, 0.6)
	rotulo_contador = PecasUI.rotulo(self, "", AREA_CONTADOR)
	botao_pular = PecasUI.botao(self, ROTULO_PULAR, AREA_PULAR)
	botao_pular.name = "Pular"
	botao_pular.pressed.connect(concluir)
	GameState.publicar(PonteEstado.FASE_DIALOGO)
	if falas.is_empty():
		concluir.call_deferred()
		return
	_mostrar()
	botao_avancar.grab_focus.call_deferred()


func avancar() -> void:
	indice += 1
	if indice >= falas.size():
		concluir()
		return
	_mostrar()


func concluir() -> void:
	var destino: String = Global.cena_apos_falas
	Global.falas_pendentes = PackedStringArray()
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)


func _mostrar() -> void:
	var partes: Dictionary = Campanha.fala(falas[indice])
	var quem: String = partes["quem"]
	rotulo_quem.text = quem
	rotulo_quem.visible = quem != ""
	var area: Rect2 = AREA_TEXTO if quem != "" else AREA_TEXTO_NARRACAO
	rotulo_texto.position = area.position
	rotulo_texto.size = area.size
	rotulo_texto.text = partes["texto"]
	rotulo_contador.text = "%d/%d" % [indice + 1, falas.size()]
