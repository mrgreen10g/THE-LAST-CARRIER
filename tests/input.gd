extends SceneTree

var app
func _initialize():
	run.call_deferred()

func click_at(x,y):
	var point=Vector2(x,y)
	var motion=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	await process_frame
	for state in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=state
		root.push_input(event,true)
		await process_frame

func key(code):
	for state in [true,false]:
		var event=InputEventKey.new()
		event.physical_keycode=code
		event.pressed=state
		root.push_input(event,true)
		await process_frame

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.g=preload("res://scripts/journey.gd").new()
	app.road.g=app.g
	app.g.disk=false
	app.render()
	await process_frame
	print(root.get_visible_rect())
	await click_at(330,552)
	print("Menu click: ",app.screen)
	await click_at(1010,392)
	print("Choose route: ",app.screen)
	await click_at(236,463)
	await click_at(804,458)
	await click_at(1374,774)
	print("Board: ",app.screen)
	if app.screen!="ride":
		quit(1)
		return
	await key(KEY_K)
	await click_at(884,575)
	await key(KEY_ESCAPE)
	await key(KEY_F)
	if app.g.r.lamp or app.g.r.talked!=[4]:
		printerr("Dialog or lamp failed")
		quit(1)
		return
	await key(KEY_SPACE)
	if not app.riding:
		quit(1)
		return
	await key(KEY_ESCAPE)
	var frozen=app.elapsed
	await process_frame
	if app.elapsed!=frozen:
		quit(1)
		return
	await key(KEY_ESCAPE)
	app.elapsed=14.998
	app.accuracy=11
	for i in 6: await process_frame
	await key(KEY_ENTER)
	await key(KEY_1)
	print("End of input test: ",app.g.r.node," ",app.g.r.result)
	quit(0 if app.g.r.node=="water" and app.g.r.flags.get("water",false) else 1)
