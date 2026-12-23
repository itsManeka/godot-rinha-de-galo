extends GutTest

# Voxel dos .glb das racas (f886 T3). VOXEL_ESTEIRA vem de esteira-sprites/jogos/rinha-de-galo/modelo.toml (voxel = 0.045),
# fonte no metarepo, fora deste repo (ADR 0010): quem muda o voxel la muda esta constante no mesmo commit.

const VOXEL_ESTEIRA: float = 0.045
const TOLERANCIA: float = 1e-9
const PASTA_MODELOS: String = "res://assets/modelos/"
## 21 racas (lista explicita em test_modelos_malha_leve.gd, `RACAS_ESPERADAS`); `galo_esquisito_sem` falta ate a arte chegar.
const TOTAL_RACAS: int = 21
const CABECALHO_GLB: int = 12
const CABECALHO_CHUNK: int = 8
const MAGIC_GLTF: String = "glTF"
const TIPO_CHUNK_JSON: int = 0x4E4F534A


# Pares [raca, caminho] de cada .glb em assets/modelos/<raca>/ (uma pasta por raca).
func _glbs_das_racas() -> Array[Array]:
	var saida: Array[Array] = []
	var raiz: DirAccess = DirAccess.open(PASTA_MODELOS)
	if raiz == null:
		return saida
	raiz.list_dir_begin()
	var pasta: String = raiz.get_next()
	while pasta != "":
		if raiz.current_is_dir() and not pasta.begins_with("."):
			var sub: DirAccess = DirAccess.open(PASTA_MODELOS + pasta)
			if sub != null:
				sub.list_dir_begin()
				var arquivo: String = sub.get_next()
				while arquivo != "":
					if arquivo.ends_with(".glb"):
						saida.append([pasta, PASTA_MODELOS + pasta + "/" + arquivo])
					arquivo = sub.get_next()
				sub.list_dir_end()
		pasta = raiz.get_next()
	raiz.list_dir_end()
	return saida


# asset.extras.voxel do chunk JSON do .glb, ou NAN quando o arquivo nao e legivel (magic, chunk JSON, campo ausente).
func _voxel_do_glb(bytes: PackedByteArray) -> float:
	if bytes.size() < CABECALHO_GLB + CABECALHO_CHUNK:
		return NAN
	if bytes.slice(0, 4).get_string_from_ascii() != MAGIC_GLTF:
		return NAN
	if bytes.decode_u32(16) != TIPO_CHUNK_JSON:
		return NAN
	var tamanho_json: int = bytes.decode_u32(CABECALHO_GLB)
	var fim: int = CABECALHO_GLB + CABECALHO_CHUNK + tamanho_json
	if fim > bytes.size():
		return NAN
	var texto: String = bytes.slice(CABECALHO_GLB + CABECALHO_CHUNK, fim).get_string_from_utf8()
	var dados: Variant = JSON.parse_string(texto)
	if not dados is Dictionary:
		return NAN
	var asset: Variant = (dados as Dictionary).get("asset", null)
	if not asset is Dictionary:
		return NAN
	var extras: Variant = (asset as Dictionary).get("extras", null)
	if not extras is Dictionary:
		return NAN
	var voxel: Variant = (extras as Dictionary).get("voxel", null)
	if not (voxel is float or voxel is int):
		return NAN
	return float(voxel)


# Mensagem de reprovacao da raca, ou "" quando o .glb tem o voxel da esteira.
func _erro_da_raca(raca: String, bytes: PackedByteArray) -> String:
	var voxel: float = _voxel_do_glb(bytes)
	if is_nan(voxel):
		return "raca %s: .glb ilegivel (sem magic glTF, chunk JSON ou asset.extras.voxel)" % raca
	if absf(voxel - VOXEL_ESTEIRA) > TOLERANCIA:
		return "raca %s: asset.extras.voxel %s (esperado %s)" % [raca, voxel, VOXEL_ESTEIRA]
	return ""


func _u32(valor: int) -> PackedByteArray:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, valor)
	return bytes


# .glb minimo em memoria (cabecalho + um chunk JSON) para os casos degenerados.
func _glb_sintetico(magic: String, json: String) -> PackedByteArray:
	var corpo: PackedByteArray = json.to_utf8_buffer()
	var saida: PackedByteArray = magic.to_ascii_buffer()
	saida.append_array(_u32(2))
	saida.append_array(_u32(0))
	saida.append_array(_u32(corpo.size()))
	saida.append_array(_u32(TIPO_CHUNK_JSON))
	saida.append_array(corpo)
	return saida


func test_C2385_todo_glb_tem_voxel_esteira() -> void:
	var erros: Array[String] = []
	for par: Array in _glbs_das_racas():
		var raca: String = par[0]
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(par[1])
		var erro: String = _erro_da_raca(raca, bytes)
		if erro != "":
			erros.append(erro)
	assert_eq(erros.size(), 0, "C2385 .glb com voxel fora de VOXEL_ESTEIRA: %s" % "; ".join(PackedStringArray(erros)))


func test_C2386_varre_12_glb() -> void:
	var pares: Array[Array] = _glbs_das_racas()
	assert_eq(pares.size(), TOTAL_RACAS, "C2386 .glb varridos em assets/modelos/*/ (achados: %d)" % pares.size())


func test_C2387_chunk_ilegivel_reprova_com_a_raca() -> void:
	var casos: Dictionary = {
		"vazio": PackedByteArray(),
		"sem magic glTF": _glb_sintetico("XXXX", '{"asset":{"extras":{"voxel":0.045}}}'),
		"sem asset.extras.voxel": _glb_sintetico("glTF", '{"asset":{"version":"2.0"}}'),
		"json nao e objeto": _glb_sintetico("glTF", "[1,2]"),
	}
	for nome: String in casos:
		var bytes: PackedByteArray = casos[nome]
		var erro: String = _erro_da_raca("galo_teste", bytes)
		assert_ne(erro, "", "C2387 %s nao passa por omissao" % nome)
		assert_true(erro.contains("galo_teste"), "C2387 %s reprova com a raca: %s" % [nome, erro])
	var controle: String = _erro_da_raca("galo_teste", _glb_sintetico("glTF", '{"asset":{"extras":{"voxel":0.045}}}'))
	assert_eq(controle, "", "C2387 controle: .glb sintetico com voxel 0.045 passa")
