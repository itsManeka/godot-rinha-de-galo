extends GutTest

# Pose procedural do galo 3D (f678 T3): funcao pura fase -> pose, sem render nem AnimationPlayer.

const PARTES_ESPERADAS: PackedStringArray = ["PernaEsq", "PernaDir", "Corpo", "Pescoco", "Cabeca", "Bico", "Crista", "Cauda"]


func _igual(a: Dictionary, b: Dictionary, msg: String) -> void:
	for nome: String in PoseGalo.PARTES:
		var pa: Dictionary = a[nome]
		var pb: Dictionary = b[nome]
		assert_true((pa["posicao"] as Vector3).is_equal_approx(pb["posicao"] as Vector3), "%s: posicao de %s" % [msg, nome])
		assert_true((pa["rotacao"] as Vector3).is_equal_approx(pb["rotacao"] as Vector3), "%s: rotacao de %s" % [msg, nome])


func _igual_parte(pa: Dictionary, pb: Dictionary, msg: String) -> void:
	assert_true((pa["posicao"] as Vector3).is_equal_approx(pb["posicao"] as Vector3), "%s: posicao" % msg)
	assert_true((pa["rotacao"] as Vector3).is_equal_approx(pb["rotacao"] as Vector3), "%s: rotacao" % msg)


func _tem_nan(pose: Dictionary) -> bool:
	for nome: String in PoseGalo.PARTES:
		var pa: Dictionary = pose[nome]
		for v: Vector3 in [pa["posicao"] as Vector3, pa["rotacao"] as Vector3]:
			if is_nan(v.x) or is_nan(v.y) or is_nan(v.z):
				return true
	return false


func _espelho_de(parte: Dictionary) -> Dictionary:
	var pos: Vector3 = parte["posicao"]
	var rot: Vector3 = parte["rotacao"]
	return {"posicao": Vector3(-pos.x, pos.y, pos.z), "rotacao": Vector3(rot.x, -rot.y, -rot.z)}


func _cabeca_z(pose: Dictionary) -> float:
	var cabeca: Dictionary = pose["Cabeca"]
	return (cabeca["posicao"] as Vector3).z


func test_pose_cobre_as_8_partes_do_montador() -> void:
	var andar: Dictionary = PoseGalo.pose_andar(0.25)
	var golpe: Dictionary = PoseGalo.pose_golpe(0.25)
	assert_eq(PoseGalo.PARTES.size(), 8, "8 partes na lista")
	for nome: String in PARTES_ESPERADAS:
		assert_true(PoseGalo.PARTES.has(nome), "parte %s na lista" % nome)
		assert_true(andar.has(nome), "andar tem %s" % nome)
		assert_true(golpe.has(nome), "golpe tem %s" % nome)


func test_fase_zero_e_repouso_sem_deslocamento() -> void:
	var zero: Dictionary = PoseGalo.pose_andar(0.0)
	var repouso_zero: Dictionary = PoseGalo.pose_golpe(0.0)
	for nome: String in PoseGalo.PARTES:
		var pa: Dictionary = zero[nome]
		var pg: Dictionary = repouso_zero[nome]
		assert_true((pa["posicao"] as Vector3).is_equal_approx(Vector3.ZERO), "andar 0 sem posicao em %s" % nome)
		assert_true((pa["rotacao"] as Vector3).is_equal_approx(Vector3.ZERO), "andar 0 sem rotacao em %s" % nome)
		assert_true((pg["posicao"] as Vector3).is_equal_approx(Vector3.ZERO), "golpe 0 sem posicao em %s" % nome)
		assert_true((pg["rotacao"] as Vector3).is_equal_approx(Vector3.ZERO), "golpe 0 sem rotacao em %s" % nome)


# C141 [mutacao] andar: pose(0) == pose(1) em todos os campos (ciclo fecha)
func test_C141_andar_fecha_o_ciclo() -> void:
	_igual(PoseGalo.pose_andar(0.0), PoseGalo.pose_andar(1.0), "andar 0 x 1")
	var meio: Dictionary = PoseGalo.pose_andar(0.25)
	var perna: Dictionary = meio["PernaEsq"]
	assert_false((perna["rotacao"] as Vector3).is_equal_approx(Vector3.ZERO), "andar mexe a perna em 0.25")


# C142 [mutacao] golpe: pose(0) == pose(1) == repouso e existe fase intermediaria com pico, nao monotonico
func test_C142_golpe_tem_pico_e_volta_ao_repouso() -> void:
	var repouso: Dictionary = PoseGalo.pose_golpe(0.0)
	_igual(repouso, PoseGalo.pose_golpe(1.0), "golpe 0 x 1")
	var z_repouso: float = _cabeca_z(repouso)
	var z_quarto: float = _cabeca_z(PoseGalo.pose_golpe(0.25))
	var z_pico: float = _cabeca_z(PoseGalo.pose_golpe(0.5))
	var z_tres_quartos: float = _cabeca_z(PoseGalo.pose_golpe(0.75))
	assert_lt(z_pico, z_repouso, "pico do golpe avanca alem do repouso")
	assert_lt(z_pico, z_quarto, "pico (0.5) mais fundo que 0.25")
	assert_gt(z_tres_quartos, z_pico, "volta depois do pico (0.75)")
	assert_lt(z_tres_quartos, z_repouso, "0.75 ainda esta no meio do golpe, nao no repouso")


# C143 [mutacao] lado esquerdo e o espelho do direito (fase 0.25, pose nao simetrica)
func test_C143_lado_esquerdo_e_espelho_do_direito() -> void:
	var direito: Dictionary = PoseGalo.pose_andar(0.25, false)
	var esquerdo: Dictionary = PoseGalo.pose_andar(0.25, true)
	var perna_dir: Dictionary = direito["PernaDir"]
	assert_gt(absf((perna_dir["rotacao"] as Vector3).x), 0.01, "fixture 0.25 nao e simetrica (perna mexe)")
	for nome: String in PoseGalo.PARTES:
		_igual_parte(_espelho_de(direito[nome]), esquerdo[nome], "andar 0.25 espelhado em %s" % nome)
	var dir_golpe: Dictionary = PoseGalo.pose_golpe(0.25, false)
	var esq_golpe: Dictionary = PoseGalo.pose_golpe(0.25, true)
	for nome: String in PoseGalo.PARTES:
		_igual_parte(_espelho_de(dir_golpe[nome]), esq_golpe[nome], "golpe 0.25 espelhado em %s" % nome)


# C144 fase fora de 0..1 equivale a fposmod da fase; sem NaN
func test_C144_fase_fora_de_0_1_equivale_a_fposmod_sem_nan() -> void:
	_igual(PoseGalo.pose_andar(1.25), PoseGalo.pose_andar(0.25), "andar 1.25 == 0.25")
	_igual(PoseGalo.pose_andar(-0.25), PoseGalo.pose_andar(0.75), "andar -0.25 == 0.75")
	_igual(PoseGalo.pose_golpe(1.25), PoseGalo.pose_golpe(0.25), "golpe 1.25 == 0.25")
	_igual(PoseGalo.pose_golpe(-0.25), PoseGalo.pose_golpe(0.75), "golpe -0.25 == 0.75")
	assert_false(_tem_nan(PoseGalo.pose_andar(-0.25, true)), "andar sem NaN com fase negativa e espelho")
	assert_false(_tem_nan(PoseGalo.pose_golpe(1.25, true)), "golpe sem NaN com fase acima de 1 e espelho")
