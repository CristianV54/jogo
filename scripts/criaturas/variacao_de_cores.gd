class_name VariacaoDeCores
extends RefCounted
## Cada animal sai com uma pelagem diferente: troca, por material, a cor do pacote por uma escolhida ao acaso numa paleta
## da espécie, e põe uma textura de pelo (ruído) por cima. Os materiais são copiados: os outros animais não mudam.

# {espécie: {nome do material no .glb: [cores possíveis]}}
const PALETAS := {
	"vaca": {
		"White": [Color(0.93, 0.93, 0.92), Color(0.93, 0.85, 0.68), Color(0.78, 0.78, 0.8), Color(0.86, 0.62, 0.42)],
		"Black": [Color(0.12, 0.12, 0.13), Color(0.4, 0.22, 0.12), Color(0.32, 0.3, 0.3), Color(0.62, 0.32, 0.15), Color(0.5, 0.12, 0.08)],
	},
	"ovelha": {
		"White": [Color(0.93, 0.92, 0.88), Color(0.9, 0.8, 0.62), Color(0.62, 0.62, 0.64), Color(0.38, 0.27, 0.19), Color(0.16, 0.16, 0.17)],
		"Black": [Color(0.1, 0.1, 0.11), Color(0.3, 0.2, 0.13), Color(0.4, 0.4, 0.42)],
	},
	"porco": {
		"Material.003": [Color(0.92, 0.66, 0.66), Color(0.9, 0.78, 0.7), Color(0.65, 0.4, 0.3), Color(0.35, 0.25, 0.22), Color(0.82, 0.55, 0.5)],
	},
	"cavalo": {
		"Material.003": [Color(0.45, 0.25, 0.15), Color(0.66, 0.34, 0.14), Color(0.1, 0.1, 0.11), Color(0.55, 0.55, 0.58), Color(0.86, 0.83, 0.76), Color(0.72, 0.52, 0.3)],
		"Material.006": [Color(0.08, 0.07, 0.07), Color(0.25, 0.15, 0.08), Color(0.88, 0.84, 0.76)],
	},
	"cao_guerra": {
		"Beige": [Color(0.22, 0.22, 0.25), Color(0.3, 0.3, 0.33)],
		"Brown": [Color(0.07, 0.07, 0.08)],
	},
	"cervo": {
		"Material.003": [Color(0.5, 0.33, 0.18), Color(0.42, 0.27, 0.15), Color(0.58, 0.4, 0.22)],
		"Material.006": [Color(0.22, 0.16, 0.1)],
	},
	"urso": {
		"Beige": [Color(0.26, 0.17, 0.1), Color(0.18, 0.12, 0.08), Color(0.33, 0.23, 0.15)],
		"Brown": [Color(0.1, 0.07, 0.05)],
	},
	"coelho": {
		"Beige": [Color(0.55, 0.5, 0.42), Color(0.7, 0.65, 0.55), Color(0.42, 0.37, 0.3)],
		"Brown": [Color(0.4, 0.34, 0.28)],
	},
	"corvo": {
		"Penas": [Color(0.05, 0.05, 0.06)],
		"Asas": [Color(0.03, 0.03, 0.04)],
		"Crista": [Color(0.04, 0.04, 0.04)],
		"Bico": [Color(0.18, 0.14, 0.1)],
		"Pernas": [Color(0.1, 0.08, 0.06)],
	},
	"galinha": {
		"Penas": [Color(0.92, 0.9, 0.84), Color(0.62, 0.35, 0.18), Color(0.16, 0.16, 0.17), Color(0.82, 0.66, 0.4), Color(0.45, 0.3, 0.2)],
		"Asas": [Color(0.7, 0.6, 0.45), Color(0.4, 0.22, 0.1), Color(0.1, 0.1, 0.1), Color(0.6, 0.45, 0.28)],
	},
	"cao": {
		"Beige": [Color(0.92, 0.82, 0.62), Color(0.12, 0.12, 0.13), Color(0.5, 0.3, 0.16), Color(0.93, 0.93, 0.92), Color(0.55, 0.55, 0.58)],
		"Brown": [Color(0.12, 0.09, 0.08), Color(0.3, 0.18, 0.1)],
	},
	"lobo": {
		"Beige": [Color(0.5, 0.5, 0.53), Color(0.36, 0.36, 0.39), Color(0.66, 0.63, 0.58), Color(0.28, 0.27, 0.27)],
		"Brown": [Color(0.12, 0.12, 0.14), Color(0.2, 0.2, 0.22)],
	},
	"javali": {
		"Material.003": [Color(0.3, 0.2, 0.15), Color(0.2, 0.15, 0.12), Color(0.42, 0.28, 0.18), Color(0.12, 0.1, 0.1)],
	},
}

static var _pelo: ImageTexture


static func aplicar(raiz: Node3D, especie: String) -> void:
	var paleta: Dictionary = PALETAS.get(especie, {})
	if paleta.is_empty():
		return
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var malha := mi as MeshInstance3D
		for i in malha.mesh.get_surface_count():
			var base := malha.mesh.surface_get_material(i) as StandardMaterial3D
			if base == null:
				continue
			var m := base.duplicate() as StandardMaterial3D
			if _pintado_por_vertice(malha.mesh, i):   # pelagem pintada por vértice (o lobo): mantém
				m.vertex_color_use_as_albedo = true
				m.albedo_color = Color.WHITE
				malha.set_surface_override_material(i, m)
				continue
			var opcoes: Array = paleta.get(base.resource_name, [])
			if opcoes.is_empty():
				malha.set_surface_override_material(i, m)
				continue
			m.albedo_color = opcoes[randi() % opcoes.size()]
			m.albedo_texture = _textura_de_pelo()
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.5
			malha.set_surface_override_material(i, m)


static var _pintura := {}


## A superfície tem pelagem pintada por vértice de verdade? Os animais de fazenda trazem cor de vértice toda branca (só o
## formato): nesses a cor vem do material, senão o bicho sai todo branco.
static func _pintado_por_vertice(malha: Mesh, i: int) -> bool:
	if malha.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR == 0:
		return false
	var chave := "%d:%d" % [malha.get_instance_id(), i]
	if not _pintura.has(chave):
		var cores: PackedColorArray = malha.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
		var pintado := false
		for c in cores:
			if c.r < 0.98 or c.g < 0.98 or c.b < 0.98:
				pintado = true
				break
		_pintura[chave] = pintado
	return _pintura[chave]


## Ruído em tons de cinza claro, que escurece a cor aos pontos: dá a aparência de pelo.
static func _textura_de_pelo() -> ImageTexture:
	if _pelo == null:
		var ruido := FastNoiseLite.new()
		ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ruido.frequency = 0.18
		ruido.seed = 7
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var v := 0.68 + 0.32 * (ruido.get_noise_2d(x, y) * 0.5 + 0.5)
				img.set_pixel(x, y, Color(v, v, v))
		_pelo = ImageTexture.create_from_image(img)
	return _pelo
