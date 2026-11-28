class_name CraftingRecipe
extends Resource

@export var recipe_id: StringName = &""
@export var display_name: String = ""
@export var ingredients: Dictionary = {}
@export var output_item: StringName = &""
@export var output_amount: int = 1
@export var station: StringName = &"hand"
@export_multiline var success_message: String = ""
