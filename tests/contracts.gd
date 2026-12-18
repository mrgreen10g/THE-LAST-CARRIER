extends SceneTree

const G=preload("res://scripts/journey.gd")
const TEST_SAVE="user://contracts_test.json"
var failures=0

func check(passed,message):
	if not passed:
		printerr("FAIL: ",message)
		failures+=1

func _init():
	var g=G.new()
	g.save_path=TEST_SAVE
	g.start(1,[6,5])
	g.r.time=200
	g.r.node="delta"
	g.choose(0)
	check(g.flag("bridge_lit") and g.flag("burn"),"bridge and count conflict")
	g.advance()
	check(g.r.node=="bridge","route dispatch")
	check(g.use("tea"),"consume herbs")
	g.choose(2,1)
	var h=G.new()
	h.save_path=TEST_SAVE
	h.restore()
	check(h.r.result.roll.face==1 and h.r.result.roll.mod==8 and not h.r.result.roll.ok,"restore failed roll")
	check(h.p.bag.tea==0 and h.r.tea==0,"no infinite herbs")
	check(h.r.hp==5 and h.r.time==275,"restore price of failure")
	h.advance()
	h.toggle_light()
	check(h.change_seat(5) and h.bonus(0)[0]==5,"move forward")
	check(not h.change_seat(6),"one move per stop")
	h.r.time=540
	h.settle()
	check(h.r.bill.income==64,"dawn payout for living ferryman only")
	g=G.new()
	g.disk=false
	g.start(0,[1,3])
	g.r.node="fork"
	g.choose(0)
	check(g.oath(3) and not g.oath(1),"chapel conflict")
	g.advance()
	g.p.bag.charm=1
	g.choose(0)
	check(g.oath(3) and g.oath(1),"charm covers both contracts")
	g.advance()
	g.r.hp=1
	g.ride(0)
	check(not g.use("parts"),"no resurrection after breakdown")
	g.advance()
	check(g.r.node=="end" and not g.r.bill.income,"breakdown")
	g.close_run()
	g.p.gold=300
	check(g.shop("seat") and not g.shop("seat") and g.seats()==3,"seat purchase")
	check(g.shop("deed"),"ownership")
	g.start(0,[0,1,2])
	g.r.time=510
	g.settle()
	check(g.r.bill.rent==0 and g.fare(2)==30,"late premium and ownership")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(TEST_SAVE+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE+suffix))
	print("Contract and save test failures: ",failures)
	quit(failures)
