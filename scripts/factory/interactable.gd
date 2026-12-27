extends StaticBody3D
class_name Interactable
## Lightweight clickable/E-interactable station in the 3D factory.
## Uses collision layer 8 so the player raycast picks it up reliably.

signal used(interactable: Interactable, held_box: BoxItem)

var kind: String = ""
var tag_id: String = ""
var prompt_held: String = ""
var prompt_empty: String = ""
var requires_box: bool = false
var custom_prompt_fn: Callable = Callable()


func setup(p_kind: String, p_size: Vector3, p_tag: String = "") -> void:
	kind = p_kind
	tag_id = p_tag
	collision_layer = 8
	collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = p_size
	col.shape = shape
	add_child(col)


func get_interact_prompt(held_box: BoxItem) -> String:
	if custom_prompt_fn.is_valid():
		return str(custom_prompt_fn.call(held_box))
	if held_box != null:
		return prompt_held
	return "" if requires_box else prompt_empty


func trigger(held_box: BoxItem) -> void:
	emit_signal("used", self, held_box)
