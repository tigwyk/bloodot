extends Node

var last_value: int = 0
var spawn_count: int = 0

@rpc("any_peer", "call_local", "reliable")
func ping(value: int) -> int:
	last_value = value
	return value + 1

@rpc("authority", "call_remote", "unreliable")
func authoritative(value: int) -> void:
	last_value = value

@rpc("any_peer", "call_remote", "reliable")
func remote_only(value: int) -> void:
	last_value = value

func local_any(value: int) -> void:
	last_value = value

func disabled_fn(value: int) -> void:
	last_value = value

func configure_rpc() -> void:
	rpc_config("remote_only", {"rpc_mode": 1, "call_local": false, "transfer_mode": 2, "channel": 2})
	rpc_config("local_any", {"rpc_mode": 1, "call_local": true, "transfer_mode": 0, "channel": 1})
	rpc_config("disabled_fn", {"rpc_mode": 0})

func spawn_child(data) -> Node:
	spawn_count += 1
	var node = Node.new()
	node.name = str(data)
	return node

func allow_peer(peer_id: int) -> bool:
	return peer_id == 2

func run_offline_probe() -> void:
	var offline = OfflineMultiplayerPeer.new()
	offline.poll()
	print("offline ids ", offline.get_unique_id(), " ", offline.generate_unique_id() > 0, " ", offline.get_connection_status())
	offline.transfer_mode = 2
	offline.transfer_channel = 3
	offline.refuse_new_connections = true
	print("offline props ", offline.transfer_mode, " ", offline.transfer_channel, " ", offline.refuse_new_connections)
	print("offline methods ", offline.get_transfer_mode(), " ", offline.get_transfer_channel(), " ", offline.is_refusing_new_connections(), " ", offline.is_server_relay_supported(), " ", offline.get_packet_mode())
	offline.set_target_peer(2)
	print("offline target ", offline.get_packet_peer())
	print("offline status ", offline.get_connection_status())
	var api = SceneMultiplayer.new()
	print("api initial ", api.has_multiplayer_peer(), " ", api.get_unique_id(), " ", api.is_server(), " ", api.get_peers().size())
	api.multiplayer_peer = offline
	print("api peer ", api.has_multiplayer_peer(), " ", api.get_unique_id(), " ", api.is_server(), " ", api.get_remote_sender_id(), " ", api.get_multiplayer_peer() != null)
	api.root_path = NodePath("/root/Main")
	print("api root ", str(api.root_path), " ", str(api.get_root_path()))
	api.max_sync_packet_size = 1024
	api.max_delta_packet_size = 2048
	api.auth_timeout = 1.5
	api.allow_object_decoding = true
	api.server_relay = true
	print("api props ", api.max_sync_packet_size, " ", api.get_max_sync_packet_size(), " ", api.max_delta_packet_size, " ", api.get_max_delta_packet_size(), " ", api.get_auth_timeout() == 1.5)
	print("api flags ", api.allow_object_decoding, " ", api.is_object_decoding_allowed(), " ", api.server_relay, " ", api.is_server_relay_enabled(), " ", api.is_refusing_new_connections())
	api.set_refuse_new_connections(true)
	print("api refuse ", api.refuse_new_connections, " ", api.is_refusing_new_connections())
	api.set_refuse_new_connections(false)
	api.set_root_path("/root")
	print("api root set ", str(api.get_root_path()))
	print("api auth peers ", api.get_authenticating_peers().size())
	var cfg = SceneReplicationConfig.new()
	cfg.add_property("last_value")
	print("cfg base ", cfg.has_property("last_value"), " ", cfg.property_get_index("last_value"), " ", cfg.property_get_spawn("last_value"), " ", cfg.property_get_replication_mode("last_value"), " ", cfg.property_get_sync("last_value"), " ", cfg.property_get_watch("last_value"))
	cfg.property_set_spawn("last_value", true)
	cfg.property_set_replication_mode("last_value", 1)
	cfg.property_set_sync("last_value", true)
	cfg.property_set_watch("last_value", true)
	print("cfg after ", cfg.property_get_spawn("last_value"), " ", cfg.property_get_replication_mode("last_value"), " ", cfg.property_get_sync("last_value"), " ", cfg.property_get_watch("last_value"), " ", cfg.get_properties().size())
	cfg.remove_property("last_value")
	print("cfg removed ", cfg.has_property("last_value"), " ", cfg.get_properties().size())
