extends Node
## Social room client. Presence and motion only; persistent state stays with the Network API.
signal changed

var socket:=WebSocketPeer.new()
var players:Array=[]
var me:=""
var closed_reason:=""
var emotes:Array=[]
var _ticket:=""
var _sent_hello:=false
var _ping:=0.0

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS

func join(url:String,ticket:String)->int:
	_ticket=ticket
	_sent_hello=false
	closed_reason=""
	players=[]
	return socket.connect_to_url(url)

func _process(dt):
	socket.poll()
	var state=socket.get_ready_state()
	if state==WebSocketPeer.STATE_OPEN:
		if not _sent_hello:
			_sent_hello=socket.send_text(JSON.stringify({"t":"hello","ticket":_ticket}))==OK
		_ping+=dt
		if _ping>5.:
			_ping=0.
			socket.send_text('{"t":"ping"}')
		while socket.get_available_packet_count():
			var m=JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if not m is Dictionary:continue
			if m.get("t")=="state":
				me=str(m.get("you",""))
				players=m.get("players",[])
				changed.emit()
			elif m.get("t")=="emote":
				emotes.append(m)
				changed.emit()
	elif state==WebSocketPeer.STATE_CLOSED and not closed_reason:
		closed_reason=socket.get_close_reason() if socket.get_close_reason() else "closed %d"%socket.get_close_code()
		players=[]
		changed.emit()

func move(x:float,z:float):
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:socket.send_text(JSON.stringify({"t":"move","x":x,"z":z}))

func emote(kind:String):
	if socket.get_ready_state()==WebSocketPeer.STATE_OPEN:socket.send_text(JSON.stringify({"t":"emote","k":kind}))

func leave():
	socket.close(1000,"Bye")

func find(player_name:String):
	for p in players:
		if p.name==player_name:return p
	return null
