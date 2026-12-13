# 2026-12-13 05:00:27 by RouterOS 7.24.6
# system id = 3VMjGeWJCyH
#

# ini gaperlu dijalanin kalo di mikrotik asli, khusus mikrotik gns3
# TAPI kata marpel, kalo di mikrotik yg gede tuh perlu, di yg kecil gaperlu? hrs cek lg nanti
#
# /interface ethernet set [ find default-name=ether1 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether2 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether3 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether4 ] disable-running-check=no
# /interface ethernet set [ find default-name=ether5 ] disable-running-check=no

/ip pool add name=pool-yan ranges=192.188.2.135-192.188.2.158
/ip pool add name=pool-laterano ranges=192.188.2.10-192.188.2.126
/ip dhcp-server add address-pool=pool-yan interface=ether1 lease-time=1h name=dhcp-yan
/ip dhcp-server add address-pool=pool-laterano interface=ether4 lease-time=1h name=dhcp-laterano
/routing ospf instance add name=ospf1 router-id=3.3.3.3
/routing ospf area add instance=ospf1 name=backbone
/ip address add address=192.188.2.129/27 comment="LAN Yan" interface=ether1 network=192.188.2.128
/ip address add address=192.188.2.202/30 comment="Link ke R2" interface=ether2 network=192.188.2.200
/ip address add address=192.188.2.198/30 comment="Link ke R1" interface=ether3 network=192.188.2.196
/ip address add address=192.188.2.1/25 comment="LAN Laterano" interface=ether4 network=192.188.2.0

# ini gaperlu, karena ether5 kalo pake switch asli (MERCUSYS) otomatis ke assign
# /ip address add address=192.188.2.163/27 comment=Backbone interface=ether5 network=192.188.2.160

# JANLUP pasang MAC ADDRESS ubuntunya
/ip dhcp-server lease add address=192.188.2.130 comment=SRV-Yan mac-address=<GANTI SAMA MAC ADDRESS PCNYA> server=dhcp-yan

/ip dhcp-server network add address=192.188.2.0/25 comment="LAN Laterano" dns-server=192.188.2.130 gateway=192.188.2.1
/ip dhcp-server network add address=192.188.2.128/27 comment="LAN Yan" dns-server=192.188.2.130 gateway=192.188.2.129
/ip firewall filter add action=accept chain=forward comment="F: established, related" connection-state=established,related
/ip firewall filter add action=drop chain=forward comment="F: invalid" connection-state=invalid
/ip firewall filter add action=accept chain=forward comment="F: SRV-Yan DNS UDP" dst-address=192.188.2.130 dst-port=53 protocol=udp
/ip firewall filter add action=accept chain=forward comment="F: SRV-Yan DNS TCP & HTTP" dst-address=192.188.2.130 dst-port=53,80 protocol=tcp
/ip firewall filter add action=accept chain=forward comment="F: SRV-Yan ICMP" dst-address=192.188.2.130 protocol=icmp
/ip firewall filter add action=accept chain=forward comment="F: SRV-Yan SSH dari RhodesIsland" dst-address=192.188.2.130 dst-port=22 protocol=tcp src-address=192.188.0.0/24
/ip firewall filter add action=drop chain=forward comment="F: Drop akses lain ke SRV-Yan" dst-address=192.188.2.130 log=yes log-prefix=DROP-SRVYAN
/routing ospf interface-template add area=backbone comment="Link ke R2" interfaces=ether2 type=ptp
/routing ospf interface-template add area=backbone comment="Link ke R1" interfaces=ether3 type=ptp
/routing ospf interface-template add area=backbone comment="LAN Yan, Laterano & Backbone" interfaces=ether1,ether4,ether5 passive
/system identity set name=R3