extends Node2D

const ATLAS = [preload("res://art/places0.png"),preload("res://art/places1.png")]
const COVER = preload("res://art/cover.png")
const COACH = preload("res://art/coach.png")
const CAST = preload("res://art/cast.png")
const DRIVER = [Vector2(385,831),Vector2(426,755),Vector2(462,736),Vector2(534,684),Vector2(669,627),Vector2(605,605),Vector2(650,531),Vector2(700,445),Vector2(741,408),Vector2(791,400),Vector2(842,447),Vector2(883,533),Vector2(927,613),Vector2(870,642),Vector2(1039,712),Vector2(1096,829)]
var g
var mode="menu"
var loc=-1
var time=0.0
var dist=0.0
var camera=Vector2(800,120)
var width=930.0
var speed=0.0
var moving=false
var glow=GradientTexture2D.new()
var shade=GradientTexture2D.new()
var vignette=GradientTexture2D.new()
var cursor=Vector2.ZERO

static func area(n):
	return Rect2(4+(n%2)*836,4+(int(n/2)%2)*470,828,462)
static func face(n):
	return Rect2(5+(n%4)*443,4+int(n/4)*445,433,434)

func _ready():
	for tex in [glow,shade,vignette]:
		tex.width=512
		tex.height=512
		tex.gradient=Gradient.new()
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(1,.5)
		tex.fill=GradientTexture2D.FILL_RADIAL
	glow.gradient.offsets=PackedFloat32Array([0,.17,.48,1])
	glow.gradient.colors=PackedColorArray([Color(1,1,1,.97),Color(1,1,1,.52),Color(1,1,1,.16),Color(1,1,1,0)])
	vignette.gradient.offsets=PackedFloat32Array([0,.48,.85,1])
	vignette.gradient.colors=PackedColorArray([Color(0,0,0,0),Color(0,0,0,.06),Color(.01,.025,.03,.35),Color(.01,.02,.025,.76)])
	shade.fill=GradientTexture2D.FILL_LINEAR
	shade.fill_from=Vector2.ZERO
	shade.fill_to=Vector2(0,1)
	shade.gradient.colors=PackedColorArray([Color(.01,.03,.04,0),Color(.01,.03,.04,.99)])

func _process(d):
	time+=d
	speed=move_toward(speed,1 if moving else 0,d*2)
	dist+=speed*d
	var traveling=mode=="ride"
	var dst=Vector2(800,108) if traveling else Vector2(448,223)
	var w=995.0 if traveling else 852.0
	if not g.r.is_empty() and g.r.node=="night" and mode=="event": dst.y=190
	var t=1-exp(-6*d) if g.p.motion else 1.0
	camera=camera.lerp(dst,t)
	width=lerpf(width,w,t)
	cursor=cursor.lerp((get_viewport().get_mouse_position()/Vector2(1600,900)-Vector2(.5,.5))*2,t)
	queue_redraw()

func halo(pos,rad,col):
	draw_texture_rect(glow,Rect2(pos-Vector2.ONE*rad,Vector2.ONE*rad*2),false,col)

func _draw():
	if not g:return
	var anim=1.0 if g.p.motion else 0.0
	var offset=(cursor*8+Vector2(sin(time*.16)*10,sin(time*.27)*5))*anim
	if loc<0:
		draw_texture_rect(COVER,Rect2(Vector2(-22,-13)+offset*.65,Vector2(1644,926)),false)
		halo(Vector2(1347,432)+offset*.65,102,Color(1,.47,.03,.21+.08*sin(time*6)))
	else:
		var sz=Vector2(1730,974)*(1+anim*.035*sin(dist*.62))
		draw_texture_rect_region(ATLAS[int(loc/4)],Rect2(Vector2(800,450)-sz*.5+offset+anim*Vector2(sin(dist*.77)*24,0),sz),area(loc))
		if loc==0: halo(Vector2(298,427)+offset,200,Color(1,.45,.04,.13+.04*sin(time*8)))
		if loc==4:
			for i in 12:
				var p=Vector2(780+750*sin(41.8*i+.12*time),525+85*sin(i*8.9+.6*time))
				halo(p,40,Color(.02,1,.81,.43))
				draw_circle(p,2,Color(.52,1,.86))
	if loc!=7:
		for i in 7:
			var x=fposmod(i*719+time*(7+i)+dist*(80+17*i),2420)-415
			draw_texture_rect(glow,Rect2(x-650,334+sin(i*18+time*.3)*154,1230,275),false,Color(.46,.64,.71,.075))
		if loc in [0,1,2,5] and g.p.motion:
			for i in 98:
				var pt=Vector2(fposmod(i*817.54-time*121,1610),fposmod(i*135.52+time*(550.0+i*3),930))
				draw_line(pt,pt+Vector2(-3,15),Color(.65,.8,.9,.13),1.0,true)
	if mode in ["ride","event"] and not g.r.is_empty():
		draw_rect(Rect2(0,0,1600,900),Color(.015,.028,.04,.16))
		var bounce=anim*Vector2(4*sin(time*3.1)*speed,(sin(time*12.566)+.3*sin(24.6*time))*4*speed+1.4*sin(time*1.6))
		draw_set_transform(camera+bounce-cursor*6*anim,sin(time*6.28)*.009*speed*anim,Vector2.ONE*(width/1536.0))
		draw_wagon()
		draw_set_transform(Vector2.ZERO)
		if mode=="event":
			draw_texture_rect(shade,Rect2(0,camera.y+width*.47,893,900-camera.y-width*.47),false)
		if speed>.01 and anim:
			for i in 14:
				var f=fposmod(dist*.48+i*.618,1)
				var x=800+(315+640*f*f)*(1 if i%2 else -1)
				var h=60+f*240
				draw_texture_rect(glow,Rect2(x-h*.5,530+135*f,h,3*h),false,Color(.01,.02,.02,.77*f*speed))
		draw_texture_rect(shade,Rect2(0,604,1600,305),false)
	draw_texture_rect(vignette,Rect2(-224,-160,2048,1220),false)
	if mode in ["select","passengers","end"]: draw_rect(Rect2(0,0,1600,900),Color(.009,.027,.039,.53))

	if not g.p.motion: return
	for i in 64:
		var pos=Vector2(fposmod(1329.42*i+time*(6+i*.3)+sin(i+time*.7)*12+dist*(37+i),1640),fposmod(973.76*i-time*(19+i*.25),923))
		var col=Color(.44,.95,.89) if loc==4 else Color(1,.67,.27)
		col.a=.3+.25*sin(15*i+time*1.7)
		halo(pos,4+i%4,col)
		draw_circle(pos,1.3,col)

func draw_wagon():
	var lit=g.r.lamp
	var lamp=Color(1,.98,.94) if lit else Color(.39,.52,.62)
	draw_rect(Rect2(-367,138,734,608),Color("03070a"))
	draw_texture(COACH,Vector2(-768,0),lamp)
	var party=[]
	for id in g.r.party:
		if not g.flag("lost"+str(id)): party.append(id)
	var extra=(g.r.node=="night" and g.r.result.is_empty() and (g.flag("haunt") or g.flag("curse") or g.r.variant==0))
	if extra: party.append(7)
	var poses=[[],[[0,176,332]],[[-201,259,386],[201,253,386]],[[-258,278,315],[0,170,325],[259,275,315]],[[98,173,252],[-261,282,312],[261,282,311],[-104,169,245]]]
	var order=range(party.size())
	if party.size()==4: order=[3,0,1,2]
	if party.size()==3: order=[1,0,2]
	for j in order:
		var id=party[j]
		var pos=poses[party.size()][j]
		var side=pos[2]
		var rect=Rect2(pos[0]-side*.5,pos[1]+3*sin(time*1.7+j*2),side,side)
		var col=Color(.79,.76,.72) if lit else Color(.48,.62,.75)
		if id==4: col=Color(.6,.94,.98,.8)
		if id==7: col=Color.WHITE
		var src=face(id)
		var clear=Color(col,0)
		var uv=Vector2(1,1)/CAST.get_size()
		var factor=.59
		var size1=Vector2(side,side*factor)
		draw_texture_rect_region(CAST,Rect2(rect.position,size1),Rect2(src.position,src.size*Vector2(1,factor)),col)
		var p=rect.position+Vector2(0,size1.y)
		var q=src.position+Vector2(0,src.size.y*factor)
		var pts=PackedVector2Array([p,p+Vector2(side,0),rect.end,Vector2(p.x,rect.end.y)])
		var tex=PackedVector2Array([q*uv,(q+Vector2(src.size.x,0))*uv,src.end*uv,Vector2(q.x,src.end.y)*uv])
		draw_polygon(pts,PackedColorArray([col,col,clear,clear]),tex,CAST)
	var uvs=PackedVector2Array()
	var points=PackedVector2Array()
	for pt in DRIVER:
		points.append(pt-Vector2(768,0))
		uvs.append(pt/Vector2(1536,1024))
	draw_polygon(points,PackedColorArray([lamp]),uvs,COACH)
	for sign in [-1,1]:
		var pos=Vector2(666*sign,422)
		if lit:
			var col=Color(.35,.91,1,.48) if g.owned("glass") else Color(1,.48,.046,.4)
			var pulse=sin(time*8)+.4*sin(time*21)+.2*sin(time*43)
			halo(pos,293+26*pulse,col)
			halo(pos,90+9*pulse,Color(1,.85,.39,.45))
		else:
			draw_rect(Rect2(pos-Vector2(55,60),Vector2(110,120)),Color(.012,.036,.056,.97))
			for dir in [-1,1]:
				draw_line(pos+Vector2(-51,56*dir),pos+Vector2(51,-56*dir),Color(.16,.18,.2),6)
		if g.owned("rim"):
			draw_line(Vector2(sign*601,554),Vector2(sign*624,796),Color(.37,.45,.48),12)
		if g.owned("tack"):
			draw_line(Vector2(sign*206,905),Vector2(sign*290,1024),Color(.67,.4,.15),14)
	if g.owned("deed"):
		draw_circle(Vector2(0,79),41,Color(.22,.09,.04))
		draw_arc(Vector2(0,79),38,0,TAU,32,Color(.86,.64,.3),5)
		draw_colored_polygon(PackedVector2Array([Vector2(0,48),Vector2(15,79),Vector2(0,110),Vector2(-15,79)]),Color.GOLDENROD)
