extends RefCounted

# A run is plain data so a save can restore even an unresolved encounter.
var save_path = "user://road_v1.json"
const SKILLS = ["Красноречие", "Ремесло", "Чутьё", "Воля"]
const TALENTS = [3, 3, 2, 2]
const ROADS = ["Трое до рассвета", "Вода помнит имена"]
const LOCATIONS = ["Постоялый двор", "Чёрный бор", "Королевский тракт", "Сечевое поле", "Гнилые топи", "Мост мертвецов", "Родовой склеп", "Белый Яр"]
const ITEMS = {
	"oats": ["Овёс", 7, "Восстанавливает 4 силы лошади."],
	"parts": ["Деталь", 12, "Чинит повозку на 3 или спасает на мосту."],
	"charm": ["Оберег", 14, "Защищает от нечисти в особых встречах."],
	"tea": ["Травы", 8, "Дают +3 к следующей проверке этой ночью."]
}
const UPGRADES = {
	"tack": ["Кожаная упряжь", 50, "Первый и третий перегоны не утомляют коня."],
	"glass": ["Ведьмино стекло", 60, "Ещё +2 к чутью при свете. Видны тайные пути."],
	"seat": ["Откидная скамья", 70, "Третье место для пассажира."],
	"rim": ["Стальные ободья", 65, "Прочность 11 вместо 8. Ремесло +1."],
	"deed": ["Выкуп повозки", 180, "Больше никакой аренды. Вы хозяин тракта."]
}
# Name, fare, premium, destination, oath, ability, skill, conversation, secret.
const PEOPLE = [
	["Ратмир", 36, 22, "Сечевое поле", "Остановить у полка", "Удержит напор мёртвых.", 1, "«Слышь? Снова сбор. Уложи меня там, где наши стоят. В кармане письмо. Сорок лет всё некому передать».", "Его рота держит переправу, пока не получит приказ об отступлении. Приказ зашит у него в подкладке."],
	["Бабка Ягая", 48, 32, "Старый погост", "Не стоять у часовни", "Знает язык лесных тварей.", 3, "«Сядь поближе, милок. За левым ухом у тебя сколько лет ни ездил, а всё пахнет молоком». Из корзины ей вторит тоненькое эхо.", "Под платком у неё птичий череп. Она собирает последние слова умерших и продаёт их родне."],
	["Купец Савва", 30, 30, "Белый Яр", "У ворот до 04:30", "Знает цену чужому молчанию.", 0, "«Положи руку на сумку. Слышишь тиканье? Отец такие часы при жизни носил. Я только хотел успеть к открытию лавки».", "Савва вынул часы из гроба. Стрелки идут вспять, к минуте, когда его отец был ещё жив."],
	["Брат Тихон", 24, 21, "Часовня", "Остановить у часовни", "Благословит уставшую лошадь.", 3, "«Ряса брата моего. А я пекарь. Он очень просил помянуть его в часовне. Да ты хлеб-то возьми, чего смотришь».", "Тихон и вправду пекарь. Каждую неделю он разносит ржаные караваи по пустым деревням."],
	["Ульяна", 38, 28, "Затонувшая звонница", "Пройти по топи", "Помнит тропу под водой.", 2, "«Если услышишь от воды моё имя, не отвечай. Я здесь, на скамье». В складках платья серебрится малёк.", "Звонареву дочь привязали к колоколу. Каждую ночь она выныривает на один удар сердца."],
	["Граф Вышеградский", 65, 45, "Родовой склеп", "Без света в пути с 00:00", "Не боится мелкой нежити.", 0, "«Единственное, что мне осталось от имения, — семейное место под плитой. Вы удивитесь, как выросла плата за землю».", "Он пьёт кровь собственных потомков. Утром от графа останется лишь красная пыль."],
	["Перевозчица Рута", 34, 30, "Мельничная пристань", "Пройти мост при свете", "Может связать сломанную ось.", 1, "«Я дочери косу плела, вот так же, в три пряди. Ты вглядись в воду. Мне всё кажется, с того берега кто-то машет».", "Рута привязала к колоколу дочь по приказу графа. С тех пор плетёт верёвки, которые сами развязываются."],
	["Безымянный", 40, 35, "Последняя верста", "Не называть себя", "Прячет экипаж от чужих глаз.", 2, "«Мне бы адресок. До последней версты и ещё на шаг. Да ты не торопись, я с тобой уже ездил. Ты тогда был помладше».", "В плаще сидит твоя тень. Она выучила дорогу и ждёт, когда ты отдашь ей ещё и имя."]
]
var p = {"gold":32, "nights":0, "rep":0, "owns":[], "lore":[], "bag":{"oats":1, "parts":1, "tea":1, "charm":0}, "wins":[0,0], "volume":0.65, "motion":true, "history":[], "seen":[]}
var r = {}
var disk = true
var save_error = false

func persist():
	if not disk: return
	var tmp = save_path+".tmp"
	var file = FileAccess.open(tmp, FileAccess.WRITE)
	if not file:
		save_error = true
		return
	file.store_string(JSON.stringify({"version":1,"profile":p,"run":r}))
	file.close()
	var dir = DirAccess.open("user://")
	if dir.file_exists(save_path):
		dir.rename(save_path,save_path+".bak")
	save_error = dir.rename(tmp,save_path) != OK

func restore():
	for path in [save_path, save_path+".tmp", save_path+".bak"]:
		if not FileAccess.file_exists(path): continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("version")==1 and data.has("run") and data.has("profile"):
			p.merge(_ints(data.profile),true)
			r = _ints(data.run)
			return

func _ints(v):
	if v is Dictionary:
		for k in v: v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size(): v[i] = _ints(v[i])
	elif v is float and is_equal_approx(v,round(v)): return int(v)
	return v

func owned(k): return k in p.owns
func seats(): return 3 if owned("seat") else 2
func max_hp(): return 11 if owned("rim") else 8
func has(id): return id in r.party
func flag(k): return r.flags.get(k,false)
func late(): return r.time >= 540
func hour(t=-1):
	if t < 0: t = r.time
	return "%02d:%02d" % [int((1200+t)/60)%24,t%60]
func phase():
	if late(): return "РАССВЕТ"
	if r.time >= 420: return "ПЕРЕД РАССВЕТОМ"
	return "ГЛУБОКАЯ НОЧЬ" if r.time >= 240 else "ВЕЧЕР"
func start(road, party):
	r = {"road":road,"party":party.duplicate(),"time":0,"hp":max_hp(),"horse":10,"lamp":true,
		"node":"ride1","loc":1 if road==0 else 4,"flags":{},"talked":[],"tea":0,"log":[],
		"start":p.gold,"result":{},"variant":randi_range(0,1),"seed":randi_range(1,99000)}
	persist()

func shop(k):
	var permanent = k in UPGRADES
	var cost = UPGRADES[k][1] if permanent else ITEMS[k][1]
	if p.gold < cost or (permanent and (owned(k) or not r.is_empty())): return false
	if not permanent and p.bag[k]>=6: return false
	p.gold -= cost
	if permanent: p.owns.append(k)
	else: p.bag[k]+=1
	persist()
	return true

func use(k):
	if p.bag[k]<=0 or r.is_empty() or r.hp<=0 or late() or r.node=="end": return false
	match k:
		"tea":
			if r.tea>0: return false
			r.tea=3
		"parts":
			if r.hp>=max_hp(): return false
			r.hp=mini(max_hp(),r.hp+3)
		"oats":
			if r.horse>=10: return false
			r.horse=mini(10,r.horse+4)
		_: return false
	p.bag[k]-=1
	persist()
	return true

func talk(id):
	if id in r.talked: return
	r.talked.append(id)
	if id==3: r.horse=mini(10,r.horse+2)
	r.log.push_front("Разговор · "+PEOPLE[id][0]+"  +1 к навыку")
	persist()

func bonus(skill):
	var notes = []
	var n = TALENTS[skill]
	if skill==1 and owned("rim"):
		n+=1
		notes.append("ободья +1")
	if skill==2 and r.lamp:
		n+=3 if owned("glass") else 1
		notes.append("свет +3" if owned("glass") else "свет +1")
	for id in r.party:
		if flag("lost"+str(id)) or PEOPLE[id][6]!=skill: continue
		if id == r.party[0]:
			n+=2
			notes.append(PEOPLE[id][0]+" +2")
		if id in r.talked:
			n+=1
			notes.append("беседа +1")
	if r.tea: notes.append("травы +3")
	return [n+r.tea, ", ".join(notes)]

func change_seat(id):
	if not has(id) or r.party[0]==id or flag("lost"+str(id)) or not r.result.is_empty(): return false
	if flag("moved_"+r.node) or r.time>=530 or r.node=="end": return false
	var index=r.party.find(id)
	r.party[index]=r.party[0]
	r.party[0]=id
	apply_fx({"time":10,"moved_"+r.node:true})
	r.log.push_front(hour()+"   На козлах теперь "+PEOPLE[id][0]+"   +10 мин")
	persist()
	return true

func toggle_light():
	r.lamp = not r.lamp
	persist()

func oath(id):
	match id:
		0: return flag("regiment")
		1: return not flag("chapel") or flag("forgiven")
		2: return r.time<510
		3: return flag("chapel")
		4: return flag("bog")
		5: return not flag("burn")
		6: return flag("bridge_lit")
		7: return not flag("name")
	return false

func fare(id):
	var lost = r.hp<=0 or (id in [2,4,5,7] and late()) or flag("lost"+str(id))
	if lost: return 0
	return PEOPLE[id][1]+(PEOPLE[id][2] if oath(id) else 0)

func settle():
	if r.node=="end": return
	var income=0
	var delivered=0
	var rows=[]
	for id in r.party:
		var n=fare(id)
		income+=n
		if n>0: delivered+=1
		rows.append([id,n])
	var rent=0 if owned("deed") else mini(12,income)
	var fee=mini(p.gold+income-rent, 12 if r.hp==0 else 0)
	p.gold+=income-rent-fee
	p.nights+=1
	p.rep+=delivered
	if delivered>0: p.wins[r.road]+=1
	if p.nights<=2 and p.bag.oats==0: p.bag.oats=1
	r.node="end"
	r.bill={"rows":rows,"income":income,"rent":rent,"fee":fee,"net":p.gold-r.start}
	r.result={}
	p.history.push_front("%s   •   %s   •   %d/%d   •   %+d зол." % [ROADS[r.road],hour(),delivered,r.party.size(),r.bill.net])
	p.history.resize(mini(6,p.history.size()))
	persist()

func abandon():
	r.hp=0
	r.flags.retired=true
	settle()

func close_run():
	r={}
	persist()

func learn(id):
	if not id in p.lore:
		p.lore.append(id)
		r.log.push_front("Тайна раскрыта · "+PEOPLE[id][0])

func apply_fx(e):
	var note=[]
	# The count measures exposure only during actions that advance time.
	if e.get("time",0)>0 and r.time+e.time>=240 and r.lamp and has(5) and not flag("lost5") and not flag("burn"):
		r.flags.burn=true
		note.append("Граф увидел свет. Премия потеряна")
	for k in e:
		var v=e[k]
		match k:
			"time": r.time+=v
			"hp": r.hp=clampi(r.hp+v,0,max_hp())
			"horse": r.horse=clampi(r.horse+v,0,10)
			"gold": p.gold=maxi(0,p.gold+v)
			"oats","parts","tea","charm": p.bag[k]=clampi(p.bag[k]+v,0,6)
			"join":
				if not has(v) and r.party.size()<seats(): r.party.append(v)
			"reveal": learn(v)
			"reunion":
				r.flags.reunion=true
				learn(4)
			"light": r.lamp=v
			"loc": r.loc=v
			_: r.flags[k]=v
	if r.horse==0 and r.hp>0:
		r.horse=4
		r.time+=55
		note.append("Конь выбился из сил. Привал +55 мин, силы +4")
	return note

func available(e):
	for k in e:
		if k=="gold" and p.gold+e[k]<0: return false
		if k in ITEMS and p.bag[k]+e[k]<0: return false
		if k=="join" and r.party.size()>=seats(): return false
	return true

func stats():
	return [r.time,r.horse,r.hp,p.gold,p.bag.oats,p.bag.parts,p.bag.charm,p.bag.tea]

func resolve(title,story,next,fx,roll={}):
	var before=stats()
	var unlocked=p.lore.size()
	var note=apply_fx(fx)
	if unlocked<p.lore.size(): note.append("Новая тайна в журнале [J]")
	if "chapel" in fx and has(1): note.append("Ягая отказывается платить премию")
	if "bridge" in fx and has(6) and not flag("bridge_lit"): note.append("Рута осталась без света. Премия потеряна")
	if "name" in fx and has(7): note.append("Безымянный забрал премию")
	var after=stats()
	var diff=[]
	var names=[" мин"," сил"," прочн."," зол."," овёс"," дет."," оберег"," травы"]
	for i in before.size():
		if after[i]!=before[i]: diff.append(("%+d" % (after[i]-before[i]))+names[i])
	if r.hp==0:
		next="end"
		note.append("Ось лопнула. Придётся бросить заказы.")
	elif late():
		next="end"
		note.append("Встало солнце. Путь окончен.")
	r.result={"title":title,"story":story,"changes":"    ".join(diff),"note":"  ".join(note),"roll":roll,"next":next}
	r.log.push_front(hour()+"   "+title+"   "+"  ".join(diff))
	persist()

func advance():
	if r.result.is_empty(): return
	r.node=r.result.next
	r.result={}
	if r.node=="end":
		r.node="arrival"
		settle()
		return
	if r.node=="ride4" and r.road==0 and has(2) and (flag("key") or flag("haunt")) and not flag("clock_end"): r.node="clock"
	if r.node=="ride4" and r.road==1 and (r.variant==1 or flag("cold")) and not flag("ferry_end"): r.node="ferry"
	if r.node.begins_with("ride"):
		r.loc=[0,1,1,3,2][leg()] if r.road==0 else [0,4,5,4,6][leg()]
	else: r.loc = scene().loc
	persist()

func leg(): return int(r.node.right(1))
func ride_cost():
	return 2 if leg()%2==0 else (0 if owned("tack") else 1)
func ride_minutes(): return [0,70,80,85,70][leg()]
func ride_next():
	return [["","relic","fork","call","last"],["","water","delta","bell","gate"]][r.road][leg()]
func ride(quality):
	var fx={"time":ride_minutes(),"horse":-ride_cost()}
	var story="Конь сам выбирает дорогу. Копыта осторожно пробуют каждую доску."
	var title="Тихий шаг"
	if quality<0: fx.time+=25
	elif quality>=0.60:
		title="Ровная рысь"
		story="Вожжи поют в лад с бубенцами. На верстовом столбе ещё не остыла смола."
		fx.time-=15
		fx.horse+=1
	elif quality>=0.30:
		title="Перегон пройден"
		story="Под ободьями хрустит гравий. За спиной на миг становится тихо."
	else:
		title="Рваный ход"
		story="Резкий рывок. Из колеса вылетает спица, но обод держит."
		fx.hp=-1
	var moments=[
		["От колёс тянутся две колеи, а под луной за повозкой блестит третья.", "Из кустов доносится колокольный звон. На твоей упряжи нет ни одного бубенца.", "Кони на поле стоят смирно, как на смотре. Каждую стреноженную тень держит за узду туман.", "В первом окне уже горит свет. За стёклами других домов тебя провожают глазами."],
		["Вдоль дороги расцветают кувшинки. Их белые головы поворачиваются вам вслед.", "По тёмной воде мимо вас проплывает телега с горящими свечами вместо колёс.", "На каждое копыто приходится два всплеска. Из глубины поднимается точная копия дороги.", "Серебряная трава шуршит под ободьями. В склепе беспокойно ворочаются камни."]
	]
	if quality<0 or quality>=0.3: story=moments[r.road][leg()-1]
	resolve(title,story,ride_next(),fx)

func choose(i,forced=0):
	if not r.result.is_empty(): return
	var c=scene().opts[i]
	if not available(c.fx): return
	var roll={}
	var passed=true
	if c.skill>=0:
		var mod=bonus(c.skill)[0]
		var face=forced if forced else randi_range(1,20)
		passed=face+mod>=c.dc
		roll={"face":face,"skill":SKILLS[c.skill],"mod":mod,"dc":c.dc,"ok":passed}
		r.tea=0
	resolve(c.label, c.story if passed else c.miss, c.next if passed or c.alt=="" else c.alt, c.fx if passed else c.bad, roll)

func opt(label,hint,next,story,fx={},skill=-1,dc=0,miss="",bad={},alt=""):
	return {"label":label,"hint":hint,"next":next,"story":story,"fx":fx,"skill":skill,"dc":dc,"miss":miss,"bad":bad,"alt":alt}

func scene():
	return preload("res://scripts/stories.gd").new().encounter(self)
