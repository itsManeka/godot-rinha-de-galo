extends GutTest

# Defeito 4 do playtest (#69): na oferta do tigrinho nada do que precisa ser lido pode se cobrir. Os retangulos da arte
# (titulo, "SALDO" e o valor) sao medidos no fundo; o resto e medido nos nos reais, depois do autowrap.

const NOTIF := preload("res://campanha/Notificacao.gd")
const CENA: PackedScene = preload("res://campanha/Notificacao.tscn")
const PASTA_BAIRROS: String = "res://dados/campanha/bairros/"
const ARTE: Dictionary = {
	"titulo": Rect2(198.0, 25.0, 86.0, 14.0),
	"SALDO": Rect2(213.0, 120.0, 56.0, 14.0),
	"valor": Rect2(176.0, 137.0, 130.0, 32.0),
}
const QUADRO: Rect2 = Rect2(0.0, 0.0, 480.0, 270.0)
const AREA_UNICA: Rect2 = Rect2(8.0, 150.0, 464.0, 44.0)

var _cenas: Array[String] = []
var _oferta: PackedStringArray = []
var _unico: String = ""


func before_each() -> void:
	_oferta = Global.oferta_pendente.duplicate()
	_unico = Global.oferta_unico_botao
	Global.oferta_unico_botao = ""
	_cenas.clear()


func after_each() -> void:
	Global.oferta_pendente = _oferta
	Global.oferta_unico_botao = _unico


func _registra_cena(cena: String) -> void:
	_cenas.append(cena)


func _bairros() -> Array[BairroDef]:
	var saida: Array[BairroDef] = []
	for arq: String in DirAccess.get_files_at(PASTA_BAIRROS):
		if arq.ends_with(".tres"):
			saida.append(load(PASTA_BAIRROS + arq) as BairroDef)
	return saida


# [nome, [texto, reacao]] de toda oferta de botao duplo, mais a oferta sem reacao (usa `REACAO_PADRAO`)
func _ofertas_duplas() -> Array:
	var saida: Array = []
	for bairro: BairroDef in _bairros():
		if bairro.oferta_tigrinho.size() > 0 and bairro.unico_botao == "":
			saida.append([bairro.resource_path.get_file(), bairro.oferta_tigrinho])
	assert_gte(saida.size(), 3, "premissa: os bairros com oferta foram lidos")
	var mais_longa: String = ""
	for item: Array in saida:
		var texto: String = (item[1] as PackedStringArray)[0]
		if texto.length() > mais_longa.length():
			mais_longa = texto
	saida.append(["REACAO_PADRAO", PackedStringArray([mais_longa])])
	return saida


func _monta(oferta: PackedStringArray) -> Control:
	Global.oferta_pendente = oferta
	var tela: Control = CENA.instantiate() as Control
	tela.trocar_cena = Callable(self, "_registra_cena")
	add_child_autofree(tela)
	return tela


func _confere_sem_cruzamento(tela: Control, caso: String) -> void:
	var rects: Dictionary = ARTE.duplicate()
	rects["faixa da oferta"] = NOTIF.AREA_OFERTA.grow(2.0)
	rects["texto da oferta"] = (tela.get("rotulo_oferta") as Label).get_global_rect()
	rects["Recusar"] = (tela.get("botao_recusar") as Button).get_global_rect()
	var aceitar: Button = tela.get("botao_aceitar") as Button
	if aceitar.visible:
		rects["DOBRAR"] = aceitar.get_global_rect()
	var reacao: Label = tela.get("rotulo_reacao") as Label
	if reacao.visible:
		rects["reacao"] = reacao.get_global_rect()
	var cruzados: Array[String] = []
	var fora: Array[String] = []
	var nomes: Array = rects.keys()
	for i: int in nomes.size():
		var a: Rect2 = rects[nomes[i]]
		if not QUADRO.encloses(a):
			fora.append("%s %s" % [nomes[i], a])
		for j: int in range(i + 1, nomes.size()):
			# O texto da oferta mora dentro da propria faixa: e o unico par que se cobre de proposito
			if nomes[i] == "faixa da oferta" and nomes[j] == "texto da oferta":
				continue
			if a.intersects(rects[nomes[j]]):
				cruzados.append("%s x %s" % [nomes[i], nomes[j]])
	assert_eq(", ".join(PackedStringArray(cruzados)), "", "%s: cruzamentos" % caso)
	assert_eq(", ".join(PackedStringArray(fora)), "", "%s: fora do quadro" % caso)


func test_c2432_nada_obrigatorio_se_cruza_em_nenhum_estado_de_nenhuma_oferta() -> void:
	for item: Array in _ofertas_duplas():
		var tela: Control = _monta(item[1])
		await wait_process_frames(2)
		_confere_sem_cruzamento(tela, "%s inicial" % item[0])
		for tentativa: int in NOTIF.TENTATIVAS:
			tela.call("tentar_aceitar")
			await wait_process_frames(2)
			assert_true((tela.get("rotulo_reacao") as Label).visible, "%s: a reacao aparece" % item[0])
			_confere_sem_cruzamento(tela, "%s tentativa %d" % [item[0], tentativa + 1])
		tela.visible = false


func test_c2433_a_oferta_mais_longa_cabe_na_faixa_e_a_reacao_mais_longa_no_quadro() -> void:
	var longa: String = ""
	var reacoes: PackedStringArray = NOTIF.REACOES_DE_FUGA.duplicate()
	reacoes.append(NOTIF.REACAO_PADRAO)
	for item: Array in _ofertas_duplas():
		var oferta: PackedStringArray = item[1]
		if oferta[0].length() > longa.length():
			longa = oferta[0]
		if oferta.size() > 1:
			reacoes.append(oferta[1])
	var tela: Control = _monta(PackedStringArray([longa]))
	await wait_process_frames(2)
	var rotulo: Label = tela.get("rotulo_oferta") as Label
	assert_lte(rotulo.size.y, 28.0, "a oferta mais longa nao passa de 28 px")
	assert_lte(rotulo.get_minimum_size().y, 28.0, "o texto quebrado cabe nos 28 px")
	assert_eq(rotulo.get_visible_line_count(), rotulo.get_line_count(), "nenhuma linha cortada")
	var reacao: Label = tela.get("rotulo_reacao") as Label
	reacao.visible = true
	for texto: String in reacoes:
		reacao.text = texto
		await wait_process_frames(2)
		var rect: Rect2 = reacao.get_global_rect()
		assert_true(rect.position.x >= 0.0 and rect.end.x <= QUADRO.end.x, "reacao na largura do quadro: %s" % texto)


func test_c2434_botao_unico_mantem_a_area_antiga_e_a_oferta_seguinte_usa_a_nova() -> void:
	var torre: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "torre_tigrinho")
	assert_eq(torre.unico_botao, "Desinstalar", "premissa: o fim da historia tem um botao so")
	Global.oferta_unico_botao = torre.unico_botao
	var unica: Control = _monta(torre.oferta_tigrinho)
	await wait_process_frames(2)
	var rotulo: Label = unica.get("rotulo_oferta") as Label
	assert_eq(rotulo.get_global_rect(), AREA_UNICA, "botao unico: a oferta fica onde estava")
	var recusar: Button = unica.get("botao_recusar") as Button
	assert_eq(recusar.position, Vector2(165.0, 206.0), "botao unico: Desinstalar no meio, em y 206")
	unica.visible = false
	Global.oferta_unico_botao = ""
	var normal: Control = _monta(PackedStringArray(["OFERTA"]))
	await wait_process_frames(2)
	var rotulo_normal: Label = normal.get("rotulo_oferta") as Label
	assert_eq(rotulo_normal.get_global_rect(), Rect2(8.0, 173.0, 464.0, 28.0), "oferta normal: area nova")


func test_c2435_na_terceira_tentativa_o_botao_some_sem_aceitar_e_segue_em_button_down() -> void:
	var tela: Control = _monta(PackedStringArray(["OFERTA", "REACAO"]))
	var botao: Button = tela.get("botao_aceitar") as Button
	assert_true(botao.button_down.is_connected(Callable(tela, "tentar_aceitar")), "DOBRAR! segue em button_down")
	for _i: int in NOTIF.TENTATIVAS:
		botao.button_down.emit()
	assert_false(botao.visible, "o botao some")
	assert_true(botao.disabled, "o botao fica desabilitado")
	assert_eq(_cenas.size(), 0, "aceitar nunca troca de cena")
