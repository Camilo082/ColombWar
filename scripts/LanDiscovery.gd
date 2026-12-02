extends RefCounted

const PORT := 24679
const QUERY := "ColombWar RC9?"
const ANSWER := "ColombWar RC9:"
var socket := PacketPeerUDP.new()


func listen() -> Error:
	socket.set_broadcast_enabled(true)
	return socket.bind(PORT, "0.0.0.0")


func search() -> Error:
	socket.close()
	socket.set_broadcast_enabled(true)
	var result := socket.bind(0, "0.0.0.0")
	if result != OK:
		return result
	result = socket.set_dest_address("255.255.255.255", PORT)
	return socket.put_packet(QUERY.to_ascii_buffer()) if result == OK else result


func reply(game_port: int, private_room: bool) -> void:
	for index in mini(24, socket.get_available_packet_count()):
		if socket.get_packet().get_string_from_ascii() != QUERY:
			continue
		if socket.set_dest_address(socket.get_packet_ip(), socket.get_packet_port()) == OK:
			socket.put_packet(("%s%d|%d" % [ANSWER, game_port, int(private_room)]).to_ascii_buffer())


func results() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = []
	for index in mini(24, socket.get_available_packet_count()):
		var payload := socket.get_packet()
		if payload.size() > 32:
			continue
		var message := payload.get_string_from_ascii()
		if not message.begins_with(ANSWER):
			continue
		var fields := message.trim_prefix(ANSWER).split("|")
		if fields.size() != 2 or not fields[0].is_valid_int() or fields[1] not in ["0", "1"]:
			continue
		var game_port := int(fields[0])
		if game_port in range(1024, 65536):
			rooms.append({"ip": socket.get_packet_ip(), "port": game_port, "private": fields[1] == "1"})
	return rooms
