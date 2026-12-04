class_name EventData; extends Resource;

## The time the event is set to take place.
var strum_time:float = 0.0
## The name of the event.
var event:String = ''
## The values of the event. Usually an array, but if an event has keys instead,
## they will all be inside the first array element. i.e. [code]event.values[0].thing[/code]
var values:Array[Variant] = []
# psych events should be [strum_time, [eventname, value1, value2], [eventname, value1, ...]] and so on
func _init(new_event, type:int = Chart.LEGACY) -> void:
	if new_event == null: return
	match type:
		Chart.V_SLICE:
			strum_time = new_event.t
			event = new_event.e
			values.append(new_event.v)
		Chart.CODENAME:
			strum_time = new_event.time
			event = new_event.name
			values.append_array(new_event.params)
			if event == 'Change Character' or event == 'Camera Movement':
				values[0] = abs(values[0] - 1) # flip it, since bf is 0 and dad is 1 here
			#print([event, strum_time, values])
		_:
			strum_time = new_event[0]
			event = new_event[1][0]
			for val in new_event[1]:
				if val == event: continue # das the event name dont need that....
				values.append(val)

static func return_as_format(data:EventData, format:int = Chart.LEGACY) -> Variant:
	var base_format = [0, '']
	match format:
		Chart.V_SLICE: base_format = {t = data.strum_time, e = data.event, v = data.values[0]}
		Chart.CODENAME:
			base_format = {time = data.strum_time, name = data.event}
			var val = data.values[0]
			if data.event == 'Change Character' or data.event == 'Camera Movement':
				val = abs(val - 1)
		_: base_format = [data.strum_time, [data.event, str(data.values[0]), str(data.values[1])]]

	return base_format
