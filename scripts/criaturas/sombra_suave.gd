class_name SombraSuave
extends RefCounted
## Os animais do pacote vêm com faces chapadas (cada triângulo com a própria normal: visual "facetado"). Aqui cada vértice
## recebe a média das normais de todas as faces que tocam naquele ponto: o mesmo modelo fica com a sombra suave, no estilo
## "3D suave pintado" do jogo. Ossos, pesos, cores e UV continuam os mesmos. Uma cópia por malha (em cache).

const ESPECIES := ["vaca", "ovelha", "porco", "cavalo", "cao", "galinha", "cervo", "urso", "coelho", "lobo", "javali", "cao_guerra"]

static var _cache := {}


static func aplicar(raiz: Node, especie: String) -> void:
	if not especie in ESPECIES:
		return
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh as ArrayMesh
		if m == null:
			continue
		if not _cache.has(m):
			_cache[m] = _suavizar(m)
		var sobre := []   # trocar a malha apaga os materiais postos por cima no nó: guarda e devolve
		for i in m.get_surface_count():
			sobre.append((mi as MeshInstance3D).get_surface_override_material(i))
		(mi as MeshInstance3D).mesh = _cache[m]
		for i in sobre.size():
			(mi as MeshInstance3D).set_surface_override_material(i, sobre[i])


static func _suavizar(m: ArrayMesh) -> ArrayMesh:
	var nova := ArrayMesh.new()
	for s in m.get_surface_count():
		var arrays := m.surface_get_arrays(s)
		var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var antigas: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var tri: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		var soma := {}   # posição (arredondada) -> soma das normais das faces que tocam nela
		for t in range(0, tri.size() - 2, 3):
			var a := vs[tri[t]]
			var n := (vs[tri[t + 1]] - a).cross(vs[tri[t + 2]] - a)
			if antigas.size() == vs.size() and n.dot(antigas[tri[t]]) < 0.0:
				n = -n   # mesmo sentido da normal original (o lado de fora)
			for k in 3:
				var chave := vs[tri[t + k]].snapped(Vector3.ONE * 0.0001)
				soma[chave] = soma.get(chave, Vector3.ZERO) + n
		var normais := PackedVector3Array()
		normais.resize(vs.size())
		for i in vs.size():
			var n2: Vector3 = soma.get(vs[i].snapped(Vector3.ONE * 0.0001), Vector3.UP)
			normais[i] = n2.normalized() if n2.length() > 0.0 else Vector3.UP
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TANGENT] = null
		var flags := m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		nova.surface_set_material(s, m.surface_get_material(s))
		nova.surface_set_name(s, m.surface_get_name(s))
	nova.resource_name = m.resource_name
	return nova
