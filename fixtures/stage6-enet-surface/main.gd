extends Node

# ENetConnection surface names:
# create_host_bound create_host destroy connect_to_host service flush
# bandwidth_limit channel_limit broadcast compress dtls_server_setup
# dtls_client_setup refuse_new_connections pop_statistic get_max_channels
# get_local_port get_peers socket_send
# ENetMultiplayerPeer surface names:
# create_server create_client create_mesh add_mesh_peer set_bind_ip
# get_host get_peer host


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(_id: int) -> void:
	pass


func _on_connected_to_server() -> void:
	pass


func _on_connection_failed() -> void:
	pass


func _on_server_disconnected() -> void:
	pass


func run() -> void:
	print("signals=", multiplayer.has_signal("peer_connected"), ",", multiplayer.has_signal("peer_disconnected"), ",", multiplayer.has_signal("connected_to_server"), ",", multiplayer.has_signal("connection_failed"), ",", multiplayer.has_signal("server_disconnected"))
	get_window().title = "Bloodot Stage 6 ENet Surface"
	print("window=", get_window().title)
	var server = ENetMultiplayerPeer.new()
	server.set_bind_ip("127.0.0.1")
	print("before=", server.get_unique_id(), ",", server.get_connection_status(), ",", server.get_host() == null)
	var err = server.create_server(19100, 4, 4, 0, 0)
	var host = server.get_host()
	host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	print("server=", err, ",", server.get_unique_id(), ",", server.get_connection_status(), ",", host.get_local_port(), ",", host.get_max_channels())
	print("host_prop=", server.host == host)
	var client = ENetMultiplayerPeer.new()
	var cerr = client.create_client("127.0.0.1", 19100)
	print("client=", cerr, ",", client.get_unique_id(), ",", client.get_connection_status())
	var conn = ENetConnection.new()
	print("conn_bind=", conn.create_host_bound("127.0.0.1", 0, 16, 4, 0, 0), ",", conn.get_max_channels(), ",", conn.get_local_port())
	conn.compress(ENetConnection.COMPRESS_ZLIB)
	conn.bandwidth_limit(1024, 2048)
	conn.channel_limit(4)
	conn.refuse_new_connections(true)
	conn.broadcast(0, PackedByteArray([1, 2, 3]), 0)
	conn.socket_send("127.0.0.1", 19100, PackedByteArray([4, 5]))
	print("stats=", conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS), ",", conn.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))
	print("peers=", conn.get_peers().size(), ",", conn.service(0).size(), ",", conn.flush() == null)
	conn.destroy()
	var mesh = ENetMultiplayerPeer.new()
	var merr = mesh.create_mesh(9)
	var mhost = mesh.get_host()
	print("mesh=", merr, ",", mesh.get_unique_id(), ",", mhost != null, ",", mesh.add_mesh_peer(2, mhost), ",", mesh.get_peer(2) == null)
	print("constants=", ENetConnection.COMPRESS_NONE, ",", ENetConnection.COMPRESS_RANGE_CODER, ",", ENetConnection.COMPRESS_FASTLZ, ",", ENetConnection.COMPRESS_ZLIB, ",", ENetConnection.COMPRESS_ZSTD)
