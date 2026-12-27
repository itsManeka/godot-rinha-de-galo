class_name CartaoPosJogo
extends Control

## Cartao do mapa depois do fim da historia: o que falta colecionar numa linha e os quatro lugares que abriram
## (fliperama, Sindicato, ninhal e o evento no ar), cada um com o rosto de quem cuida dele.

signal escolhido(destino: String)

const FLIPERAMA: String = "Fliperama"
const SINDICATO: String = "Sindicato"
const NINHAL: String = "Ninhal"
const EVENTO: String = "Evento"
const TEXTO_RESUMO: String = "Coroas %d/%d · Álbum %d/%d · Relíquias %d/%d"
## [nome do no, rotulo, quem (retrato)]; quem vazio = o foguete do marco.
const LUGARES: Array[Array] = [
	[FLIPERAMA, "Fliperama", "WENDEL"],
	[SINDICATO, "Sindicato", "FISCAL GALDINO"],
	[NINHAL, "Ninhal", "WILK"],
	[EVENTO, "Galáctico", ""],
]
const AREA_RESUMO: Rect2 = Rect2(14.0, 174.0, 352.0, 16.0)
const TAMANHO_LUGAR: Vector2 = Vector2(84.0, 72.0)
const LUGAR_X0: float = 12.0
const LUGAR_PASSO: float = 90.0
const LUGAR_Y: float = 192.0

var botoes: Dictionary = {}
var rotulo_resumo: Label = null


func _init() -> void:
	name = "CartaoPosJogo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	rotulo_resumo = PecasUI.rotulo_placa(self, resumo(), AREA_RESUMO)
	rotulo_resumo.name = "Resumo"
	for i: int in LUGARES.size():
		_monta_lugar(LUGARES[i], Vector2(LUGAR_X0 + LUGAR_PASSO * float(i), LUGAR_Y))


static func resumo() -> String:
	var album: Vector2i = AlbumRacas.contagem_total(Dados.racas_do_plantel())
	return TEXTO_RESUMO % [
		Dados.coroas().size(), PosJogo.COROAS.size(), album.x, album.y, Dados.reliquias().size(), Reliquias.TOTAL,
	]


func _monta_lugar(lugar: Array, canto: Vector2) -> void:
	var id: String = lugar[0]
	PecasUI.faixa(self, Rect2(canto, TAMANHO_LUGAR), Color("3a2b40"))
	var quem: String = lugar[2]
	if quem == "":
		var marco: Texture2D = ArtePosJogo.textura("marco_circuito_galactico")
		PecasUI.imagem(self, marco, canto + Vector2((TAMANHO_LUGAR.x - 34.0) / 2.0, 6.0)).name = "Foguete"
	else:
		var folha: Texture2D = Retratos.folha(quem)
		PecasUI.imagem(
			self, Retratos.quadro(folha, 0), canto + Vector2((TAMANHO_LUGAR.x - 48.0) / 2.0, 6.0), Vector2(48.0, 48.0)
		)
	PecasUI.rotulo(
		self, str(lugar[1]), Rect2(canto + Vector2(0.0, 55.0), Vector2(TAMANHO_LUGAR.x, 14.0)), HORIZONTAL_ALIGNMENT_CENTER
	)
	var alvo: Button = PecasUI.alvo(self, Rect2(canto, TAMANHO_LUGAR))
	alvo.name = id
	alvo.pressed.connect(func() -> void: escolhido.emit(id))
	botoes[id] = alvo
