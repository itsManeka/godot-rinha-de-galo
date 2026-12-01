extends GutTest

# Helpers puros da captura da prova 3D pixelado (f678 T4): imagens sinteticas em memoria, sem renderer.


func test_C148_caminho_de_saida_recusa_ausente_ou_vazio_sem_cair_em_res() -> void:
	var ausente: Dictionary = Captura.caminho_saida(PackedStringArray([]), "")
	assert_false(ausente["ok"], "sem --saida deve ser recusado")
	assert_string_contains(ausente["erro"], "obrigatorio", "ausente sem mensagem de obrigatorio")
	assert_eq(ausente["caminho"], "", "ausente nao pode devolver caminho")
	var vazio: Dictionary = Captura.caminho_saida(PackedStringArray(["--saida="]), "")
	assert_false(vazio["ok"], "--saida= vazio deve ser recusado")
	assert_string_contains(vazio["erro"], "obrigatorio", "vazio sem mensagem de obrigatorio")
	assert_eq(vazio["caminho"], "", "vazio nao pode devolver caminho (nem res://)")
	var espacos: Dictionary = Captura.caminho_saida(PackedStringArray(["--saida=   "]), "")
	assert_string_contains(espacos["erro"], "obrigatorio", "so espacos conta como vazio")
	var res: Dictionary = Captura.caminho_saida(PackedStringArray(["--saida=res://evidencias"]), "")
	assert_false(res["ok"], "res:// deve ser recusado")
	var relativo: Dictionary = Captura.caminho_saida(PackedStringArray(["--saida=evidencias"]), "")
	assert_false(relativo["ok"], "caminho relativo deve ser recusado")
	var dentro: Dictionary = Captura.caminho_saida(PackedStringArray(["--saida=D:/repo/sub"]), "D:/repo")
	assert_false(dentro["ok"], "caminho dentro do repo deve ser recusado")
	var bom: Dictionary = Captura.caminho_saida(PackedStringArray(["--outro=1", "--saida=D:/fora/evid"]), "D:/repo")
	assert_true(bom["ok"], "caminho absoluto fora do repo deve passar")
	assert_eq(bom["caminho"], "D:/fora/evid", "caminho devolvido diferente do argumento")


func test_C149_ampliar_4x_vira_4n_por_4m_com_bloco_igual_ao_pixel() -> void:
	var img: Image = Image.create_empty(3, 2, false, Image.FORMAT_RGBA8)
	for y: int in 2:
		for x: int in 3:
			img.set_pixel(x, y, Color8(10 + x * 40, 10 + y * 90, 7 + x + y, 255))
	var grande: Image = Captura.ampliar(img, 4)
	assert_eq(grande.get_width(), 12, "largura 4x diferente de 4N")
	assert_eq(grande.get_height(), 8, "altura 4x diferente de 4M")
	var divergentes: int = 0
	for y: int in 2:
		for x: int in 3:
			for dy: int in 4:
				for dx: int in 4:
					if grande.get_pixel(x * 4 + dx, y * 4 + dy) != img.get_pixel(x, y):
						divergentes += 1
	assert_eq(divergentes, 0, "pixels do 4x diferentes do bloco do pixel 1x (Nearest)")
	assert_eq(img.get_width(), 3, "o original nao pode mudar de tamanho")


func test_C150_rotacao_tem_n_quadros_de_0_ate_menos_de_360_com_passo_constante() -> void:
	for n: int in [12, 8]:
		var angulos: PackedFloat32Array = Captura.angulos_rotacao(n)
		assert_eq(angulos.size(), n, "numero de quadros diferente de N")
		assert_eq(angulos[0], 0.0, "primeiro angulo deve ser 0")
		assert_lt(angulos[n - 1], 360.0, "ultimo angulo repete 360 == 0")
		var passo: float = 360.0 / float(n)
		var fora_do_passo: int = 0
		for i: int in range(1, n):
			if absf((angulos[i] - angulos[i - 1]) - passo) > 0.001:
				fora_do_passo += 1
		assert_eq(fora_do_passo, 0, "passo da rotacao nao e constante")


func test_C151_silhueta_pinta_alfa_positivo_de_cor_unica_e_mantem_transparente() -> void:
	var img: Image = Image.create_empty(3, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color8(200, 10, 10, 255))
	img.set_pixel(1, 0, Color8(10, 200, 10, 80))
	img.set_pixel(2, 0, Color8(10, 10, 200, 0))
	var cor: Color = Color8(51, 102, 153, 255)
	var sil: Image = Captura.silhueta(img, cor)
	assert_eq(sil.get_pixel(0, 0), cor, "pixel opaco nao virou a cor solida")
	assert_eq(sil.get_pixel(1, 0), cor, "pixel semitransparente nao virou a cor solida")
	assert_eq(sil.get_pixel(2, 0).a, 0.0, "pixel transparente deixou de ser transparente")
	assert_eq(img.get_pixel(0, 0), Color8(200, 10, 10, 255), "o original nao pode mudar")


func test_C152_nomes_de_arquivo_sao_deterministicos_e_sem_timestamp() -> void:
	var primeira: PackedStringArray = Captura.nomes(12, 8)
	var segunda: PackedStringArray = Captura.nomes(12, 8)
	assert_eq(primeira, segunda, "duas chamadas deram listas diferentes")
	assert_eq(primeira.size(), 94, "47 quadros x (1x + 4x)")
	assert_eq(primeira[0], "rotacao_00_1x.png", "primeiro nome mudou")
	assert_eq(primeira[1], "rotacao_00_4x.png", "segundo nome mudou")
	var regex: RegEx = RegEx.create_from_string("^[a-z_]+(_[0-9]{2})?_[14]x\\.png$")
	var vistos: Dictionary = {}
	var invalidos: int = 0
	for arquivo: String in primeira:
		if regex.search(arquivo) == null:
			invalidos += 1
		vistos[arquivo] = true
	assert_eq(invalidos, 0, "nome fora do padrao fixo (digitos de data/hora)")
	assert_eq(vistos.size(), primeira.size(), "ha nomes repetidos")


func test_montar_grade_poe_quadros_em_ordem_de_leitura() -> void:
	var quadros: Array[Image] = []
	for i: int in 5:
		var q: Image = Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
		q.fill(Color8(i * 40, 0, 0, 255))
		quadros.append(q)
	var grade: Image = Captura.montar_grade(quadros, 3)
	assert_eq(grade.get_width(), 6, "largura da grade")
	assert_eq(grade.get_height(), 4, "altura da grade (2 linhas)")
	assert_eq(grade.get_pixel(4, 0), Color8(80, 0, 0, 255), "quadro 2 na 3a coluna")
	assert_eq(grade.get_pixel(0, 2), Color8(120, 0, 0, 255), "quadro 3 na 2a linha")
