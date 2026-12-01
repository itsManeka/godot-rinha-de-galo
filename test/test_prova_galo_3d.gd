extends GutTest

# Montagem do galo 3D por codigo (f678 T1): parametros das 3 racas lidos dos .tres reais e arvore montada sem render.

const CAMINHOS: Dictionary = {
	"alto": "res://prova/racas/galo_alto.tres",
	"pesado": "res://prova/racas/galo_pesado.tres",
	"comum": "res://prova/racas/galo_comum.tres",
}
const PARES: Array = [["alto", "pesado"], ["alto", "comum"], ["pesado", "comum"]]


func _params(raca: String) -> ParametrosGalo:
	var p: ParametrosGalo = load(CAMINHOS[raca]) as ParametrosGalo
	assert_not_null(p, "carregou o .tres de %s" % raca)
	return p


func _meshes(no: Node) -> Array[MeshInstance3D]:
	var achados: Array[MeshInstance3D] = []
	for filho in no.get_children():
		if filho is MeshInstance3D:
			achados.append(filho as MeshInstance3D)
	return achados


func _assinatura(no: Node3D) -> Array[String]:
	var linhas: Array[String] = []
	for filho in no.get_children():
		var f3: Node3D = filho as Node3D
		var tamanho: Vector3 = Vector3.ZERO
		if f3 is MeshInstance3D:
			tamanho = (f3 as MeshInstance3D).mesh.get_aabb().size
		linhas.append("%s|%s|%s" % [f3.name, f3.position, tamanho])
	return linhas


func test_C138_tres_das_3_racas_diferem_em_altura_e_largura_do_corpo() -> void:
	for par: Array in PARES:
		var a: ParametrosGalo = _params(par[0])
		var b: ParametrosGalo = _params(par[1])
		assert_ne(a.corpo_altura, b.corpo_altura, "altura do corpo igual em %s e %s" % [par[0], par[1]])
		assert_ne(a.corpo_largura, b.corpo_largura, "largura do corpo igual em %s e %s" % [par[0], par[1]])


func test_C139_montar_cada_tres_devolve_malhas_nao_vazias() -> void:
	for raca: String in CAMINHOS:
		var no: Node3D = MontadorGalo.montar(_params(raca))
		autofree(no)
		assert_true(no is Node3D, "montar devolve Node3D (%s)" % raca)
		var malhas: Array[MeshInstance3D] = _meshes(no)
		assert_gt(malhas.size(), 0, "galo %s tem MeshInstance3D" % raca)
		for m in malhas:
			assert_not_null(m.mesh, "mesh nulo em %s/%s" % [raca, m.name])
			assert_gt(m.mesh.get_surface_count(), 0, "malha vazia em %s/%s" % [raca, m.name])
			var tam: Vector3 = m.mesh.get_aabb().size
			assert_true(tam.x > 0.0 and tam.y > 0.0 and tam.z > 0.0, "malha degenerada em %s/%s: %s" % [raca, m.name, tam])


func test_montar_com_parametros_padrao_tambem_monta() -> void:
	var no: Node3D = MontadorGalo.montar(ParametrosGalo.new())
	autofree(no)
	assert_gt(_meshes(no).size(), 0, "padrao do Resource monta malhas")


func test_C140_montar_2x_o_mesmo_tres_da_arvores_equivalentes() -> void:
	for raca: String in CAMINHOS:
		var p: ParametrosGalo = _params(raca)
		var a: Node3D = MontadorGalo.montar(p)
		var b: Node3D = MontadorGalo.montar(p)
		autofree(a)
		autofree(b)
		assert_eq(a.get_child_count(), b.get_child_count(), "mesma contagem de filhos (%s)" % raca)
		assert_eq(_assinatura(a), _assinatura(b), "arvores diferem entre 2 montagens (%s)" % raca)
