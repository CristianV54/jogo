class_name FabricaNatureza
extends RefCounted
## Árvores, pedras, arbustos e cogumelos do Stylized Nature MegaKit (Quaternius, CC0; assets/models/cenario/natureza/),
## postos na mesma altura que o jogo já usava: escalas, troncos de colisão e enquadramentos continuam valendo.
## Cada tipo tem variações (pinheiro 3, folhosa 2, morta 2, pedra 3, arbusto 2). As malhas ficam em cache.
## As toras (lenha) são feitas aqui mesmo, pintadas por vértice.

const PASTA := "res://assets/models/cenario/natureza/%s.gltf"
const VARIANTES := {
	"pinheiro": ["Pine_1", "Pine_3", "Pine_5"], "folhosa": ["CommonTree_1", "CommonTree_3"], "morta": ["DeadTree_1", "DeadTree_3"],
	"pedra": ["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"], "arbusto": ["Bush_Common", "Bush_Common_Flowers"], "cogumelo": ["Mushroom_Common"],
}
## Altura (m) de cada tipo antes da escala de cada instância: a mesma das malhas antigas, feitas por código.
const ALTURA := {"pinheiro": 7.7, "folhosa": 5.5, "morta": 4.5, "pedra": 0.86, "arbusto": 0.9, "cogumelo": 0.36}

const TRIANGULOS_DE_PERTO := 1500

static var _cache := {}


static func pinheiro(variante := 0) -> ArrayMesh:
	return _do_kit("pinheiro", variante)


static func folhosa(variante := 0) -> ArrayMesh:
	return _do_kit("folhosa", variante)


static func morta(variante := 0) -> ArrayMesh:
	return _do_kit("morta", variante)


## `semente` escolhe a variação (as chamadas antigas passavam um número para variar a forma).
static func pedra(semente := 1.0) -> ArrayMesh:
	return _do_kit("pedra", int(semente))


static func arbusto(semente := 2.0) -> ArrayMesh:
	return _do_kit("arbusto", int(semente))


static func cogumelo() -> ArrayMesh:
	return _do_kit("cogumelo", 0)


static func variantes(tipo: String) -> int:
	return (VARIANTES[tipo] as Array).size()


## Copia a malha do kit na altura de ALTURA[tipo], com os materiais (textura) do kit. A pedra aceita a cor da instância
## (os blocos de pedra do mundo são tingidos por bioma).
static func _do_kit(tipo: String, variante: int) -> ArrayMesh:
	var lista: Array = VARIANTES[tipo]
	var nome: String = lista[posmod(variante, lista.size())]
	if _cache.has(nome):
		return _cache[nome]
	var cena: Node = (load(PASTA % nome) as PackedScene).instantiate()
	var mi: MeshInstance3D = cena.find_children("*", "MeshInstance3D", true, false)[0]
	var origem: Mesh = mi.mesh
	var f: float = float(ALTURA[tipo]) / maxf(0.01, origem.get_aabb().end.y)
	var malha := ArrayMesh.new()
	for s in origem.get_surface_count():
		var arrays := origem.surface_get_arrays(s)
		var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			vs[i] *= f
		arrays[Mesh.ARRAY_VERTEX] = vs
		# níveis de detalhe do kit: o mais leve com até ~1500 triângulos vira a malha de perto (a floresta tem milhares
		# de árvores), e os mais leves que ele continuam como LOD de longe
		var niveis := _niveis(origem, s, vs.size(), f)
		var corte := 0
		while corte < niveis.size() and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 > TRIANGULOS_DE_PERTO:
			arrays[Mesh.ARRAY_INDEX] = niveis[corte][1]
			corte += 1
		var lods := {}
		for k in range(corte, niveis.size()):
			lods[niveis[k][0]] = niveis[k][1]
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		var mat: Material = mi.get_active_material(s)
		if tipo == "pedra" and mat is BaseMaterial3D:
			mat = mat.duplicate()
			(mat as BaseMaterial3D).vertex_color_use_as_albedo = true
		malha.surface_set_material(s, mat)
	malha.resource_name = "%s_%d" % [tipo, posmod(variante, lista.size())]
	cena.free()
	_cache[nome] = malha
	return malha


## LODs de uma superfície: [[tamanho de aresta (já na escala nova), índices], ...] do mais detalhado ao mais leve.
static func _niveis(m: Mesh, superficie: int, n_vertices: int, escala: float) -> Array:
	var out := []
	var d := RenderingServer.mesh_get_surface(m.get_rid(), superficie)
	for l in d.get("lods", []):
		var bytes: PackedByteArray = l["index_data"]
		var idx := PackedInt32Array()
		if n_vertices <= 65535:
			idx.resize(bytes.size() / 2)
			for i in idx.size():
				idx[i] = bytes.decode_u16(i * 2)
		else:
			idx = bytes.to_int32_array()
		out.append([float(l["edge_length"]) * escala, idx])
	return out


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, para_fora: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(para_fora) < 0.0:   # garante a face voltada para fora (o Godot desenha o lado horário)
		var t := b; b = c; c = t
		var tc := cb; cb = cc; cc = tc
		n = -n
	n = n.normalized()
	st.set_color(ca.srgb_to_linear()); st.set_normal(n); st.add_vertex(a)
	st.set_color(cb.srgb_to_linear()); st.set_normal(n); st.add_vertex(c)
	st.set_color(cc.srgb_to_linear()); st.set_normal(n); st.add_vertex(b)


static func _cilindro(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, lados: int, c0: Color, c1: Color) -> void:
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var b0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
		var b1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
		var t0 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
		var t1 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
		var f := Vector3(cos((a0 + a1) / 2.0), 0, sin((a0 + a1) / 2.0))
		_tri(st, b0, b1, t1, c0, c0, c1, f)
		_tri(st, b0, t1, t0, c0, c1, c1, f)


## Tora de lenha (1,6 m), pintada por vértice.
static func toras() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cilindro(st, 0.0, 1.6, 0.18, 0.18, 6, Color(0.40, 0.28, 0.17), Color(0.36, 0.25, 0.15))
	var malha := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	malha.surface_set_material(0, m)
	malha.resource_name = "toras"
	return malha
