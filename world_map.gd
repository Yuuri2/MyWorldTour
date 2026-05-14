extends Node2D

@export_file("*.json") var geojson_path: String
@export var map_scale: float = 3.2


var selected_country: Polygon2D = null
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if geojson_path == "":
		print("Plik nie przypisany w inspektorze")
		return
	_load_map()

func _load_map() -> void:
	var file = FileAccess.open(geojson_path, FileAccess.READ)
	var json_text = file.get_as_text()
	var map_data = JSON.parse_string(json_text)
	
	for child in get_children():
		child.queue_free()
	
	if map_data == null || !map_data.has("features"):
		print("Błąd odczytu")
		return
		
	for feature in map_data["features"]:
		var geometry = feature["geometry"]
		var properties = feature["properties"]
		var country_name = properties.get("NAME", "Unknown")
		
		if geometry["type"] == "Polygon":
			_draw_polygon(geometry["coordinates"][0], country_name)
		elif geometry["type"] == "MultiPolygon":
			for polygon in geometry["coordinates"]:
				_draw_polygon(polygon[0], country_name)

func _draw_polygon(coords: Array, country_name: String) -> void:
	var points = PackedVector2Array()
	
	for coord in coords:
		var x = coord[0] * map_scale
		var y = -coord[1] * map_scale
		points.append(Vector2(x, y))
	
	var poly = Polygon2D.new()
	poly.polygon = points
	poly.color = Color(0.2,0.5,0.2)
	poly.antialiased = true
	
	poly.set_meta("country_name", country_name)
	
	var outline = Line2D.new()
	outline.name = "Outline"
	outline.points = points
	outline.width = 1.0
	outline.default_color = Color(0.1, 0.1, 0.1, 0.4)
	outline.closed = true
	outline.joint_mode = Line2D.LINE_JOINT_ROUND
	outline.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	
	poly.add_child(outline)
	add_child(poly)
	
	

func _input(event: InputEvent) -> void:
	if event.is_action_released("MouseClick"):
		var mouse_pos = get_local_mouse_position()
		_country_selector(mouse_pos)

func _country_selector(pos: Vector2) -> void:
	var countries = get_children()
	countries.reverse()
	
	if selected_country:
		for node in countries:
			if node.get_meta("country_name") == selected_country.get_meta("country_name"):
				for nodeAlike in countries:
					if node.get_meta("country_name") == nodeAlike.get_meta("country_name"):
						_manage_selection(nodeAlike, false)
				selected_country = null;
				break;
	
	
	for node in countries:
		if node is Polygon2D:
			if Geometry2D.is_point_in_polygon(pos, node.polygon):
				_manage_selection(node, true)
				selected_country = node
				for nodeAlike in countries:
					if node.get_meta("country_name") == nodeAlike.get_meta("country_name"):
						_manage_selection(nodeAlike, true)
				break;
	
	#Po wybraniu państwa podkreśli wszystkie należące do niego terytoria np. Hawaje przy USA
	

func _manage_selection(poly: Polygon2D, isEnabled: bool) -> void:
	var outline = poly.get_node("Outline")
	if isEnabled:
		outline.z_index = 100 
		outline.z_as_relative = false
		outline.width = 2.0
		outline.default_color = Color(1.0, 1.0, 0.4, 1.0)
		poly.color = Color(0.735, 0.729, 0.0, 1.0)
	else:
		outline.width = 1.0
		outline.default_color = Color(0.1, 0.1, 0.1, 0.4)
		outline.z_index = 0
		poly.color = Color(0.2,0.5,0.2)
