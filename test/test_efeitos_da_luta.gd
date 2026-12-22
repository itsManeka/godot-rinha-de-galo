extends GutTest

# Efeitos da luta: a escolha por sinal e estado, a tira lida do manifesto e a marca sobre o galo do jogador.

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador() -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	return l


# Os lutadores ficam sem visual; os efeitos são criados com a flag desligada
func _efeitos(j: Lutador, a: Lutador) -> EfeitosDaLuta:
	var efeitos: EfeitosDaLuta = add_child_autofree(EfeitosDaLuta.new()) as EfeitosDaLuta
	efeitos.set_process(false)
	efeitos.ligar(j, a)
	Lutador.sem_visual = false
	return efeitos


func _nomes(efeitos: EfeitosDaLuta) -> Array[String]:
	var nomes: Array[String] = []
	for filho: Node in efeitos.get_children():
		nomes.append((filho as EfeitoLuta).texture.resource_path.get_file().get_basename())
	nomes.sort()
	return nomes


func test_golpe_leve_solta_impacto_e_pesado_solta_impacto_forte_com_penas() -> void:
	assert_eq(Array(EfeitosDaLuta.efeitos_do_golpe(false)), [EfeitosDaLuta.IMPACTO])
	assert_eq(Array(EfeitosDaLuta.efeitos_do_golpe(true)), [EfeitosDaLuta.IMPACTO_PESADO, EfeitosDaLuta.PENAS])


func test_sinal_de_acerto_cria_o_efeito_do_tipo_de_golpe() -> void:
	var j: Lutador = _lutador()
	var a: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, a)
	j.golpe_acertou.emit(a, false, 10.0)
	assert_eq(_nomes(efeitos), [EfeitosDaLuta.IMPACTO] as Array[String])
	a.golpe_acertou.emit(j, true, 10.0)
	assert_eq(
		_nomes(efeitos),
		[EfeitosDaLuta.IMPACTO, EfeitosDaLuta.IMPACTO_PESADO, EfeitosDaLuta.PENAS] as Array[String]
	)


func test_esquiva_e_saida_do_ringue_levantam_poeira() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.esquiva_iniciada.emit()
	assert_eq(_nomes(efeitos), [EfeitosDaLuta.POEIRA] as Array[String])
	efeitos.saiu(j)
	assert_eq(_nomes(efeitos), [EfeitosDaLuta.POEIRA, EfeitosDaLuta.SAIDA] as Array[String])


func test_carga_e_tontura_duram_enquanto_o_estado_dura() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.estado = Lutador.Estado.CARREGANDO
	efeitos.atualizar()
	efeitos.atualizar()
	assert_eq(_nomes(efeitos), [EfeitosDaLuta.CARGA] as Array[String], "um laço só, mesmo atualizando de novo")
	j.estado = Lutador.Estado.ATORDOADO
	efeitos.atualizar()
	assert_eq(_nomes(efeitos), [EfeitosDaLuta.TONTO] as Array[String], "a carga sai e a tontura entra")
	j.estado = Lutador.Estado.LIVRE
	efeitos.atualizar()
	assert_eq(_nomes(efeitos), [] as Array[String])


func test_estrelas_tambem_acima_da_tontura_de_perigo_e_nada_no_fim_da_luta() -> void:
	assert_true(EfeitosDaLuta.quer_tonto(Lutador.Estado.ATORDOADO, 0.0, 100.0, false))
	assert_true(EfeitosDaLuta.quer_tonto(Lutador.Estado.LIVRE, 100.0, 100.0, false))
	assert_false(EfeitosDaLuta.quer_tonto(Lutador.Estado.LIVRE, 99.0, 100.0, false))
	assert_false(EfeitosDaLuta.quer_tonto(Lutador.Estado.ATORDOADO, 200.0, 100.0, true))
	assert_true(EfeitosDaLuta.quer_carga(Lutador.Estado.CARREGANDO, false))
	assert_false(EfeitosDaLuta.quer_carga(Lutador.Estado.CARREGANDO, true))


func test_sem_visual_nenhum_efeito_e_criado() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	Lutador.sem_visual = true
	j.golpe_acertou.emit(j, true, 10.0)
	j.esquiva_iniciada.emit()
	j.estado = Lutador.Estado.CARREGANDO
	efeitos.atualizar()
	assert_eq(efeitos.get_child_count(), 0)


func test_efeito_le_quadros_fps_e_laco_do_manifesto_e_termina_sozinho() -> void:
	var dados: Dictionary = ManifestoArte.peca(ManifestoArte.EFEITOS, "fx_impacto.png")
	var efeito: EfeitoLuta = add_child_autofree(EfeitoLuta.criar(EfeitosDaLuta.IMPACTO)) as EfeitoLuta
	efeito.set_process(false)
	assert_eq(efeito.quadros, int(dados["quadros"]))
	assert_eq(efeito.hframes, efeito.quadros)
	assert_false(efeito.laco)
	efeito.avancar((efeito.quadros - 0.5) / efeito.fps)
	assert_eq(efeito.frame, efeito.quadros - 1)
	assert_false(efeito.is_queued_for_deletion(), "ainda no último quadro")
	efeito.avancar(1.0 / efeito.fps)
	assert_true(efeito.is_queued_for_deletion(), "sem laço: libera depois do último quadro")


func test_efeito_em_laco_volta_ao_primeiro_quadro_e_nome_desconhecido_nao_cria() -> void:
	var efeito: EfeitoLuta = add_child_autofree(EfeitoLuta.criar(EfeitosDaLuta.TONTO)) as EfeitoLuta
	efeito.set_process(false)
	assert_true(efeito.laco)
	efeito.avancar((efeito.quadros + 0.5) / efeito.fps)
	assert_eq(efeito.frame, 0)
	assert_false(efeito.is_queued_for_deletion())
	assert_null(EfeitoLuta.criar("fx_nao_existe"))


func test_marca_some_depois_do_tempo_e_volta_quando_o_galo_se_recupera() -> void:
	var galo: Lutador = _lutador()
	var marca: MarcaJogador = add_child_autofree(MarcaJogador.new()) as MarcaJogador
	marca.set_process(false)
	marca.ligar(galo)
	assert_true(marca.visible)
	marca.passar(MarcaJogador.DURACAO - 0.1)
	assert_true(marca.visible)
	marca.passar(0.2)
	assert_false(marca.visible)
	galo.estado = Lutador.Estado.ATORDOADO
	marca.passar(0.1)
	assert_false(marca.visible, "atordoado ainda não reapresenta")
	galo.estado = Lutador.Estado.LIVRE
	marca.passar(0.1)
	assert_true(marca.visible, "volta quando ele se recupera")


# Transparencia (bug 8): atordoado = estrelas normais; so tontura acima do perigo = versao discreta; carga = mais clara
func test_atordoado_separa_estrelas_normais_da_tontura_discreta() -> void:
	assert_true(EfeitosDaLuta.e_atordoado(Lutador.Estado.ATORDOADO, false), "atordoado de verdade")
	assert_false(EfeitosDaLuta.e_atordoado(Lutador.Estado.LIVRE, false), "tontura acima do perigo nao e atordoado")
	assert_false(EfeitosDaLuta.e_atordoado(Lutador.Estado.ATORDOADO, true), "fim da luta nao e atordoado")
	assert_eq(EfeitosDaLuta.alfa_do_laco(EfeitosDaLuta.TONTO, true), EfeitosDaLuta.ALFA_TONTO)
	assert_eq(EfeitosDaLuta.alfa_do_laco(EfeitosDaLuta.TONTO, false), EfeitosDaLuta.ALFA_TONTURA_DISCRETA)
	assert_eq(EfeitosDaLuta.alfa_do_laco(EfeitosDaLuta.CARGA, false), EfeitosDaLuta.ALFA_CARGA)


func test_tonto_e_carga_ficam_transparentes_e_a_discreta_mais_que_as_estrelas() -> void:
	var j: Lutador = _lutador()
	var efeitos: EfeitosDaLuta = _efeitos(j, _lutador())
	j.estado = Lutador.Estado.ATORDOADO
	efeitos.atualizar()
	var estrelas: EfeitoLuta = efeitos.lacos["%d:%s" % [j.get_instance_id(), EfeitosDaLuta.TONTO]] as EfeitoLuta
	assert_almost_eq(estrelas.modulate.a, EfeitosDaLuta.ALFA_TONTO, 0.001, "estrelas do atordoado a 0,6")
	var alfa_estrelas: float = estrelas.modulate.a
	j.estado = Lutador.Estado.LIVRE
	j.tontura = j.bal.tontura_perigo
	efeitos.atualizar()
	var discreta: EfeitoLuta = efeitos.lacos["%d:%s" % [j.get_instance_id(), EfeitosDaLuta.TONTO]] as EfeitoLuta
	assert_almost_eq(discreta.modulate.a, EfeitosDaLuta.ALFA_TONTURA_DISCRETA, 0.001, "tontura de perigo a 0,35")
	assert_lt(discreta.modulate.a, alfa_estrelas, "a discreta fica mais transparente que as estrelas")
	j.estado = Lutador.Estado.CARREGANDO
	j.tontura = 0.0
	efeitos.atualizar()
	var carga: EfeitoLuta = efeitos.lacos["%d:%s" % [j.get_instance_id(), EfeitosDaLuta.CARGA]] as EfeitoLuta
	assert_almost_eq(carga.modulate.a, EfeitosDaLuta.ALFA_CARGA, 0.001, "carga a 0,75")
