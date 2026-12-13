# 2026-12-13 04:58:38 by RouterOS 7.24.6
# system id = zgV/YbgjcZM
#

# ini gaperlu dijalanin kalo di mikrotik asli, khusus mikrotik gns3
# TAPI kata marpel, kalo di mikrotik yg gede tuh perlu, di yg kecil gaperlu? hrs cek lg nanti
#
# /interface ethernet set [ find default-name=ether1 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether2 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether3 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether4 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether5 ] disable-running-check=no

/ip pool add name=pool-rhodes ranges=192.188.0.10-192.188.0.254
/ip dhcp-server add address-pool=pool-rhodes interface=ether1 lease-time=1h name=dhcp-rhodes
/routing ospf instance add name=ospf1 originate-default=if-installed router-id=1.1.1.1
/routing ospf area add instance=ospf1 name=backbone
/ip address add address=192.188.0.1/24 comment="LAN RhodesIsland" interface=ether1 network=192.188.0.0
/ip address add address=192.188.2.193/30 comment="Link ke R2" interface=ether2 network=192.188.2.192
/ip address add address=192.188.2.197/30 comment="Link ke R3" interface=ether3 network=192.188.2.196

# ini gaperlu, karena ether5 kalo pake switch asli (MERCUSYS) otomatis ke assign
# /ip address add address=192.188.2.161/27 comment=Backbone interface=ether5 network=192.188.2.160

/ip dhcp-client add comment="Uplink NAT/WAN" interface=ether4 name=client1
/ip dhcp-server network add address=192.188.0.0/24 comment="LAN RhodesIsland" dns-server=192.188.2.130 gateway=192.188.0.1
/ip firewall nat add action=masquerade chain=srcnat comment="NAT Internet" out-interface=ether4
/routing ospf interface-template add area=backbone comment="Link ke R2" interfaces=ether2 type=ptp
/routing ospf interface-template add area=backbone comment="Link ke R3" interfaces=ether3 type=ptp
/routing ospf interface-template add area=backbone comment="LAN RhodesIsland & Backbone" interfaces=ether1,ether5 passive
/system identity set name=R1
