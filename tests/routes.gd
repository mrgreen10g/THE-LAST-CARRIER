extends SceneTree

var visits={}
var outcomes=[0,0,0]
func _init():
	seed(3798)
	for n in 600:
		var g=preload("res://scripts/journey.gd").new()
		g.disk=false
		var road=n%2
		var party=([0,1,2] if road==0 else [4,5,6]).duplicate()
		party.shuffle()
		if n%5==1: g.p.owns=["glass","tack","rim","seat"]
		if n%3==0: g.p.rep=4
		if n%4==0:
			g.p.gold=0
			for k in g.p.bag: g.p.bag[k]=0
		party.resize(1+(int(n/2)%g.seats()))
		g.start(road,party)
		var count=0
		while g.r.node!="end":
			count+=1
			if count>34:
				fail("Cycle at "+g.r.node)
				return
			visits[g.r.node]=visits.get(g.r.node,0)+1
			if randf()<0.3: g.toggle_light()
			if randf()<0.4: g.talk(g.r.party.pick_random())
			if g.r.node.begins_with("ride"):
				g.ride([-1.0,0.0,0.5,0.9].pick_random())
			else:
				var available=[]
				var sc=g.scene()
				for i in sc.opts.size():
					if g.available(sc.opts[i].fx): available.append(i)
				if available.is_empty():
					fail("No action "+g.r.node)
					return
				g.choose(available.pick_random(),1 if n%7==0 else 20 if n%9==0 else 0)
			if g.r.result.is_empty() or g.p.gold<0:
				fail("Invalid result "+g.r.node)
				return
			g.advance()
		outcomes[0 if g.r.hp==0 else 1 if g.late() else 2]+=1
		var gold=g.p.gold
		g.settle()
		if g.p.gold!=gold or g.p.nights!=1:
			fail("Repeated payout")
			return
	print("600 runs OK. Broken, late, on time: ",outcomes," Visits ",visits)
	quit()

func fail(reason):
	printerr(reason)
	quit(1)
