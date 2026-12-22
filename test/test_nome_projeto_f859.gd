extends GutTest

const NOME_FINAL := "Super Galo Fighter Alpha Zero"


func test_nome_do_projeto_e_o_nome_final() -> void:
	var nome: String = str(ProjectSettings.get_setting("application/config/name", ""))
	assert_eq(nome, NOME_FINAL, "application/config/name deve ser o nome final do jogo")


func test_nome_do_projeto_nao_tem_nome_antigo_nem_provisorio() -> void:
	var nome: String = str(ProjectSettings.get_setting("application/config/name", ""))
	assert_false(nome.contains("Rinha de Galo"), "nome do projeto nao pode ser o antigo")
	assert_false(nome.contains("provisorio"), "nome do projeto nao pode ser provisorio")
