# 2026-12-13 05:00:01 by RouterOS 7.24.6
# system id = BZu33qftDYL
#

# ini gaperlu dijalanin kalo di mikrotik asli, khusus mikrotik gns3
# TAPI kata marpel, kalo di mikrotik yg gede tuh perlu, di yg kecil gaperlu? hrs cek lg nanti
#
# /interface ethernet set [ find default-name=ether1 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether2 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether3 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether4 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether5 ] disable-running-check=no

/ip pool add name=pool-ursus ranges=192.188.1.10-192.188.1.254
/ip dhcp-server add address-pool=pool-ursus interface=ether4 lease-time=1h name=dhcp-ursus
/routing ospf instance add name=ospf1 router-id=2.2.2.2
/routing ospf area add instance=ospf1 name=backbone
/ip address add address=192.188.2.194/30 comment="Link ke R1" interface=ether2 network=192.188.2.192
/ip address add address=192.188.2.201/30 comment="Link ke R3" interface=ether3 network=192.188.2.200
/ip address add address=192.188.1.1/24 comment="LAN Ursus" interface=ether4 network=192.188.1.0

# ini gaperlu, karena ether5 kalo pake switch asli (MERCUSYS) otomatis ke assign
# /ip address add address=192.188.2.162/27 comment=Backbone interface=ether5 network=192.188.2.160

/ip dhcp-server network add address=192.188.1.0/24 comment="LAN Ursus" dns-server=192.188.2.130 gateway=192.188.1.1
/ip firewall filter add action=accept chain=forward comment="F: established, related" connection-state=established,related
/ip firewall filter add action=drop chain=forward comment="F: invalid" connection-state=invalid
/ip firewall filter add action=accept chain=forward comment="F: Ursus DNS UDP" dst-address=192.188.2.130 dst-port=53 in-interface=ether4 protocol=udp
/ip firewall filter add action=accept chain=forward comment="F: Ursus DNS TCP & HTTP" dst-address=192.188.2.130 dst-port=53,80 in-interface=ether4 protocol=tcp
/ip firewall filter add action=accept chain=forward comment="F: Ursus ICMP ke SRV-Yan" dst-address=192.188.2.130 in-interface=ether4 protocol=icmp
/ip firewall filter add action=drop chain=forward comment="F: Drop Ursus ke tujuan lain" in-interface=ether4 log=yes log-prefix=DROP-URSUS
/routing ospf interface-template add area=backbone comment="Link ke R1" interfaces=ether2 type=ptp
/routing ospf interface-template add area=backbone comment="Link ke R3" interfaces=ether3 type=ptp
/routing ospf interface-template add area=backbone comment="LAN Ursus & Backbone" interfaces=ether4,ether5 passive
/system identity set name=R2
