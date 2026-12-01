class_name MontadorGalo
extends RefCounted

# Monta o galo low-poly (f678) so com primitivas (BoxMesh/CylinderMesh), sem modelo importado. Funcao pura dos
# parametros: mesma entrada, mesma arvore (sem RNG, sem estado global). Frente = -Z, chao = y 0.


static func montar(p: ParametrosGalo) -> Node3D:
	var raiz: Node3D = Node3D.new()
	raiz.name = "Galo"
	var base_corpo: float = p.perna_altura
	var topo_corpo: float = base_corpo + p.corpo_altura
	var frente_z: float = -p.corpo_comprimento / 2.0
	var cabeca_z: float = frente_z + p.pescoco_raio
	var topo_pescoco: float = topo_corpo + p.pescoco_altura
	var centro_cabeca_y: float = topo_pescoco + p.cabeca_raio

	_adicionar(raiz, "PernaEsq", _cilindro(p.perna_raio, p.perna_altura), p.cor_perna, Vector3(-p.corpo_largura / 4.0, p.perna_altura / 2.0, 0.0))
	_adicionar(raiz, "PernaDir", _cilindro(p.perna_raio, p.perna_altura), p.cor_perna, Vector3(p.corpo_largura / 4.0, p.perna_altura / 2.0, 0.0))
	_adicionar(raiz, "Corpo", _caixa(Vector3(p.corpo_largura, p.corpo_altura, p.corpo_comprimento)), p.cor_corpo, Vector3(0.0, base_corpo + p.corpo_altura / 2.0, 0.0))
	_adicionar(raiz, "Pescoco", _caixa(Vector3(p.pescoco_raio * 2.0, p.pescoco_altura, p.pescoco_raio * 2.0)), p.cor_corpo, Vector3(0.0, topo_corpo + p.pescoco_altura / 2.0, cabeca_z))
	_adicionar(raiz, "Cabeca", _caixa(Vector3.ONE * p.cabeca_raio * 2.0), p.cor_cabeca, Vector3(0.0, centro_cabeca_y, cabeca_z))
	_adicionar(raiz, "Bico", _caixa(Vector3(p.cabeca_raio, p.cabeca_raio / 2.0, p.bico_comprimento)), p.cor_bico, Vector3(0.0, centro_cabeca_y, cabeca_z - p.cabeca_raio - p.bico_comprimento / 2.0))
	_adicionar(raiz, "Crista", _caixa(Vector3(p.cabeca_raio / 2.0, p.crista_altura, p.cabeca_raio * 2.0)), p.cor_crista, Vector3(0.0, centro_cabeca_y + p.cabeca_raio + p.crista_altura / 2.0, cabeca_z))
	_adicionar(raiz, "Cauda", _caixa(Vector3(p.corpo_largura / 2.0, p.cauda_altura, p.cauda_comprimento)), p.cor_cauda, Vector3(0.0, base_corpo + p.corpo_altura / 2.0 + p.cauda_altura / 2.0, -frente_z + p.cauda_comprimento / 2.0))
	return raiz


static func _caixa(tamanho: Vector3) -> Mesh:
	var malha: BoxMesh = BoxMesh.new()
	malha.size = tamanho
	return malha


static func _cilindro(raio: float, altura: float) -> Mesh:
	var malha: CylinderMesh = CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = 6
	malha.rings = 1
	return malha


static func _adicionar(raiz: Node3D, nome_no: String, malha: Mesh, cor: Color, posicao: Vector3) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = cor
	malha.surface_set_material(0, material)
	var no: MeshInstance3D = MeshInstance3D.new()
	no.name = nome_no
	no.mesh = malha
	no.position = posicao
	raiz.add_child(no)
