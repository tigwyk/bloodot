extends Node

# PacketPeerUDP direct surface names:
# bind close wait is_bound connect_to_host is_socket_connected
# get_packet_ip get_packet_port get_local_port set_dest_address
# set_broadcast_enabled join_multicast_group leave_multicast_group


func run() -> void:
	var a = PacketPeerUDP.new()
	var b = PacketPeerUDP.new()
	var invalid = PacketPeerUDP.new()
	print("unconfigured=", a.put_packet(PackedByteArray([9])))
	print("invalid=", invalid.bind(-1, "127.0.0.1"))
	print("bind=", a.bind(0, "127.0.0.1"), ",", b.bind(0, "127.0.0.1"), ",", a.is_bound(), ",", b.is_bound())
	print("local=", a.get_local_port() > 0, ",", b.get_local_port() > 0)
	print("rebind=", a.bind(0, "127.0.0.1"))
	print("empty=", a.get_packet().size(), ",", a.get_packet_error(), ",", a.get_packet_ip(), ",", a.get_packet_port())
	print("dest=", a.set_dest_address("127.0.0.1", b.get_local_port()))
	print("put=", a.put_packet(PackedByteArray([1, 2, 3])))
	print("avail=", b.get_available_packet_count())
	print("wait=", b.wait())
	var got = b.get_packet()
	print("got=", got.size(), ",", got[0], ",", got[1], ",", got[2], ",", b.get_packet_error())
	print("sender=", b.get_packet_ip(), ",", b.get_packet_port() == a.get_local_port())
	print("broadcast=", a.set_broadcast_enabled(true))
	print("multicast=", a.join_multicast_group("224.0.0.1", ""), ",", a.leave_multicast_group("224.0.0.1", ""))
	var c = PacketPeerUDP.new()
	print("connect=", c.connect_to_host("127.0.0.1", 40100), ",", c.is_socket_connected(), ",", c.is_bound(), ",", c.get_local_port() > 0)
	a.close()
	b.close()
	c.close()
	print("closed=", a.is_bound(), ",", b.is_bound(), ",", c.is_bound())
