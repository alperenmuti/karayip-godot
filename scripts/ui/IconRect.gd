extends Control
class_name IconRect
## Bir vektör ikonu çizen küçük kontrol (chip/buton içinde kullanılır).

var kind: String = "coin"
var col: Color = Pal.BRASS
var pad: float = 0.14

func _init(k: String = "coin", size_px: float = 48.0, color: Color = Pal.BRASS) -> void:
	kind = k
	col = color
	custom_minimum_size = Vector2(size_px, size_px)
	size = Vector2(size_px, size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var r := minf(size.x, size.y) * (0.5 - pad)
	Icons.draw(self, kind, size * 0.5, r, col)
