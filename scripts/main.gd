extends "res://scripts/controls.gd"

var screen="menu"
var popup=""
var route=0
var party=[]
var passenger=0
var closing=false
var riding=false
var elapsed=0.0
var accuracy=0.0
var tension=0.5
var grip
var needle
var band
var distance_bar
var rhythm
var banner
var target=0.5
const DURATION=15.0
var rolling=false
var page_id=0
var capture=false
var lore_id=0
var test_mode=false

func _ready():
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	test_mode="--showcase" in args or "--smoke" in args
	g.disk=not test_mode
	setup()
	if test_mode:
		g=G.new()
		g.disk=false
		road.g=g
		AudioServer.set_bus_mute(0,true)
	render()
	if test_mode: showcase.call_deferred()

func go(dest):
	popup=""
	screen=dest
	render()

func overlay(name_key=""):
	popup=name_key
	render()

func render():
	page_id+=1
	clear_ui()
	road.mode=screen
	road.loc=-1
	road.moving=riding and popup==""
	soundtrack("marsh" if (screen!="menu" and route==1) else "night")
	if road.moving and not hooves.playing and sound_enabled(): hooves.play()
	elif not road.moving: hooves.stop()
	match screen:
		"menu": home()
		"select": routes()
		"passengers": boarding()
		"ride","event": journey()
		"end": ending()
	if popup!="":
		for child in ui.get_children():
			if child is Button: child.focus_mode=Control.FOCUS_NONE
		keys.clear()
		var dim=bar(0,0,1600,900,Color(.005,.012,.02,.78))
		dim.mouse_filter=Control.MOUSE_FILTER_STOP
		match popup:
			"settings","pause": settings()
			"quit": confirmation()
			"help": instructions()
			"credits": credits()
			"book": book()
			"shop","bag": market()
			"party": contracts()
	if g.save_error: txt("Не удалось сохранить игру",20,866,550,30,18,RED)

func resume():
	if g.r.is_empty():
		go("select")
		return
	route=g.r.road
	if g.r.node=="end": go("end")
	elif g.r.node.begins_with("ride") and g.r.result.is_empty(): go("ride")
	else: go("event")

func home():
	fade(0,656,1600,246,.64)
	sigil(355,126,"lantern",GOLD,1.35)
	for x in [188,400]: bar(x,126,122,1,EDGE)
	for x in [185,525]: diamond(x,126,6,GOLD)
	txt("ПОСЛЕДНИЙ",48,180,617,85,63,IVORY,C,0,false,8)
	txt("ВОЗЧИК",32,245,651,145,112,GOLD,C,0,false,7)
	ornament(355,406,466)
	txt("После заката дороги принадлежат мёртвым.",52,424,606,46,22,PALE,C)
	var first="Выйти на тракт" if g.r.is_empty() else "Продолжить рейс"
	if not g.r.is_empty() and g.r.node=="end": first="Итоги рейса"
	btn(first,146,520,416,71,resume,true,true,27,KEY_ENTER)
	btn("Книга возчика",146,607,416,59,overlay.bind("book"))
	btn("Настройки",146,679,202,56,overlay.bind("settings"))
	btn("Выйти",360,679,202,56,leave)
	cap("THE LAST CARRIER     /     1.0",74,829,500,L,DULL)
	if g.p.nights>0:
		sigil(1308,842,"gold")
		txt(str(g.p.gold)+"    •    Рейсов  "+str(g.p.nights),1336,822,241,40,22,IVORY)

func leave():
	g.persist()
	shutdown()

func back_header(place_name,fn):
	btn("‹   Назад",56,42,158,50,fn)
	cap(place_name,400,52,800,C)
	sigil(1370,66,"gold")
	txt("%d зол."%g.p.gold,1399,40,158,52,25,GOLD)

func routes():
	road.loc=0
	back_header("ПОСТОЯЛЫЙ ДВОР     /     НОЧЬ  "+str(g.p.nights+1),go.bind("menu"))
	txt("Куда держим путь?",210,97,1180,85,54,IVORY,C)
	ornament(800,206,454)
	for i in 2:
		var x=102+716*i
		var b=btn("",x,252,680,434,prepare.bind(i),false,true,20,KEY_1+i)
		pic(Road.ATLAS[i],Road.area(3 if i==0 else 4),4,4,672,312,b)
		fade(4,93,672,234,1,false,b)
		bar(4,316,672,113,Color("071117ee"),b)
		cap(["I    /    СЕЧЕВОЕ ПОЛЕ","II    /    ГНИЛЫЕ ТОПИ"][i],32,214,508,L,GOLD,b)
		txt(G.ROADS[i],30,246,622,60,39,IVORY,L,0,false,0,b)
		var detail=["Мёртвый полк ждёт приказа. У городских ворот купцу понадобится каждая минута.","Под водой бьёт колокол. Граф требует темноты, а перевозчице нужен свет."][i]
		txt(detail,32,325,512,90,21,PALE,L,1,true,0,b)
		txt("›",579,311,79,106,58,GOLD,C,0,false,0,b)
		if g.p.wins[i]:
			box(473,18,185,40,INK,EDGE,b)
			txt("Рейсов   "+str(g.p.wins[i]),477,19,177,38,19,TEAL,C,1,false,0,b)
	btn("Лавка и мастерская",102,734,355,67,overlay.bind("shop"),false,true,24)
	btn("Книга возчика",477,734,275,67,overlay.bind("book"))
	btn("Как играть",770,734,220,67,overlay.bind("help"))
	var deed="Своя повозка" if g.owned("deed") else "Аренда 12 зол. за рейс"
	txt(deed,1000,733,494,35,23,GOLD,R)
	txt("Доставлено пассажиров   "+str(g.p.rep),994,769,500,32,19,PALE,R,1)
	var goal="Накопи 180 золотых, чтобы выкупить повозку." if not g.owned("deed") else "На дверце теперь твоя печать. Каждая монета достанется тебе."
	txt(goal,120,827,1360,42,20,PALE,C)

func prepare(i):
	route=i
	party=[]
	go("passengers")

func toggle_passenger(id):
	if id in party: party.erase(id)
	elif party.size()<g.seats(): party.append(id)
	render()

func boarding():
	road.loc=0
	back_header(G.ROADS[route].to_upper(),go.bind("select"))
	txt("Ночные контракты",290,85,1020,68,46,IVORY,C)
	txt("Выбери от 1 до %d попутчиков. Первый сядет рядом и даст +2 к своему навыку."%g.seats(),145,159,1310,48,22,PALE,C,1)
	for i in 3:
		var id=i+4*route
		var data=G.PEOPLE[id]
		var x=84+483*i
		var taken=id in party
		var b=btn("",x,233,466,457,toggle_passenger.bind(id),false,taken or party.size()<g.seats(),20,KEY_1+i)
		if taken: b.add_theme_stylebox_override("normal",boxstyle(Color("1d302d"),GOLD,2))
		portrait(id,121,12,224,b)
		fade(3,158,460,80,.97,false,b)
		if taken:
			box(16,16,121,36,Color("302814"),GOLD,b)
			txt("Место "+str(party.find(id)+1),17,16,119,35,18,GOLD,C,2,false,0,b)
		txt(data[0],14,233,438,48,30,IVORY,C,0,false,0,b)
		txt(data[3]+"   /   "+str(data[1])+" зол.",16,280,434,37,21,PALE,C,1,false,0,b)
		bar(42,327,382,1,EDGE,b)
		txt("+%d   %s"%[data[2],data[4]],14,336,438,42,22,GOLD,C,2,false,0,b)
		txt(data[5],12,380,442,32,19,PALE,C,1,false,0,b)
		cap(G.SKILLS[data[6]].to_upper(),37,416,392,C,TEAL,b)
	var maximum=0
	for id in party: maximum+=G.PEOPLE[id][1]+G.PEOPLE[id][2]
	txt("Занято мест   %d / %d     •     До %d зол."%[party.size(),g.seats(),maximum],86,715,846,56,28,GOLD)
	txt("В 05:00 Ульяна, граф и Безымянный исчезнут, не оставив платы." if route else "В 05:00 кончается ночь. Опоздаешь — купец не заплатит.",86,766,877,66,21,PALE,L,1,true)
	btn("Лавка",972,734,190,69,overlay.bind("shop"))
	btn("Отправиться   ›",1184,734,331,69,depart,true,not party.is_empty(),26,KEY_ENTER)

func depart():
	g.start(route,party)
	play("chime")
	resume()

func gauge(x,kind,value,limit):
	sigil(x,51,kind)
	txt("%d / %d"%[value,limit],x+27,20,123,36,21,IVORY,L,2)
	bar(x+27,61,126,6,Color("354348"))
	bar(x+27,61,126.0*value/limit,6,RED if value<=3 else TEAL if kind=="horse" else GOLD)

func hud():
	fade(0,0,1600,126,1,true)
	cap(G.ROADS[route].to_upper(),47,16,445)
	txt(G.LOCATIONS[road.loc],46,41,443,46,29,IVORY)
	sigil(646,49,"moon",GOLD,1.17)
	txt(g.hour(),667,12,210,49,35,RED if g.r.time>=450 else IVORY,C)
	txt("До рассвета   %d ч %02d мин"%[maxi(0,540-g.r.time)/60,maxi(0,540-g.r.time)%60],615,59,324,30,17,PALE,C,1)
	gauge(976,"horse",g.r.horse,10)
	gauge(1174,"wheel",g.r.hp,g.max_hp())
	sigil(1378,51,"gold")
	txt(str(g.p.gold),1402,26,90,49,24,GOLD)
	btn("II",1492,24,64,55,overlay.bind("pause"),false,true,24)
	var x=45 if screen=="event" else 360
	btn("Попутчики   [K]",x,804,207,56,open_party,false,true,20,KEY_K)
	btn("Сумка   [I]",x+221,804,166,56,overlay.bind("bag"),false,true,20,KEY_I)
	var lit=g.r.lamp
	var lamp_btn=btn("      Фонарь   [F]",x+401,804,222,56,lamp_switch,lit,true,20,KEY_F)
	sigil(x+434,832,"lantern",Color("3a2815") if lit else PALE,.7)
	btn("Журнал",x+637,804,165,56,overlay.bind("book"),false,true,20,KEY_J)
	if g.r.tea: cap("ТРАВЫ +3",x+248,867,146,C,TEAL)
	if screen=="event" and g.r.result.is_empty() and g.scene().kind=="stop":
		btn("Купить припасы",x+200,726,388,54,overlay.bind("shop"))

func lamp_switch():
	g.toggle_light()
	render()

func open_party():
	passenger=g.r.party[0]
	overlay("party")

func journey():
	road.loc=g.r.loc
	if screen=="ride":
		ride_view()
	else:
		if not g.r.result.is_empty(): result_view()
		else: event_view()
	hud()
func event_view():
	var sc=g.scene()
	var map=sc.kind=="map"
	var x=889
	panel(x,125,670,732)
	var header="РАЗВИЛКА" if map else "ОСТАНОВКА" if sc.kind=="stop" else g.phase()
	cap(header,x+40,155,490)
	var has_face=sc.speaker>=0
	var w=481 if has_face else 585
	txt(sc.title,x+39,190,w,73,36,IVORY,L,0,true)
	if has_face:
		portrait(sc.speaker,x+510,145,128)
		fade(x+508,238,132,36)
	bar(x+40,282,590,1,EDGE)
	txt(sc.body,x+40,296,590,144,23,PALE,L,0,true)
	var count=sc.opts.size()
	var top=438 if count==5 else 452 if count>=4 else 490
	var step=80 if count==5 else 93 if count>=4 else 106
	if map:
		atlas_map(sc)
		var map_hint="Можно сменить место попутчика в пути [K]."
		if g.has(5): map_hint="При свете после полуночи граф не даст премии."
		if g.has(1) and g.has(3): map_hint="Ягая и Тихон спорят из-за остановки у часовни."
		txt(map_hint,x+41,448,587,42,19,GOLD,L,1)
		top=508
		step=102
	for i in count:
		var v=sc.opts[i]
		var enabled=g.available(v.fx)
		var b=btn("",x+34,top+step*i,602,step-10,choose.bind(i),false,enabled,22,KEY_1+i)
		var tint=GOLD if enabled else DULL
		var hint=v.hint
		if not enabled:
			if "join" in v.fx: hint="Нет свободного места"
			else: hint+="   •   Не хватает"
		diamond(36,(step-10)*.5,26,Color("584933") if enabled else Color("313838"),b)
		txt(str(i+1),14,0,44,step-10,20,tint,C,0,false,0,b)
		txt(v.label,74,4,506,34,22,IVORY if enabled else DULL,L,0,false,0,b)
		if enabled and g.has(5) and not g.flag("lost5") and r_lamp_warning(v):
			hint+="   •   Свет!"
			tint=RED
		if v.skill>=0:
			var mod=g.bonus(v.skill)
			hint="%s +%d   /   %d    ·    %d%%    ·    %s"%[G.SKILLS[v.skill],mod[0],v.dc,clampi((21+mod[0]-v.dc)*5,0,100),hint]
			b.tooltip_text="D20 + %d ≥ %d   •   База %d   %s"%[mod[0],v.dc,G.TALENTS[v.skill],mod[1]]
			tint=TEAL
		txt(hint,74,35,509,step-49,18,tint,L,1,false,0,b)

func r_lamp_warning(v):
	return g.r.lamp and not g.flag("burn") and v.fx.get("time",0)>0 and g.r.time+v.fx.time>=240

func choose(i):
	if rolling:return
	var is_roll=g.scene().opts[i].skill>=0
	g.choose(i)
	rolling=is_roll
	play("dice" if is_roll else "click")
	render()

func result_view():
	var res=g.r.result
	panel(889,142,670,692)
	var has_die=not res.roll.is_empty()
	if has_die:
		var d=res.roll
		var label=txt(str(d.face),939,185,109,95,34,IVORY,C,2)
		var die=sigil(994,236,"die",GOLD,1.47)
		if rolling:
			spin(die,label,d)
		else:
			cap("УСПЕХ" if d.ok else "НЕУДАЧА",1085,191,400,L,TEAL if d.ok else RED)
			txt("%s    %d + %d = %d   /   %d"%[d.skill,d.face,d.mod,d.face+d.mod,d.dc],1084,226,425,50,24,IVORY)
	else:
		cap("В ПУТИ    /    "+g.phase(),941,202,548)
	if rolling: return
	txt(res.title,940,308,576,92,34,IVORY,L,0,true)
	bar(940,410,568,1,EDGE)
	txt(res.story,940,432,568,133,24,PALE,L,0,true)
	txt(res.changes if res.changes!="" else "Без потерь",940,574,570,48,22,GOLD,L,2)
	txt(res.note,940,624,566,78,20,RED,L,1,true)
	var next="Подвести итог" if res.next=="end" else "Дальше   ›"
	btn(next,940,728,567,66,advance,true,true,25,KEY_ENTER)
	keys[KEY_SPACE]=advance

func spin(die,label,d):
	var id=page_id
	for i in 12:
		if id!=page_id or not is_instance_valid(label): return
		die.rotation=TAU*(1-pow(1-i/12.0,2))
		label.text=str(randi_range(1,20))
		await get_tree().create_timer(.04+.008*i).timeout
	if id==page_id:
		rolling=false
		play("chime" if d.ok else "omen")
		render()

func advance():
	g.advance()
	if g.r.node=="end": play("chime" if g.r.bill.income else "omen")
	elif g.r.node=="night" and g.scene().speaker==7: play("omen")
	resume()

func ride_view():
	var leg=g.leg()
	var labels=[["","От двора до заставы","Дорога к трём крестам","К Сечевому полю","Последний спуск"],["","За мельничной плотиной","На краю болота","К утонувшей звоннице","Дорога к склепу"]]
	if not riding:
		panel(198,575,1204,198)
		cap("ПЕРЕГОН  %d / 4     •     %d МИН     •     СИЛЫ −%d"%[leg,g.ride_minutes(),g.ride_cost()],236,595,651)
		txt(labels[route][leg],234,627,654,63,34,IVORY)
		var hint="Пробел ведёт стрелку вправо, отпустишь — влево. Держись в зелёной зоне. Ниже 30% сломаешь спицу."
		if g.has(5) and g.r.lamp and not g.flag("burn") and g.r.time+g.ride_minutes()+25>=240:
			hint="Близится полночь. Погаси фонарь клавишей F, чтобы граф сохранил премию."
		txt(hint,236,691,690,65,21,PALE,L,1,true)
		btn("Взять вожжи   [Пробел]",951,610,411,61,start_ride,true,true,23,KEY_SPACE)
		btn("Ехать шагом    +25 мин",951,684,411,58,finish_ride.bind(-1.0),false,true,21,KEY_ENTER)
	else:
		panel(223,588,1154,188)
		banner=txt("",262,601,1074,45,22,IVORY,C)
		bar(283,680,654,16,Color("412e2a"))
		band=bar(460,674,212,28,Color("36796b"))
		needle=bar(605,666,6,44,Color("ffe5aa"))
		grip=btn("Удерживай  /  отпускай",993,654,340,65,func(): pass,true,true,21)
		grip.focus_mode=Control.FOCUS_NONE
		rhythm=txt("",281,714,657,42,19,PALE,C,1)
		distance_bar=bar(993,733,1,5,GOLD)
		update_ride(0.0)

func start_ride():
	if riding:return
	riding=true
	elapsed=0.0
	accuracy=0.0
	tension=.5
	render()

func update_ride(delta):
	elapsed+=delta
	var held=Input.is_key_pressed(KEY_SPACE) or grip.button_pressed
	tension=clampf(tension+delta*(.57 if held else -.43),0,1)
	var phase_offset=g.r.seed*.018
	target=.5+.225*sin(elapsed*1.1+phase_offset)+.095*sin(elapsed*2.35)
	var good=absf(tension-target)<.162
	if good: accuracy+=delta
	band.position.x=283+654*target-106
	needle.position.x=280+654*tension
	needle.color=IVORY if good else RED
	distance_bar.size.x=340*minf(1,elapsed/DURATION)
	var ratio=int(100*accuracy/maxf(.01,elapsed))
	rhythm.text="В ритме   %d%%      •      Цель 60%%      •      Ещё %d с"%[ratio,ceili(DURATION-elapsed)]
	var voices=["«Постой… у них всё ещё горят костры».","«Милок, а давно у твоей тени нет головы?»","«У нас ещё есть время. Есть ведь?»","«Мягкий хлеб пока горячий. Возьми».","«Ты слышишь? Рыбы поют».","«У вас на шее бьётся что-то очень громкое».","«При свете на мосту увидишь красную нить».","«До последней версты и ещё на шаг». "]
	var id=g.r.party[(g.leg()-1)%g.r.party.size()]
	if g.flag("lost"+str(id)): id=g.r.party[0]
	banner.text="Пробел или вожжи  •  зажми, чтобы вести вправо, отпусти, чтобы вести влево" if elapsed<5 else voices[id] if elapsed<10 and not g.flag("lost"+str(id)) else "Ровная рысь сэкономит 15 минут. Ниже 30% пострадает колесо."
	if elapsed>=DURATION: finish_ride(accuracy/elapsed)

func finish_ride(q):
	riding=false
	g.ride(q)
	resume()

func _process(d):
	if riding and popup=="" and screen=="ride" and not capture:
		update_ride(minf(d,.06))

func _input(event):
	if closing or not event is InputEventKey or not event.pressed or event.echo: return
	var code=event.physical_keycode
	if code==0: code=event.keycode
	if code==KEY_F11:
		fullscreen()
	elif code==KEY_ESCAPE:
		if popup!="": overlay()
		elif screen=="passengers": go("select")
		elif screen=="select": go("menu")
		elif screen=="menu": overlay("settings")
		elif screen=="end": close_night()
		else: overlay("pause")
	elif keys.has(code):
		invoke(keys[code])
	else: return
	get_viewport().set_input_as_handled()

func fullscreen():
	var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func modal(title,w=1020,h=726):
	var x=(1600-w)/2
	var y=(900-h)/2
	panel(x,y,w,h)
	txt(title,x+52,y+34,w-170,61,38,IVORY)
	btn("×",x+w-99,y+38,54,49,overlay.bind(""),false,true,30)
	bar(x+51,y+114,w-102,1,EDGE)

func settings():
	var paused=popup=="pause"
	modal("Привал" if paused else "Настройки",774,683)
	txt("Громкость",470,249,302,53,24)
	btn("−",818,249,64,52,volume.bind(-.1))
	txt(str(roundi(100*g.p.volume))+"%",893,249,135,52,23,GOLD,C)
	btn("+",1043,249,65,52,volume.bind(.1))
	btn("Полный экран   [F11]",469,327,641,58,fullscreen)
	btn("Движение камеры    "+("вкл." if g.p.motion else "выкл."),469,403,641,58,toggle_motion)
	btn("Как играть",469,479,641,58,overlay.bind("help"))
	if paused:
		btn("В меню",469,555,303,56,to_title)
		btn("Бросить заказы",787,555,323,56,overlay.bind("quit"))
		txt("Игра сохраняется после каждого решения.",461,627,663,40,19,PALE,C,1)
	else:
		btn("Об игре и лицензии",469,555,641,58,overlay.bind("credits"))
		txt("Игра сохраняется автоматически. Esc закрывает окно.",459,628,664,40,19,PALE,C,1,true)
	btn("Вернуться",469,685,641,60,overlay.bind(""),true)

func volume(delta):
	g.p.volume=clampf(g.p.volume+delta,0,1)
	update_sound()
	g.persist()
	render()

func toggle_motion():
	g.p.motion=not g.p.motion
	g.persist()
	render()

func to_title():
	riding=false
	rolling=false
	g.persist()
	go("menu")

func confirmation():
	modal("Оставить повозку?",760,430)
	txt("Заказы будут сорваны. За буксировку придётся отдать до 12 золотых. Снаряжение и знания останутся.",478,380,644,100,23,PALE,C,0,true)
	btn("Продолжить рейс",478,531,308,66,overlay.bind(""),true)
	btn("Бросить заказы",803,531,311,66,abandon)

func abandon():
	riding=false
	rolling=false
	g.abandon()
	resume()

func credits():
	modal("Последний возчик",1130,762)
	var info=RichTextLabel.new()
	info.add_theme_font_override("normal_font",sans)
	info.add_theme_font_size_override("normal_font_size",20)
	info.add_theme_color_override("default_color",PALE)
	info.selection_enabled=true
	place(info,295,205,1005,561)
	info.mouse_filter=Control.MOUSE_FILTER_STOP
	var credit_text="THE LAST CARRIER     /     1.0\n\nДва ночных тракта. Авторский мир и концепция проекта — mrgreen10g. Игра создана с помощью Codex. Иллюстрации созданы с помощью ImageGen, музыка и звуковые эффекты синтезированы специально для игры.\n\nGodot Engine  •  godotengine.org\n\n"+Engine.get_license_text()+"\n\n"
	for component in Engine.get_copyright_info():
		credit_text+=component.name+"\n"
		for part in component.parts:
			credit_text+=", ".join(part.copyright)+"  /  "+part.license+"\n"
	var licenses=Engine.get_license_info()
	for key in licenses: credit_text+="\n"+key+"\n"+licenses[key]+"\n"

	info.text=credit_text

func instructions():
	modal("Памятка ночного возчика",1050,780)
	var rows=[
		["01   Договоры","Имена и обещания видны в окне попутчиков [K]. Первое место даёт +2 к навыку. Разговор с пассажиром даёт ещё +1 до конца рейса."],
		["02   Вожжи","Пробел ведёт стрелку вправо, отпускание — влево. 60% в зелёной зоне экономят 15 мин и одну силу. Менее 30% стоят 1 прочности. Шаг медленнее на 25 мин и безопасен."],
		["03   В пути","При нуле сил коню нужен привал на 55 мин. Поломка при нуле прочности срывает все заказы. Овёс и детали лежат в сумке [I]. Торговцы ждут на остановках."],
		["04   Проверки","D20 + навык + бонусы должны достичь сложности. Наведи курсор на проверку для расчёта. Травы дают +3 на один бросок. Свет [F] усиливает чутьё."],
		["05   Рассвет","В 05:00 рейс заканчивается. Купец, Ульяна, граф и Безымянный уже не заплатят. Время идёт только при выборе действий. Клавиши 1–5 выбирают ответ, Enter продолжает."],
		["06   Цель","Выкупи повозку за 180 золотых и заверши оба тракта. За трёх доставленных пассажиров откроется просека в Чёрном бору. Журнал [J] хранит тайны."]
	]
	for i in rows.size():
		var y=192+i*103
		txt(rows[i][0],324,y,228,76,23,GOLD)
		txt(rows[i][1],554,y,718,83,20,PALE,L,1,true)
		if i<5: bar(323,y+94,949,1,Color("483e31"))

func select_person(id):
	passenger=id
	render()

func contracts():
	modal("Пассажиры",1120,750)
	var r=g.r
	for i in r.party.size():
		var id=r.party[i]
		var b=btn("",289,218+i*144,359,128,select_person.bind(id))
		if id==passenger: b.add_theme_stylebox_override("normal",boxstyle(Color("25342f"),GOLD,2))
		portrait(id,6,9,108,b)
		txt(G.PEOPLE[id][0],122,22,222,42,21,IVORY,L,0,false,0,b)
		txt("Заказ сорван" if g.flag("lost"+str(id)) else "Место "+str(i+1),122,68,221,31,18,RED if g.flag("lost"+str(id)) else GOLD,L,1,false,0,b)
	var info=G.PEOPLE[passenger]
	txt(info[0],697,210,586,57,33,IVORY)
	txt("%s   •   %d + %d зол."%[info[3],info[1],info[2]],699,271,582,43,22,GOLD)
	txt(info[4],699,323,580,40,24,TEAL)
	txt(info[5],699,366,581,43,21,PALE,L,1)
	var talked=passenger in r.talked
	var lost=g.flag("lost"+str(passenger))
	txt(info[7] if talked else "Пассажир выбыл из рейса." if lost else "Попутчик ждёт, когда ты заговоришь первым.",699,418,578,130,23,IVORY,L,0,true)
	var skill=G.SKILLS[info[6]]
	var action="Разговор состоялся   •   "+skill+" +1" if talked else "Заговорить   •   "+skill+" +1"
	btn(action,700,559,594,48,talk,false,not talked and not lost)
	var can_move=passenger!=r.party[0] and not lost and not riding and r.time<530 and r.result.is_empty() and not g.flag("moved_"+r.node)
	var warning="  •  свет!" if g.has(5) and r.lamp and r.time+10>=240 and not g.flag("burn") else ""
	btn("Сидит рядом с тобой   •   +2" if passenger==r.party[0] else "Пересадить вперёд   +10 мин"+warning,700,617,594,48,change_seat,false,can_move,20)
	bar(293,684,1000,1,EDGE)
	var line=""
	for i in 4: line+=G.SKILLS[i]+" +"+str(g.bonus(i)[0])+"      "
	txt(line.strip_edges(),281,714,1044,55,22,TEAL,C)

func change_seat():
	g.change_seat(passenger)
	render()

func talk():
	g.talk(passenger)
	render()

func market():
	var buying=popup=="shop"
	var yard=screen in ["select","passengers"]
	modal("Лавка и мастерская" if buying and yard else "Дорожная лавка" if buying else "Дорожная сумка",1180,798)
	sigil(1100,114,"gold")
	txt(str(g.p.gold)+" зол.",1129,87,130,55,25,GOLD)
	if yard: cap("В ЗАПАСЕ   /   ДО 6 ШТУК",262,179,650)
	else: cap("ЛОШАДЬ   %d / 10       ПОВОЗКА   %d / %d"%[g.r.horse,g.r.hp,g.max_hp()],262,179,780)
	var i=0
	for k in G.ITEMS:
		var data=G.ITEMS[k]
		var y=216+i*83
		txt(data[0]+"   ×"+str(g.p.bag[k]),266,y,243,54,24)
		txt(data[2],495,y-3,530,61,20,PALE,L,1,true)
		var ok=g.p.gold>=data[1] and g.p.bag[k]<6
		if not buying:
			ok=not g.late() and g.r.hp>0 and g.p.bag[k]>0 and ((k=="tea" and not g.r.tea) or (k=="parts" and g.r.hp<g.max_hp()) or (k=="oats" and g.r.horse<10))
		var wording="Купить   %d зол."%data[1] if buying else "В событиях" if k=="charm" else "Применить"
		btn(wording,1043,y,289,54,item_action.bind(k),false,ok,21)
		bar(266,y+67,1066,1,Color("443e33"))
		i+=1
	if yard:
		i=0
		for k in G.UPGRADES:
			var data=G.UPGRADES[k]
			var x=266+(i%3)*359
			var y=557+int(i/3)*125
			var b=btn("",x,y,344,112,item_action.bind(k),false,not g.owned(k) and g.p.gold>=data[1])
			txt(data[0],13,6,232,40,21,IVORY,L,0,false,0,b)
			txt("Куплено" if g.owned(k) else str(data[1])+" зол.",232,8,98,36,17,TEAL if g.owned(k) else GOLD,R,2,false,0,b)
			txt(data[2],13,43,318,57,17,PALE,L,1,true,0,b)
			i+=1
		txt("Улучшения остаются с тобой после рейса.",995,687,331,99,21,GOLD,C,0,true)
	else:
		txt("Обереги расходуются в особых встречах. При нуле сил лошадь отдыхает 55 минут. Если развалится повозка, все заказы будут потеряны.",299,566,996,89,22,PALE,C,1,true)
		if g.r.tea: txt("Отвар выпит. Следующая проверка получит +3.",303,649,990,56,22,TEAL,C)
		btn("В дорогу",521,728,559,64,overlay.bind(""),true)

func item_action(k):
	var success=g.shop(k) if popup=="shop" else g.use(k)
	if success: play("chime")
	render()

func select_lore(id):
	lore_id=id
	render()

func book():
	modal("Книга возчика",1140,800)
	var active=not g.r.is_empty() and screen in ["ride","event","end"]
	var total=g.p.lore.size()
	txt("Тайны   %d / 8"%total,978,87,239,54,23,GOLD,R)
	for i in 8:
		var x=283+i*131
		var b=btn("",x,195,118,116,select_lore.bind(i))
		var f=portrait(i,6,5,106,b)
		if not i in g.p.lore: f.modulate=Color(.42,.52,.56)
		if i==lore_id: b.add_theme_stylebox_override("normal",boxstyle(Color("2e352c"),GOLD,2))
	var person=G.PEOPLE[lore_id]
	txt(person[0],284,326,1026,49,30,GOLD)
	var description=person[8] if lore_id in g.p.lore else "Тайна пока не раскрыта. Слушай попутчиков и ищи следы на дороге."
	txt(description,285,383,1015,80,23,IVORY,L,0,true)
	bar(284,477,1024,1,EDGE)
	cap("ЗАПИСИ ЭТОЙ НОЧИ" if active else "ИСТОРИЯ РЕЙСОВ",284,496,846)
	var logs=g.r.log if active else g.p.history
	if not logs: txt("Первые записи появятся после поездки.",286,560,1012,54,22,PALE)
	var scroll=ScrollContainer.new()
	place(scroll,286,539,1024,256)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	var stack=VBoxContainer.new()
	scroll.add_child(stack)
	stack.custom_minimum_size.x=980
	for line in logs:
		var entry=txt(line,0,0,975,36,20,PALE,L,1,false,0,stack)
		entry.custom_minimum_size.y=36

func ending():
	road.loc=7
	var r=g.r
	var bill=r.bill
	var title="Возвращение в Белый Яр" if route==0 else "Когда молчит вода"
	if g.late(): title="Первые петухи"
	if r.hp==0: title="Повозка осталась на тракте"
	panel(165,61,1270,778)
	cap("ИТОГИ НОЧИ  %d     /     %s     /     %s"%[g.p.nights,G.ROADS[route].to_upper(),g.hour()],223,104,1150,C)
	txt(title,206,141,1186,77,47,IVORY,C)
	ornament(800,233,524)
	for i in bill.rows.size():
		var pair=bill.rows[i]
		var id=pair[0]
		var data=G.PEOPLE[id]
		var y=264+89*i
		portrait(id,231,y,76)
		txt(data[0],320,y,360,71,24)
		var status="Договор выполнен" if g.oath(id) else "Без премии  •  "+data[4]
		if not pair[1]: status="Заказ сорван"
		txt(status,679,y,485,71,21,TEAL if g.oath(id) and pair[1] else RED,L,1)
		txt("%d зол."%pair[1],1166,y,190,71,28,GOLD,R)
	bar(235,533,1123,1,EDGE)
	txt("Плата   %d     •     Аренда   −%d     •     Буксировка   −%d"%[bill.income,bill.rent,bill.fee],234,546,774,43,21,PALE,L,1)
	txt("За ночь   %+d зол."%bill.net,946,539,409,57,28,GOLD,R)
	var tale="Хозяин пересчитывает выручку. «Скопишь сто восемьдесят — отдам тебе и коня, и колёса»."
	if g.owned("deed"): tale="Ключи от конюшни у тебя. Теперь каждое утро начинается с запаха своего сена."
	if g.flag("door"): tale="Среди выручки нашёлся ключ от дома в крапиве. Если держать его у уха, слышно, как старик ставит чайник."
	if g.flag("goodbye"): tale="Пока ты дремал на козлах, Савва принёс из лавки старую музыкальную шкатулку. Внутри вырезано «Моему мальчику»."
	if g.flag("regiment"): tale="На Сечевом поле впервые за сорок лет не трубили побудку. В деревне перед каждым домом стоит по паре мокрых сапог."
	if g.flag("curse"): tale="Золотые Ягаи кашляют в кармане. Ты покупаешь у хозяйки второй завтрак и ставишь его на подоконник."
	if g.flag("freed"): tale="Мельник клянётся, что нынче ночью из-под воды поднялась улица. На каждой двери висела твоя подкова."
	if g.flag("letter"): tale="Вместо адреса граф вывел на письме твой почерк. Ты узнаёшь дом, где вырос."
	if g.flag("curse_end"): tale="На месте склепа теперь яблоня. Ты зарыл молочный зуб под корнями. До осени осталось три недели."
	if g.flag("reunion"): tale="Рута и Ульяна ушли с пристани за руку. На мокрой земле осталось две дорожки следов."
	if g.flag("name"): tale="В трактире тебя узнают, но позвать не могут. Твоим именем теперь окликают другого возчика."
	if g.late(): tale="Солнце вышло раньше, чем вы добрались. На скамье остались мокрые следы, а в кармане — плата тех, кто дождался утра."
	if r.hp==0: tale="До двора пришлось добираться пешком. К следующей ночи кузнец вернёт повозку. Всё купленное снаряжение уцелело."
	if g.owned("deed") and g.p.wins.min()>0 and r.hp>0: tale+=" За печкой тебя ждёт новый ключ. Бирка гласит «Дорога, которой нет». Ты стал хозяином обоих трактов."
	txt(tale,235,602,1125,107,22,IVORY,L,0,true)
	btn("Журнал",231,737,263,60,overlay.bind("book"))
	txt("В кошеле    %d зол."%g.p.gold,505,736,391,61,23,GOLD,C)
	btn("На постоялый двор   ›",913,734,441,66,close_night,true,true,24,KEY_ENTER)

func close_night():
	g.close_run()
	go("select")

func shot(label):
	await get_tree().create_timer(.72).timeout
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("CARRIER_SHOTS")+"/"+label+".png")

func showcase():
	capture=true
	if "--smoke" in OS.get_cmdline_user_args():
		for sc in ["menu","select","passengers"]:
			go(sc)
		party=[1,2]
		depart()
		for p in ["shop","bag","settings","help","credits","book","party"]: overlay(p)
		overlay()
		for i in 41:
			if screen=="end": break
			if screen=="ride": finish_ride(.75)
			elif not g.r.result.is_empty(): advance()
			else:
				for j in g.scene().opts.size():
					if g.available(g.scene().opts[j].fx):
						g.choose(j,20)
						render()
						break
		print("UI completed: ",screen)
		shutdown(0 if screen=="end" else 1)
		return
	await shot("cover")
	go("select")
	await shot("routes")
	prepare(1)
	party=[4,5]
	render()
	await shot("board")
	depart()
	await shot("ride")
	start_ride()
	await shot("rhythm")
	finish_ride(.7)
	advance()
	await shot("event")
	overlay("bag")
	await shot("bag")
	overlay()
	g.choose(2,17)
	render()
	await shot("roll")
	g.r.node="delta"
	g.r.result={}
	g.r.loc=4
	g.r.time=212
	g.talk(4)
	resume()
	await shot("map")
	open_party()
	await shot("party")
	overlay()
	g.r.node="bog"
	g.toggle_light()
	render()
	await shot("dark")
	prepare(0)
	g.p.owns=["seat","rim","glass"]
	party=[0,1,2]
	depart()
	g.r.node="night"
	g.r.variant=0
	g.r.time=423
	g.r.loc=1
	resume()
	await shot("night")
	g.r.flags.regiment=true
	g.settle()
	resume()
	await shot("summary")
	close_night()
	overlay("shop")
	await shot("shop")
	shutdown()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		leave()

func shutdown(status=0):
	if closing: return
	closing=true
	for n in [fx,music,hooves]:
		n.stop()
		n.stream=null
	await get_tree().create_timer(.20).timeout
	get_tree().quit(status)

func atlas_map(sc):
	road.mode="map"
	panel(45,133,798,627)
	cap("ПУТЕВАЯ КАРТА",103,163,687,C)
	ornament(445,211,329)
	var lines=Node2D.new()
	canvas.add_child(lines)
	var events=sc.opts.size()
	var ys=[342,560] if events==2 else [314,470,626]
	var areas=[2,1,3] if route==0 else [5,4,6]
	var hues=[GOLD,TEAL,PALE]
	var from=Vector2(139,465)
	var to=Vector2(752,465)
	lines.draw.connect(func():
		for i in events:
			var middle=Vector2(438,ys[i])
			for j in 60:
				var p=float(j)/60
				var pt=from.lerp(to,p)
				pt.y+=(middle.y-from.y)*sin(PI*p)+8*sin(27*p+2*i)
				if j%5==1: lines.draw_circle(pt,4,hues[i])
				else: lines.draw_circle(pt,1.7,hues[i])
	)
	for i in events:
		box(285,ys[i]-60,315,120,DARK,hues[i])
		var area=Road.area(areas[i])
		area.position.y+=75
		area.size.y=299
		pic(Road.ATLAS[areas[i]/4],area,289,ys[i]-56,307,112)
		fade(289,ys[i]-40,307,96)
		txt(str(i+1)+"   "+sc.opts[i].label,294,ys[i]+10,299,42,21,hues[i],C)
		# Clicking a map site and its numbered choice use the same action.
		var hit=btn("",285,ys[i]-60,315,120,choose.bind(i))
		for s in ["normal","hover","pressed"]:
			hit.add_theme_stylebox_override(s,boxstyle(Color.TRANSPARENT,Color.TRANSPARENT if s=="normal" else IVORY,2))
	for v in [from,to]:
		diamond(v.x,v.y,45,EDGE)
		diamond(v.x,v.y,40,DARK)
	sigil(139,465,"wheel",GOLD,1.15)
	sigil(752,465,"star",GOLD,1.05)
	txt("Вы здесь",67,505,144,36,19,GOLD,C)
	txt("К полю" if route==0 else "К склепу",682,505,139,36,19,GOLD,C)
	if events==2:
		var tip="После 3 доставок откроется просека." if route==0 else "Ульяна знает тайную тропу сквозь топь."
		txt(tip,90,660,700,58,21,PALE,C)
