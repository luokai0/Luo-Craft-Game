extends Control
class_name LuoCharacterScreen

signal close_requested
signal equip_requested(item_id: String)
signal unequip_requested(slot_id: String)
signal use_requested(item_id: String)
signal ability_requested(ability_id: String)

const GOLD := Color("#f2ca75")
const TEXT := Color("#edf5ff")
const MUTED := Color("#9fb9d7")
const SLOTS := {"head":"Head","chest":"Chest","hands":"Hands","legs":"Legs","weapon":"Weapon","shield":"Shield"}
const ITEMS := {
 "wood":{"name":"Wood","icon":"🪵","kind":"material"},
 "stone":{"name":"Stone","icon":"🪨","kind":"material"},
 "fiber":{"name":"Fiber","icon":"🌿","kind":"material"},
 "berries":{"name":"Wild Berries","icon":"🫐","kind":"food"},
 "axe":{"name":"Stone Axe","icon":"🪓","kind":"tool"},
 "pickaxe":{"name":"Stone Pickaxe","icon":"⛏","kind":"tool"},
 "torch":{"name":"Field Torch","icon":"🔥","kind":"tool"},
 "iron_sword":{"name":"Frontier Blade","icon":"⚔","kind":"weapon","slot":"weapon","stats":"STR +4 • DEX +2"},
 "hide_hood":{"name":"Hunter's Hood","icon":"♜","kind":"armor","slot":"head","stats":"INT +2 • VIT +1"},
 "traveler_vest":{"name":"Traveler's Vest","icon":"🛡","kind":"armor","slot":"chest","stats":"VIT +3 • STR +1"},
 "grip_gloves":{"name":"Trail Gloves","icon":"✥","kind":"armor","slot":"hands","stats":"STR +1 • DEX +1"},
 "trail_boots":{"name":"Trail Boots","icon":"🥾","kind":"armor","slot":"legs","stats":"DEX +2 • VIT +1"},
 "wood_shield":{"name":"Woodland Shield","icon":"🛡️","kind":"shield","slot":"shield","stats":"VIT +2"}
}
const SKILLS := [{"id":"mend","name":"Mend","icon":"✚"},{"id":"dash","name":"Dash","icon":"➤"},{"id":"fortify","name":"Fortify","icon":"⬡"},{"id":"forager","name":"Forager","icon":"🍃"},{"id":"emberlight","name":"Emberlight","icon":"✦"},{"id":"watersense","name":"Water Sense","icon":"💧"}]

var data: Dictionary = {}
var selected_item := ""
var grid: GridContainer
var item_name: Label
var item_detail: Label
var equip_button: Button
var use_button: Button
var bars: Dictionary = {}
var attrs: Dictionary = {}
var gear_buttons: Dictionary = {}
var skill_buttons: Dictionary = {}
var _screen_tween: Tween

func _ready() -> void:
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter = Control.MOUSE_FILTER_STOP
 pivot_offset_ratio = Vector2(0.5, 0.5)
 _build()

func animate_open() -> void:
 visible = true
 if is_instance_valid(_screen_tween) and _screen_tween.is_running():
  _screen_tween.kill()
 modulate.a = 0.0
 scale = Vector2(0.965, 0.965)
 _screen_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
 _screen_tween.tween_property(self, "modulate:a", 1.0, 0.20)
 _screen_tween.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func animate_close() -> void:
 if not visible:
  return
 if is_instance_valid(_screen_tween) and _screen_tween.is_running():
  _screen_tween.kill()
 _screen_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
 _screen_tween.tween_property(self, "modulate:a", 0.0, 0.14)
 _screen_tween.tween_property(self, "scale", Vector2(0.985, 0.985), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
 _screen_tween.chain().tween_callback(func() -> void:
  visible = false
  modulate.a = 1.0
  scale = Vector2.ONE
 )

func _style(fill: Color, edge: Color = GOLD) -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color = fill
 s.border_color = edge
 s.set_border_width_all(2)
 s.set_corner_radius_all(9)
 s.content_margin_left = 9
 s.content_margin_right = 9
 s.content_margin_top = 7
 s.content_margin_bottom = 7
 return s

func _label(value: String, size: int = 15, color: Color = TEXT) -> Label:
 var l := Label.new()
 l.text = value
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",color)
 l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 return l

func _button(b: Button, fill: Color = Color("#172d4a")) -> void:
 b.focus_mode = Control.FOCUS_ALL
 b.add_theme_font_size_override("font_size",14)
 b.add_theme_color_override("font_color",TEXT)
 b.add_theme_stylebox_override("normal",_style(fill,Color("#527fa8")))
 b.add_theme_stylebox_override("hover",_style(Color("#234d70"),Color("#8ce6ff")))
 b.add_theme_stylebox_override("pressed",_style(Color("#17627a"),Color("#f5d88d")))
 b.add_theme_stylebox_override("focus",_style(Color("#234d70"),Color.WHITE))

func _build() -> void:
 var shade := ColorRect.new()
 shade.color = Color(0.012,0.025,0.065,0.82)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(shade)
 var frame := PanelContainer.new()
 frame.set_anchors_preset(Control.PRESET_CENTER)
 frame.position = Vector2(-590,-326)
 frame.size = Vector2(1180,652)
 frame.add_theme_stylebox_override("panel",_style(Color("#101d35"),Color("#d7b56d")))
 add_child(frame)
 var root := VBoxContainer.new()
 root.add_theme_constant_override("separation",7)
 frame.add_child(root)
 var header := HBoxContainer.new()
 root.add_child(header)
 var heading := _label("✧  CHARACTER  •  INVENTORY  •  EQUIPMENT",22,GOLD)
 heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(heading)
 var close := Button.new()
 close.text = "✕  CLOSE"
 _button(close,Color("#482b38"))
 close.pressed.connect(func(): close_requested.emit())
 header.add_child(close)
 var line := HSeparator.new()
 line.add_theme_color_override("separator",GOLD)
 root.add_child(line)
 var columns := HBoxContainer.new()
 columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
 columns.add_theme_constant_override("separation",9)
 root.add_child(columns)

 var inv := _section("INVENTORY  •  FIELD PACK")
 inv.custom_minimum_size.x = 330
 inv.size_flags_vertical = Control.SIZE_EXPAND_FILL
 columns.add_child(inv.get_parent())
 var scroll := ScrollContainer.new()
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 inv.add_child(scroll)
 grid = GridContainer.new()
 grid.columns = 4
 grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 grid.add_theme_constant_override("h_separation",6)
 grid.add_theme_constant_override("v_separation",6)
 scroll.add_child(grid)
 item_name = _label("Select an item",16,GOLD)
 inv.add_child(item_name)
 item_detail = _label("Choose an item to inspect it.",12,MUTED)
 inv.add_child(item_detail)
 var actions := HBoxContainer.new()
 inv.add_child(actions)
 equip_button = Button.new()
 equip_button.text = "EQUIP"
 _button(equip_button)
 equip_button.pressed.connect(func(): equip_requested.emit(selected_item))
 actions.add_child(equip_button)
 use_button = Button.new()
 use_button.text = "USE"
 _button(use_button)
 use_button.pressed.connect(func(): use_requested.emit(selected_item))
 actions.add_child(use_button)

 var status := _section("CHARACTER STATUS")
 status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 status.custom_minimum_size.x = 340
 status.size_flags_vertical = Control.SIZE_EXPAND_FILL
 columns.add_child(status.get_parent())
 var portrait := PanelContainer.new()
 portrait.custom_minimum_size.y = 120
 portrait.add_theme_stylebox_override("panel",_style(Color("#142a49"),Color("#6cb9dd")))
 status.add_child(portrait)
 var portrait_text := _label("✧  AETHERWILD  ✧\nTHE FRONTIER WANDERER",18,GOLD)
 portrait_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 portrait_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 portrait.add_child(portrait_text)
 for key in ["health","stamina","mana","hunger","thirst"]:
  var row := VBoxContainer.new()
  row.add_theme_constant_override("separation",1)
  status.add_child(row)
  row.add_child(_label(key.to_upper(),11,MUTED))
  var bar := ProgressBar.new()
  bar.custom_minimum_size.y = 14
  bar.show_percentage = false
  bar.add_theme_stylebox_override("background",_style(Color("#0c1628"),Color("#527fa8")))
  bar.add_theme_stylebox_override("fill",_style(Color("#a33b32") if key=="health" else (Color("#397eae") if key=="mana" else Color("#b18a3d")),Color("#e0c27b")))
  row.add_child(bar)
  bars[key] = bar
 status.add_child(_label("ATTRIBUTES",15,GOLD))
 for key in ["strength","dexterity","intelligence","vitality"]:
  var l := _label(key.to_upper()+"  10",13,TEXT)
  status.add_child(l)
  attrs[key] = l

 var gear := _section("EQUIPMENT")
 gear.custom_minimum_size.x = 340
 gear.size_flags_vertical = Control.SIZE_EXPAND_FILL
 columns.add_child(gear.get_parent())
 var silhouette := _label("◇  HEAD  ◇\n\nHANDS   [ HERO ]   CHEST\n\n◇  LEGS  ◇",16,MUTED)
 silhouette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 gear.add_child(silhouette)
 for slot in ["head","chest","hands","legs","weapon","shield"]:
  var b := Button.new()
  b.custom_minimum_size.y = 36
  b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  b.text = SLOTS[slot]+"  •  Empty"
  _button(b)
  b.pressed.connect(_request_unequip.bind(slot))
  gear.add_child(b)
  gear_buttons[slot] = b
 gear.add_child(_label("Equipped gear changes your real attributes, movement, stamina and survival.",11,MUTED))

 root.add_child(_label("ABILITIES  •  TAP TO ACTIVATE",15,GOLD))
 var skill_row := HBoxContainer.new()
 skill_row.add_theme_constant_override("separation",6)
 root.add_child(skill_row)
 for skill in SKILLS:
  var b := Button.new()
  b.custom_minimum_size = Vector2(0,55)
  b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  b.text = str(skill.icon)+"\n"+str(skill.name)
  _button(b,Color("#193453"))
  var skill_id := str(skill.id)
  b.pressed.connect(_request_ability.bind(skill_id))
  skill_row.add_child(b)
  skill_buttons[skill_id] = b

func _section(title_text: String) -> VBoxContainer:
 var panel := PanelContainer.new()
 panel.add_theme_stylebox_override("panel",_style(Color("#172945"),Color("#5d94bd")))
 var box := VBoxContainer.new()
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
 box.add_theme_constant_override("separation",6)
 panel.add_child(box)
 box.add_child(_label(title_text,15,GOLD))
 return box

func refresh(state: Dictionary) -> void:
 data = state.duplicate(true)
 _refresh_inventory()
 _refresh_status()
 _refresh_gear()
 _refresh_skills()

func _refresh_inventory() -> void:
 for child in grid.get_children():
  child.queue_free()
 var inventory: Dictionary = data.get("inventory",{})
 var keys: Array = inventory.keys()
 keys.sort()
 for value in keys:
  var id := str(value)
  var count := int(inventory[id])
  if count <= 0:
   continue
  var info: Dictionary = ITEMS.get(id,{"name":id.capitalize(),"icon":"◆","kind":"material"})
  var b := Button.new()
  b.custom_minimum_size = Vector2(68,58)
  b.text = str(info.get("icon","◆"))+"\n"+str(count)
  b.tooltip_text = str(info.get("name",id))
  _button(b,Color("#244767"))
  b.pressed.connect(_select_item.bind(id))
  grid.add_child(b)
 if selected_item == "" or int(inventory.get(selected_item,0)) <= 0:
  selected_item = ""
  item_name.text = "Select an item"
  item_detail.text = "Choose an item to inspect it."
  equip_button.disabled = true
  use_button.disabled = true
 else:
  _show_selected()

func _select_item(id: String) -> void:
 selected_item = id
 _show_selected()

func _show_selected() -> void:
 var info: Dictionary = ITEMS.get(selected_item,{"name":selected_item.capitalize(),"kind":"material"})
 var count := int(data.get("inventory",{}).get(selected_item,0))
 item_name.text = str(info.get("name",selected_item))
 item_detail.text = "%s  •  Owned: %d\n%s" % [str(info.get("kind","item")).to_upper(),count,str(info.get("stats","Frontier supply"))]
 equip_button.disabled = not info.has("slot") or count <= 0
 equip_button.text = "EQUIP" if info.has("slot") else "NOT EQUIPPABLE"
 use_button.disabled = info.get("kind","") != "food" and selected_item != "torch"
 for child in grid.get_children():
  if child is Button and child.tooltip_text == str(info.get("name",selected_item)):
   child.add_theme_stylebox_override("normal",_style(Color("#214c70"),Color("#ffe29b")))

func _refresh_status() -> void:
 var values: Dictionary = data.get("bars",{})
 for key in bars:
  var b := bars[key] as ProgressBar
  b.max_value = maxf(1.0,float(values.get(key+"_max",100.0)))
  b.value = clampf(float(values.get(key,0.0)),0.0,b.max_value)
 for key in attrs:
  (attrs[key] as Label).text = key.to_upper()+"  "+str(int(data.get("attributes",{}).get(key,10)))

func _refresh_gear() -> void:
 var gear: Dictionary = data.get("equipment",{})
 for slot in gear_buttons:
  var id := str(gear.get(slot,""))
  var b := gear_buttons[slot] as Button
  b.text = SLOTS[slot]+"  •  "+(str(ITEMS.get(id,{}).get("name","Empty")) if id!="" else "Empty")
  b.disabled = id==""

func _refresh_skills() -> void:
 var cooldowns: Dictionary = data.get("cooldowns",{})
 for id in skill_buttons:
  var b := skill_buttons[id] as Button
  var left := float(cooldowns.get(id,0.0))
  b.disabled = left > 0.0
  for skill in SKILLS:
   if str(skill.id)==id:
    b.text = (str(ceilf(left))+"s" if left>0.0 else str(skill.icon))+"\n"+str(skill.name)

func _request_unequip(slot_id: String) -> void:
 unequip_requested.emit(slot_id)

func _request_ability(ability_id: String) -> void:
 ability_requested.emit(ability_id)