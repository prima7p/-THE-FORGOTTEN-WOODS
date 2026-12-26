class_name UIThemeHelper
extends RefCounted

const COL_BG_DARK := Color(0.06, 0.11, 0.12, 0.92)
const COL_BG_PANEL := Color(0.09, 0.16, 0.17, 0.94)
const COL_BG_CARD := Color(0.12, 0.21, 0.22, 0.96)
const COL_BORDER := Color(0.32, 0.62, 0.52, 0.85)
const COL_BORDER_GOLD := Color(0.95, 0.78, 0.34, 0.95)
const COL_ACCENT := Color(0.24, 0.76, 0.56, 1.0)
const COL_ACCENT_HOVER := Color(0.32, 0.86, 0.65, 1.0)
const COL_DANGER := Color(0.84, 0.28, 0.34, 1.0)
const COL_MAGIC := Color(0.32, 0.56, 0.96, 1.0)
const COL_TEXT := Color(0.94, 0.97, 0.94, 1.0)
const COL_TEXT_MUTED := Color(0.68, 0.78, 0.74, 1.0)

static func make_panel_style(
	bg_color: Color = COL_BG_PANEL,
	border_color: Color = COL_BORDER,
	radius: int = 10,
	border_w: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 6
	return sb

static func style_button(btn: Button, accent: Color = COL_ACCENT, font_size: int = 15) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.54, 0.7))

	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.55)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate()
	hover.bg_color = accent.darkened(0.32)
	hover.border_color = accent.lightened(0.25)

	var pressed := normal.duplicate()
	pressed.bg_color = accent.darkened(0.15)
	pressed.border_color = COL_BORDER_GOLD

	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.12, 0.15, 0.16, 0.65)
	disabled.border_color = Color(0.25, 0.30, 0.31, 0.5)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

static func style_progress_bar(bar: ProgressBar, fill_color: Color, height: int = 14) -> void:
	bar.custom_minimum_size.y = height
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.08, 0.09, 0.9)
	bg.border_color = Color(0.22, 0.32, 0.32, 0.7)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(4)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)

static func create_label(text: String, size: int = 14, color: Color = COL_TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl
