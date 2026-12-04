extends Node

const ALERT = preload('res://game/objects/ui/alert_window.tscn')
enum {CHECK, ERROR, WARN, INFO}

var all_alerts:Dictionary[String, AlertWindow] = {}

var alert_count:int:
	get: return all_alerts.size()

func make_alert(id:String = '', type:int = CHECK) -> AlertWindow:
	if all_alerts.has(id):
		var old_alert:AlertWindow = all_alerts[id]
		if !old_alert or !is_instance_valid(old_alert):
			all_alerts.erase(id)
		else:
			old_alert.refresh()
			return old_alert

	var new_alert:AlertWindow = ALERT.instantiate()
	var type_str:String = 'CHECK'
	match type:
		WARN: type_str = 'WARN'
		ERROR: type_str = 'ERROR'

	new_alert.alert_type = type_str
	DebugInfo.add_child(new_alert)
	new_alert.id = alert_count
	new_alert.text = 'N/A' if id.is_empty() else id
	new_alert.name = id

	all_alerts[id] = new_alert
	return new_alert

func remove(id:String) -> void:
	for i in all_alerts.keys():
		if i != id and is_instance_valid(i): continue
		all_alerts.erase(i)
