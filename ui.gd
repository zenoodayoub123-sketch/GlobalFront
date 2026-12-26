extends RefCounted

# One look for every button and panel
static func style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.13, 0.12, 0.92)
	s.border_color = Color(0.78, 0.66, 0.34)
	s.set_border_width_all(2)
	s.border_width_bottom = 5
	s.set_corner_radius_all(14)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s
