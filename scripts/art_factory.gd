class_name ArtFactory
extends RefCounted

## Builds a CanvasTexture pairing diffuse + Sobel normal map for Godot 4.3 2D rim lighting.
static func make_lit_texture(diffuse_path: String, normal_path: String = "") -> Texture2D:
	if not ResourceLoader.exists(diffuse_path):
		return null
	var diff := load(diffuse_path) as Texture2D
	if normal_path.is_empty():
		var candidate := diffuse_path.get_basename() + "_normal.png"
		if ResourceLoader.exists(candidate):
			normal_path = candidate
	if not normal_path.is_empty() and ResourceLoader.exists(normal_path):
		var ct := CanvasTexture.new()
		ct.diffuse_texture = diff
		ct.normal_texture = load(normal_path) as Texture2D
		ct.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		return ct
	return diff
