extends Control

const Road = preload("res://scripts/road.gd")
const G = preload("res://scripts/journey.gd")
const IVORY = Color("f6ead1")
const GOLD = Color("e6bd78")
const PALE = Color("c2cbc7")
const DULL = Color("a39377")
const TEAL = Color("87d9c4")
const RED = Color("f19576")
const INK = Color("0d171ceF")
const EDGE = Color("8c724c")
const DARK = Color("071116")
const L = HORIZONTAL_ALIGNMENT_LEFT
const C = HORIZONTAL_ALIGNMENT_CENTER
const R = HORIZONTAL_ALIGNMENT_RIGHT
var serif=SystemFont.new()
var sans=SystemFont.new()
var bold=SystemFont.new()
var fonts={}
var ui=Control.new()
var canvas
var keys={}
var audio={}
var track=""
var g=G.new()
var road=Road.new()
var fx=AudioStreamPlayer.new()
var hooves=AudioStreamPlayer.new()
var music=AudioStreamPlayer.new()

func setup():
	serif.font_names=PackedStringArray(["Georgia","Palatino Linotype","DejaVu Serif"])
	sans.font_names=PackedStringArray(["Segoe UI","Arial","DejaVu Sans"])
	bold.font_names=sans.font_names
	bold.font_weight=650
	g.restore()
	road.g=g
	add_child(road)
	add_child(ui)
	ui.size=Vector2(1600,900)
	ui.mouse_filter=MOUSE_FILTER_IGNORE
	for s in ["click","chime","omen","dice","hooves","night","marsh"]:
		audio[s]=load("res://sound/"+s+".ogg")
		if s in ["hooves","night","marsh"]: audio[s].loop=true
	for n in [fx,music,hooves]: add_child(n)
	hooves.stream=audio.hooves
	update_sound()

func update_sound():
	AudioServer.set_bus_volume_db(0,linear_to_db(g.p.volume))
	AudioServer.set_bus_mute(0,g.p.volume<=0)
	music.volume_db=-14
	hooves.volume_db=-13

func sound_enabled():
	return DisplayServer.get_name()!="headless" and not "Dummy" in OS.get_cmdline_args()

func play(s):
	if not sound_enabled(): return
	fx.stream=audio[s]
	fx.volume_db=-9 if s!="click" else -15
	fx.play()

func soundtrack(s):
	if s!=track and sound_enabled():
		music.stream=audio[s]
		music.play()
		track=s

func clear_ui():
	for ch in ui.get_children():
		ui.remove_child(ch)
		ch.queue_free()
	canvas=ui
	keys.clear()

func font(kind,spacing):
	var k=str(kind)+"_"+str(spacing)
	if not fonts.has(k):
		var f=FontVariation.new()
		f.base_font=[serif,sans,bold][kind]
		f.spacing_glyph=spacing
		fonts[k]=f
	return fonts[k]

func boxstyle(fill,border=Color.TRANSPARENT,thick=1,radius=3):
	var sb=StyleBoxFlat.new()
	sb.bg_color=fill
	sb.set_border_width_all(thick)
	sb.border_color=border
	sb.set_corner_radius_all(radius)
	return sb

func place(n,x,y,w,h,host=null):
	(host if host!=null else canvas).add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func box(x,y,w,h,fill=INK,border=EDGE,host=null):
	var panel=Panel.new()
	panel.add_theme_stylebox_override("panel",boxstyle(fill,border))
	return place(panel,x,y,w,h,host)

func bar(x,y,w,h,col,host=null):
	var rect=ColorRect.new()
	rect.color=col
	return place(rect,x,y,w,h,host)

func fade(x,y,w,h,alpha=1.0,flip=false,host=null):
	var tex=TextureRect.new()
	tex.texture=road.shade
	tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tex.flip_v=flip
	tex.modulate.a=alpha
	return place(tex,x,y,w,h,host)

func diamond(x,y,s,col=GOLD,host=null):
	var mark=bar(x-s*.5,y-s*.5,s,s,col,host)
	mark.pivot_offset=Vector2(s*.5,s*.5)
	mark.rotation=PI*.25

func ornament(x,y,w):
	bar(x-w*.5,y,w*.5-21,1,EDGE)
	bar(x+21,y,w*.5-21,1,EDGE)
	for d in [-1,1]: diamond(x+d*16,y,4,EDGE)
	diamond(x,y,11,GOLD)
	diamond(x,y,7,DARK)

func panel(x,y,w,h):
	var b=box(x,y,w,h,Color("0a1419f5"),Color("967749"))
	box(x+6,y+6,w-12,h-12,Color.TRANSPARENT,Color("584c3999"))
	for xx in [x+6,x+w-6]:
		for yy in [y+6,y+h-6]: diamond(xx,yy,5,GOLD)
	return b

func txt(s,x,y,w,h,sz=22,col=IVORY,align=L,kind=0,wrap=false,space=0,host=null):
	var label=Label.new()
	var f=font(kind,space)
	label.add_theme_font_override("font",f)
	if not wrap:
		while sz>13 and f.get_string_size(str(s),L,-1,sz).x>w-2: sz-=1
	label.add_theme_font_size_override("font_size",sz)
	label.add_theme_color_override("font_color",col)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,.7))
	label.add_theme_constant_override("shadow_offset_y",2)
	label.add_theme_constant_override("line_spacing",3)
	label.horizontal_alignment=align
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.text=str(s)
	place(label,x,y,w,h,host)
	if wrap:
		while label.get_minimum_size().y>h+3 and sz>15:
			sz-=1
			label.add_theme_font_size_override("font_size",sz)
		label.size.y=h
	return label

func cap(s,x,y,w,align=L,col=GOLD,host=null):
	return txt(s,x,y,w,28,16,col,align,2,false,2,host)

func pic(tex,area,x,y,w,h,host=null):
	var a=AtlasTexture.new()
	a.atlas=tex
	a.region=area
	var n=TextureRect.new()
	n.texture=a
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	return place(n,x,y,w,h,host)

func portrait(id,x,y,side,host=null):
	return pic(Road.CAST,Road.face(id),x,y,side,side,host)

func invoke(fn):
	play("click")
	fn.call()

func btn(s,x,y,w,h,fn,primary=false,enabled=true,sz=22,hot=0):
	var b=Button.new()
	var fg=Color("2a1b0d") if primary else IVORY
	var bg=Color("e1b870") if primary else Color("122229ee")
	b.add_theme_stylebox_override("normal",boxstyle(bg,GOLD if primary else Color("736044")))
	b.add_theme_stylebox_override("hover",boxstyle(Color("f3cf86") if primary else Color("29393b"),Color("ffe2aa"),2))
	b.add_theme_stylebox_override("pressed",boxstyle(Color("be914f") if primary else Color("59452c"),GOLD))
	b.add_theme_stylebox_override("focus",boxstyle(Color.TRANSPARENT,GOLD,2))
	b.add_theme_stylebox_override("disabled",boxstyle(Color("111a1ff2"),Color("394040")))
	b.add_theme_font_override("font",font(0,0))
	while sz>14 and font(0,0).get_string_size(s,L,-1,sz).x>w-18: sz-=1
	b.add_theme_font_size_override("font_size",sz)
	for k in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(k,fg)
	b.add_theme_color_override("font_disabled_color",Color("80827a"))
	b.text=s
	b.disabled=not enabled
	b.pressed.connect(invoke.bind(fn))
	place(b,x,y,w,h)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.focus_mode=Control.FOCUS_ALL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	if hot and enabled: keys[hot]=fn
	return b

func sigil(x,y,kind,col=GOLD,scale_factor=1.0):
	var n=Node2D.new()
	canvas.add_child(n)
	n.position=Vector2(x,y)
	n.scale=Vector2.ONE*scale_factor
	n.draw.connect(func():
		var paths=[]
		match kind:
			"moon":
				n.draw_arc(Vector2.ZERO,14,-1.15,3.98,40,col,2,true)
				n.draw_arc(Vector2(-7,-6),12,-.72,2.52,40,col,2,true)
				paths=[[-10,-18,-10,-10],[-14,-14,-6,-14]]
			"gold":
				for rad in [14,10]: n.draw_arc(Vector2.ZERO,rad,0,TAU,32,col,1.5,true)
				paths=[[0,-7,4,0,0,7,-4,0,0,-7]]
			"horse":
				paths=[[-11,14,-10,5,-4,-1,-11,2,-15,-2,-7,-13,-8,-18,-1,-14,5,-16,10,-10,14,2,13,13,7,5,6,14,-11,14],[-7,-8,-5,-9]]
			"wheel":
				for rad in [14,4]: n.draw_arc(Vector2.ZERO,rad,0,TAU,32,col,2,true)
				for i in 8:
					var v=Vector2.from_angle(PI*i/4)
					n.draw_line(v*4,v*14,col,1.6,true)
			"star":
				paths=[[0,-24,5,-5,18,0,5,5,0,24,-5,5,-18,0,-5,-5,0,-24],[0,-12,0,12],[-9,-10,9,10],[9,-10,-9,10]]
			"die":
				paths=[[0,-35,31,-16,31,16,0,35,-31,16,-31,-16,0,-35],[0,-35,0,-22,-22,13,22,13,0,-22,-31,-16,-22,13,0,35,22,13,31,-16,0,-22],[-31,16,-22,13],[22,13,31,16]]
			"lantern":
				n.draw_arc(Vector2(0,-17),6,0,TAU,32,col,1.7,true)
				paths=[[-15,-7,0,-15,15,-7,-15,-7],[-12,-7,-9,13,0,20,9,13,12,-7],[-9,13,9,13],[0,-3,-4,6,0,10,4,6,0,-3]]
		for path in paths:
			var pts=PackedVector2Array()
			for i in range(0,path.size(),2): pts.append(Vector2(path[i],path[i+1]))
			n.draw_polyline(pts,col,1.75,true)
	)
	return n
