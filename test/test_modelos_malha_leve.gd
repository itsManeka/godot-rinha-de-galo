extends GutTest

# Malha leve, kit novo e sem LOD (f891 T1). As 12 racas vem da esteira (esteira-sprites/jogos/rinha-de-galo/export/modelos)
# com menos de 50 mil triangulos cada; o import nao gera LOD (muda a silhueta por peca); .glb, sidecar e Modelo3D concordam.

const PASTA_MODELOS: String = "res://assets/modelos/"
## 21 pastas de raca (12 antigas + 8 do M1 + galo_esquisito_sem). `galo_esquisito_sem` ainda nao chegou da esteira:
## este teste fica vermelho ate a arte chegar (causa conhecida; nao e para afrouxar a lista).
const RACAS_ESPERADAS: Array[String] = [
	"albany", "ameraucana", "american_game", "araucana", "asil", "australorp", "ayam_cemani", "bankiva", "barbuda",
	"brahma", "canela_preta", "caneludo_catole", "cochin", "cornish", "e_galo",
	"fantasma_prateado", "frizzle", "galo_16_bits", "galo_3d", "galo_esquisito", "galo_esquisito_sem",
	"galo_sem_cabeca", "gamba", "ganso","gigante_negro", "hatch", "hell_galo", "indio_combatente", "indio_gigante", "kelso",
	"leghorn", "malaio", "marans", "modern_game", "new_hampshire", "old_english_game", "onagadori", "orpington","peloco",
	"phoenix", "plymouth_rock", "polonesa",
	"raposa", "rhode_island_red", "roundhead", "sebright", "serama", "shamo", "silkie", "sultan", "sumatra", "sussex",
	"sweater", "tigrinho_sorte", "tigrinho_sorte_erro", "wyandotte",
]
const TOTAL_RACAS: int = 56
const LIMITE_TRIANGULOS: int = 50000
const CABECALHO_GLB: int = 12
const CABECALHO_CHUNK: int = 8
const MAGIC_GLTF: String = "glTF"
const TIPO_CHUNK_JSON: int = 0x4E4F534A
const CHAVE_LODS: String = "meshes/generate_lods"


func _racas() -> Array[String]:
	var saida: Array[String] = []
	for pasta: String in DirAccess.get_directories_at(PASTA_MODELOS):
		if not pasta.begins_with("."):
			saida.append(pasta)
	saida.sort()
	return saida


func _glb(raca: String) -> String:
	return "%s%s/%s.glb" % [PASTA_MODELOS, raca, raca]


# Chunk JSON do .glb, ou {} quando o arquivo nao e legivel (magic, chunk JSON ou JSON invalido).
func _json_do_glb(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < CABECALHO_GLB + CABECALHO_CHUNK:
		return {}
	if bytes.slice(0, 4).get_string_from_ascii() != MAGIC_GLTF:
		return {}
	if bytes.decode_u32(16) != TIPO_CHUNK_JSON:
		return {}
	var fim: int = CABECALHO_GLB + CABECALHO_CHUNK + bytes.decode_u32(CABECALHO_GLB)
	if fim > bytes.size():
		return {}
	var dados: Variant = JSON.parse_string(bytes.slice(CABECALHO_GLB + CABECALHO_CHUNK, fim).get_string_from_utf8())
	return dados as Dictionary if dados is Dictionary else {}


# Soma de accessors[indices].count / 3 de todas as primitivas; -1 quando ilegivel ou primitiva sem indices (nunca 0).
func _triangulos(json: Dictionary) -> int:
	var meshes: Variant = json.get("meshes", null)
	var accessors: Variant = json.get("accessors", null)
	if not (meshes is Array and accessors is Array):
		return -1
	var total: int = 0
	for malha: Variant in (meshes as Array):
		if not malha is Dictionary:
			return -1
		var prims: Variant = (malha as Dictionary).get("primitives", null)
		if not prims is Array:
			return -1
		for prim: Variant in (prims as Array):
			if not (prim is Dictionary and (prim as Dictionary).has("indices")):
				return -1
			var idx: int = int((prim as Dictionary)["indices"])
			if idx < 0 or idx >= (accessors as Array).size():
				return -1
			total += int(float(((accessors as Array)[idx] as Dictionary).get("count", 0)) / 3.0)
	return total if total > 0 else -1


# Nomes dos nos do .glb: [todos, so os que tem malha].
func _nos(json: Dictionary) -> Array[Array]:
	var todos: Array = []
	var malhas: Array = []
	var nos: Variant = json.get("nodes", [])
	for no: Variant in (nos as Array):
		var nome: String = String((no as Dictionary).get("name", ""))
		todos.append(nome)
		if (no as Dictionary).has("mesh"):
			malhas.append(nome)
	return [todos, malhas]


# Erro da raca (pecas do sidecar x nos do .glb), ou "" quando concordam.
func _erro_coerencia(raca: String, json: Dictionary, sidecar: Variant) -> String:
	if json.is_empty():
		return "raca %s: .glb ilegivel" % raca
	if not (sidecar is Dictionary and (sidecar as Dictionary).get("pecas") is Dictionary):
		return "raca %s: sidecar sem pecas" % raca
	var pecas: Dictionary = (sidecar as Dictionary)["pecas"]
	var nos: Array[Array] = _nos(json)
	var erros: Array[String] = []
	for chave: String in pecas:
		if not nos[1].has(chave):
			erros.append("peca %s do sidecar sem malha no .glb" % chave)
		var base: Variant = (pecas[chave] as Dictionary).get("peca", null)
		if base != null and not nos[0].has(String(base)):
			erros.append("peca base %s de %s sem no no .glb" % [base, chave])
	for malha: String in nos[1]:
		if not pecas.has(malha):
			erros.append("malha %s do .glb sem entrada em pecas" % malha)
	if erros.is_empty():
		return ""
	return "raca %s: %s" % [raca, "; ".join(PackedStringArray(erros))]


func _erro_triangulos(raca: String, json: Dictionary) -> String:
	var n: int = _triangulos(json)
	if n < 0:
		return "raca %s: triangulos ilegiveis (.glb sem chunk JSON, indices ou malhas)" % raca
	if n >= LIMITE_TRIANGULOS:
		return "raca %s: %d triangulos (limite %d)" % [raca, n, LIMITE_TRIANGULOS]
	return ""


func _erro_lods(raca: String) -> String:
	var cfg: ConfigFile = ConfigFile.new()
	var caminho: String = _glb(raca) + ".import"
	if cfg.load(caminho) != OK:
		return "raca %s: sem %s" % [raca, caminho]
	if cfg.get_value("params", CHAVE_LODS, true) != false:
		return "raca %s: %s diferente de false em %s" % [raca, CHAVE_LODS, caminho]
	return ""


func _glb_sintetico(json: String) -> PackedByteArray:
	var corpo: PackedByteArray = json.to_utf8_buffer()
	var saida: PackedByteArray = MAGIC_GLTF.to_ascii_buffer()
	for v: int in [2, 0, corpo.size(), TIPO_CHUNK_JSON]:
		var u: PackedByteArray = PackedByteArray()
		u.resize(4)
		u.encode_u32(0, v)
		saida.append_array(u)
	saida.append_array(corpo)
	return saida


func test_varre_12_racas() -> void:
	assert_eq(_racas().size(), TOTAL_RACAS, "pastas de raca em assets/modelos/ (achadas: %d)" % _racas().size())
	assert_eq(_racas(), RACAS_ESPERADAS, "as pastas sao exatamente a lista explicita das 21 racas")


func test_C2388_import_de_cada_raca_sem_lod() -> void:
	var erros: Array[String] = []
	for raca: String in _racas():
		var erro: String = _erro_lods(raca)
		if erro != "":
			erros.append(erro)
	assert_eq(erros.size(), 0, "C2388 .glb.import com LOD: %s" % "; ".join(PackedStringArray(erros)))


func test_C2389_importer_defaults_sem_lod() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	assert_eq(cfg.load("res://project.godot"), OK, "C2389 project.godot legivel")
	var padrao: Variant = cfg.get_value("importer_defaults", "scene", {})
	assert_true(padrao is Dictionary, "C2389 [importer_defaults] scene e um dicionario")
	var lods: Variant = (padrao as Dictionary).get(CHAVE_LODS, true) if padrao is Dictionary else true
	assert_eq(lods, false, "C2389 [importer_defaults] scene %s deve ser false (valor lido: %s)" % [CHAVE_LODS, lods])


func test_C2390_triangulos_por_raca_abaixo_do_limite() -> void:
	var erros: Array[String] = []
	for raca: String in _racas():
		var json: Dictionary = _json_do_glb(FileAccess.get_file_as_bytes(_glb(raca)))
		var erro: String = _erro_triangulos(raca, json)
		if erro != "":
			erros.append(erro)
	assert_eq(erros.size(), 0, "C2390 racas fora do limite de triangulos: %s" % "; ".join(PackedStringArray(erros)))


func test_C2390_ilegivel_ou_sem_indices_reprova_nomeando_a_raca() -> void:
	var casos: Dictionary = {
		"vazio": PackedByteArray(),
		"sem indices": _glb_sintetico('{"meshes":[{"primitives":[{"attributes":{}}]}],"accessors":[{"count":30}]}'),
		"sem malhas": _glb_sintetico('{"accessors":[]}'),
		"zero triangulos": _glb_sintetico('{"meshes":[{"primitives":[{"indices":0}]}],"accessors":[{"count":0}]}'),
	}
	for nome: String in casos:
		var erro: String = _erro_triangulos("galo_teste", _json_do_glb(casos[nome]))
		assert_true(erro.contains("galo_teste"), "C2390 %s reprova com a raca: '%s'" % [nome, erro])
	var json: Dictionary = _json_do_glb(_glb_sintetico('{"meshes":[{"primitives":[{"indices":0},{"indices":0}]}],"accessors":[{"count":30}]}'))
	assert_eq(_triangulos(json), 20, "C2390 controle: duas primitivas de 30 indices = 20 triangulos")


func test_C2391_pecas_do_sidecar_e_malhas_do_glb_coincidem() -> void:
	var erros: Array[String] = []
	for raca: String in _racas():
		var json: Dictionary = _json_do_glb(FileAccess.get_file_as_bytes(_glb(raca)))
		var sidecar: Variant = JSON.parse_string(FileAccess.get_file_as_string(_glb(raca).get_basename() + ".materiais.json"))
		var erro: String = _erro_coerencia(raca, json, sidecar)
		if erro != "":
			erros.append(erro)
	assert_eq(erros.size(), 0, "C2391 .glb x sidecar divergem: %s" % "; ".join(PackedStringArray(erros)))


func test_C2391_peca_so_de_um_lado_reprova_com_a_raca() -> void:
	var glb: Dictionary = _json_do_glb(_glb_sintetico('{"nodes":[{"name":"corpo","mesh":0},{"name":"asa","mesh":1}]}'))
	var sem_malha: Variant = {"pecas": {"corpo": {}, "asa": {}, "bico": {}}}
	var sem_peca: Variant = {"pecas": {"corpo": {}}}
	var igual: Variant = {"pecas": {"corpo": {}, "asa": {}}}
	assert_true(_erro_coerencia("galo_teste", glb, sem_malha).contains("bico"), "C2391 peca do sidecar sem malha no .glb")
	assert_true(_erro_coerencia("galo_teste", glb, sem_peca).contains("asa"), "C2391 malha do .glb sem peca no sidecar")
	assert_eq(_erro_coerencia("galo_teste", glb, igual), "", "C2391 controle: lados iguais passam")


# Sem `frame_ms` (ou com outra contagem de quadros) o giro da vitoria sai desligado ou fora do quadro, sem aviso no jogo.
func test_frame_ms_da_vitoria_casa_com_a_tabela_de_giro_nas_12_racas() -> void:
	var racas: Array[String] = _racas()
	assert_eq(racas.size(), TOTAL_RACAS, "12 racas varridas")
	for raca: String in racas:
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(_glb(raca).get_basename() + ".materiais.json"))
		var sidecar: Dictionary = lido as Dictionary if lido is Dictionary else {}
		var animacoes: Dictionary = sidecar.get("animacoes", {})
		var clipe: Dictionary = animacoes.get(GaloVisual.CLIPE_VITORIA, {})
		var frame_ms: Array = clipe.get("frame_ms", [])
		assert_eq(frame_ms.size(), GaloVisual.GIRO_VITORIA.size(), "raca %s: um frame_ms por giro da vitoria" % raca)


func test_C2392_modelo3d_carrega_as_12_racas() -> void:
	if DisplayServer.get_name() == "headless":
		pending("headless: Modelo3D.carregar exige GPU; a coerencia fica nos C2388-C2391")
		return
	for raca: String in _racas():
		var modelo: Modelo3D = Modelo3D.new()
		add_child_autofree(modelo)
		assert_true(modelo.carregar(_glb(raca), 20.0), "C2392 Modelo3D.carregar(%s)" % raca)
