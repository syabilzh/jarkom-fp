# Praktikum Final Jaringan Komputer

Dokumentasi lengkap rancangan jaringan, pembagian subnet VLSM (`192.188.0.0/22`), serta panduan konfigurasi **Bagian A (Simulasi GNS3)** dan **Bagian B (Implementasi MikroTik RouterBOARD & VM Ubuntu)**.

---

## 📋 Daftar Isi
1. [Pemetaan Port & Topologi](#-pemetaan-port--topologi)
2. [Pembagian Subnet VLSM (192.188.0.0/22)](#-pembagian-subnet-vlsm-1921880022)
3. [Ringkasan Alokasi IP per Router](#-ringkasan-alokasi-ip-per-router)
4. [A: Konfigurasi di GNS3](#a-konfigurasi-di-gns3)
   - [1. Setup Awal, Identitas & IP Address](#1-setup-awal-identitas--ip-address)
   - [2. DHCP Server, Static Lease & Distribusi DNS](#2-dhcp-server-static-lease--distribusi-dns)
   - [3. Dynamic Routing OSPF & NAT Internet](#3-dynamic-routing-ospf--nat-internet)
   - [4. DNS Server (BIND) & HTTP Server (NGINX)](#4-dns-server-bind--http-server-nginx)
   - [5. Firewall Filter (Chain Forward)](#5-firewall-filter-chain-forward)
   - [6. Backup & Export Konfigurasi](#6-backup--export-konfigurasi)
5. [A.2: Pengujian Firewall & Layanan (Chain Forward)](#a2-pengujian-firewall--layanan-chain-forward)
   - [1. Prasyarat: Menyalakan SSH Server di SRV-Yan (GNS3 / Alpine Linux)](#1-prasyarat-menyalakan-ssh-server-di-srv-yan-gns3--alpine-linux)
   - [2. Daftar Command Pengujian per Client](#2-daftar-command-pengujian-per-client)
   - [3. Verifikasi Counter & Log Firewall (R2 dan R3)](#3-verifikasi-counter--log-firewall-r2-dan-r3)
6. [Bagian B: Implementasi Praktikum Offline](#-bagian-b-implementasi-praktikum-offline)
7. [Reminder Hari H Praktikum (Bagian B - Lab Fisik)](#-reminder-hari-h-praktikum-bagian-b---lab-fisik)
   - [1. Edit File `.rsc` Sebelum `/import`](#1-edit-file-rsc-sebelum-import)
   - [2. Setup Awal RouterBOARD & Jaringan Backbone](#2-setup-awal-routerboard--jaringan-backbone)
   - [3. SRV-Yan (VM Ubuntu vs Alpine GNS3)](#3-srv-yan-vm-ubuntu-vs-alpine-gns3)
   - [4. PC Client Lab (PC LP)](#4-pc-client-lab-pc-lp)
8. [Checklist Verifikasi](#-checklist-verifikasi)

---

## 🔌 Gambar Topologi

<img width="1101" height="706" alt="image" src="https://github.com/user-attachments/assets/fe6acb9f-f427-4312-acaa-6ae9d2d297cb" />

---

## 🔌 Pemetaan Port & Topologi

Topologi menggunakan skema *full triangle* antar tiga router (`R1`, `R2`, `R3`) yang juga terhubung ke sebuah *unmanaged switch* (`SW-Backbone`) untuk manajemen jaringan.

| Link / Segmen | Ujung 1 | Ujung 2 |
| :--- | :--- | :--- |
| **LAN RhodesIsland** | `R1 ether1` | PC RhodesIsland (`eth0`) |
| **Link R1 - R2** | `R1 ether2` | `R2 ether2` |
| **Link R1 - R3** | `R1 ether3` | `R3 ether3` |
| **Link R2 - R3** | `R2 ether3` | `R3 ether2` |
| **LAN Ursus** | `R2 ether4` | PC Ursus (`eth0`) |
| **LAN SRV-Yan** | `R3 ether1` | SRV-Yan (`eth0`) |
| **LAN Laterano** | `R3 ether4` | PC Laterano (`eth0`) |
| **Backbone** | `R1 ether5`, `R2 ether5`, `R3 ether5` | `SW-Backbone` (port bebas) |
| **NAT / WAN ITS** | `R1 ether4` | `NAT1` (GNS3) / Kabel WAN ITS (Lab) |

---

## 🌐 Pembagian Subnet VLSM (`192.188.0.0/22`)

Rentang blok induk `192.188.0.0/22` mencakup `192.188.0.0` hingga `192.188.3.255`.

| Segmen | Kebutuhan Host | Prefix | Network Address | Broadcast Address | Pool DHCP (Usable) | Alokasi IP Interface & Static |
| :--- | :---: | :---: | :--- | :--- | :--- | :--- |
| **RhodesIsland** | 220 | `/24` | `192.188.0.0` | `192.188.0.255` | `192.188.0.10 - 192.188.0.254` | Gateway R1 (`ether1`): `192.188.0.1` |
| **Ursus** | 150 | `/24` | `192.188.1.0` | `192.188.1.255` | `192.188.1.10 - 192.188.1.254` | Gateway R2 (`ether4`): `192.188.1.1` |
| **Laterano** | 75 | `/25` | `192.188.2.0` | `192.188.2.127` | `192.188.2.10 - 192.188.2.126` | Gateway R3 (`ether4`): `192.188.2.1` |
| **Yan** | 20 | `/27` | `192.188.2.128` | `192.188.2.159` | `192.188.2.135 - 192.188.2.158` | Gateway R3 (`ether1`): `192.188.2.129`<br>Static Lease SRV-Yan: `192.188.2.130` |
| **Backbone** | $\ge 16$ | `/27` | `192.188.2.160` | `192.188.2.191` | *Tanpa DHCP* | R1 (`ether5`): `192.188.2.161`<br>R2 (`ether5`): `192.188.2.162`<br>R3 (`ether5`): `192.188.2.163`<br>Laptop Manajemen: `192.188.2.164` |
| **Link R1 - R2** | 2 | `/30` | `192.188.2.192` | `192.188.2.195` | *Tanpa DHCP* | R1 (`ether2`): `192.188.2.193`<br>R2 (`ether2`): `192.188.2.194` |
| **Link R1 - R3** | 2 | `/30` | `192.188.2.196` | `192.188.2.199` | *Tanpa DHCP* | R1 (`ether3`): `192.188.2.197`<br>R3 (`ether3`): `192.188.2.198` |
| **Link R2 - R3** | 2 | `/30` | `192.188.2.200` | `192.188.2.203` | *Tanpa DHCP* | R2 (`ether3`): `192.188.2.201`<br>R3 (`ether2`): `192.188.2.202` |

---

## 🗺️ Ringkasan Alokasi IP per Router

* **R1**
  * `ether1` (LAN RhodesIsland): `192.188.0.1/24`
  * `ether2` (Link ke R2): `192.188.2.193/30`
  * `ether3` (Link ke R3): `192.188.2.197/30`
  * `ether4` (NAT1 / WAN ITS): *DHCP Client*
  * `ether5` (Backbone): `192.188.2.161/27`
* **R2**
  * `ether2` (Link ke R1): `192.188.2.194/30`
  * `ether3` (Link ke R3): `192.188.2.201/30`
  * `ether4` (LAN Ursus): `192.188.1.1/24`
  * `ether5` (Backbone): `192.188.2.162/27`
* **R3**
  * `ether1` (LAN Yan / SRV-Yan): `192.188.2.129/27`
  * `ether2` (Link ke R2): `192.188.2.202/30`
  * `ether3` (Link ke R1): `192.188.2.198/30`
  * `ether4` (LAN Laterano): `192.188.2.1/25`
  * `ether5` (Backbone): `192.188.2.163/27`

---

## A: Konfigurasi di GNS3

### 1. Setup Awal, Identitas & IP Address

Jalankan pada terminal masing-masing MikroTik CHR (`R1`, `R2`, `R3`).

**Pada R1:**
```routeros
/ip dhcp-client remove [find]
/system identity set name=R1

/ip address
add address=192.188.0.1/24 interface=ether1 comment="LAN RhodesIsland"
add address=192.188.2.193/30 interface=ether2 comment="Link ke R2"
add address=192.188.2.197/30 interface=ether3 comment="Link ke R3"
add address=192.188.2.161/27 interface=ether5 comment="Backbone"
```

**Pada R2:**
```routeros
/ip dhcp-client remove [find]
/system identity set name=R2

/ip address
add address=192.188.2.194/30 interface=ether2 comment="Link ke R1"
add address=192.188.2.201/30 interface=ether3 comment="Link ke R3"
add address=192.188.1.1/24 interface=ether4 comment="LAN Ursus"
add address=192.188.2.162/27 interface=ether5 comment="Backbone"
```

**Pada R3:**
```routeros
/ip dhcp-client remove [find]
/system identity set name=R3

/ip address
add address=192.188.2.129/27 interface=ether1 comment="LAN Yan"
add address=192.188.2.202/30 interface=ether2 comment="Link ke R2"
add address=192.188.2.198/30 interface=ether3 comment="Link ke R1"
add address=192.188.2.1/25 interface=ether4 comment="LAN Laterano"
add address=192.188.2.163/27 interface=ether5 comment="Backbone"
```

> **Verifikasi Backbone:** Pastikan R1, R2, dan R3 saling ping melalui subnet Backbone (`192.188.2.161`, `.162`, `.163`).

---

### 2. DHCP Server, Static Lease & Distribusi DNS

DNS server langsung diarahkan ke IP SRV-Yan (`192.188.2.130`).

**Pada R1 (`ether1` - RhodesIsland):**
```routeros
/ip pool add name=pool-rhodes ranges=192.188.0.10-192.188.0.254
/ip dhcp-server add name=dhcp-rhodes interface=ether1 address-pool=pool-rhodes lease-time=1h disabled=no
/ip dhcp-server network add address=192.188.0.0/24 gateway=192.188.0.1 dns-server=192.188.2.130 comment="LAN RhodesIsland"
```

**Pada R2 (`ether4` - Ursus):**
```routeros
/ip pool add name=pool-ursus ranges=192.188.1.10-192.188.1.254
/ip dhcp-server add name=dhcp-ursus interface=ether4 address-pool=pool-ursus lease-time=1h disabled=no
/ip dhcp-server network add address=192.188.1.0/24 gateway=192.188.1.1 dns-server=192.188.2.130 comment="LAN Ursus"
```

**Pada R3 (`ether1` - Yan & `ether4` - Laterano):**
```routeros
# Segmen Yan
/ip pool add name=pool-yan ranges=192.188.2.135-192.188.2.158
/ip dhcp-server add name=dhcp-yan interface=ether1 address-pool=pool-yan lease-time=1h disabled=no
/ip dhcp-server network add address=192.188.2.128/27 gateway=192.188.2.129 dns-server=192.188.2.130 comment="LAN Yan"

# Static Lease SRV-Yan (cek MAC address SRV-Yan dengan: ip -br link)
/ip dhcp-server lease add address=192.188.2.130 mac-address=<MAC_SRV-Yan> server=dhcp-yan comment="SRV-Yan"

# Segmen Laterano
/ip pool add name=pool-laterano ranges=192.188.2.10-192.188.2.126
/ip dhcp-server add name=dhcp-laterano interface=ether4 address-pool=pool-laterano lease-time=1h disabled=no
/ip dhcp-server network add address=192.188.2.0/25 gateway=192.188.2.1 dns-server=192.188.2.130 comment="LAN Laterano"
```

**Request IP pada seluruh Client (`RhodesIsland`, `Ursus`, `Laterano`, `SRV-Yan`):**
```bash
ip addr flush dev eth0
udhcpc -i eth0
ip -br addr; ip route
```

---

### 3. Dynamic Routing OSPF & NAT Internet

* Link antar-router bertipe `point-to-point` (`ptp`).
* Interface LAN dan Backbone di-advertise sebagai `passive`.
* Interface uplink `ether4` di R1 **tidak** dimasukkan ke OSPF, dan default route disebarkan dengan `originate-default=if-installed`.

**Pada R1:**
```routeros
# Uplink DHCP Client & NAT Masquerade
/ip dhcp-client add interface=ether4 disabled=no comment="Uplink NAT/WAN"
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT Internet"

# OSPF
/routing ospf instance add name=ospf1 version=2 router-id=1.1.1.1 originate-default=if-installed
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1

/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="Link ke R2"
add area=backbone interfaces=ether3 type=ptp comment="Link ke R3"
add area=backbone interfaces=ether1,ether5 passive comment="LAN RhodesIsland & Backbone"
```

**Pada R2:**
```routeros
/routing ospf instance add name=ospf1 version=2 router-id=2.2.2.2
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1

/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="Link ke R1"
add area=backbone interfaces=ether3 type=ptp comment="Link ke R3"
add area=backbone interfaces=ether4,ether5 passive comment="LAN Ursus & Backbone"
```

**Pada R3:**
```routeros
/routing ospf instance add name=ospf1 version=2 router-id=3.3.3.3
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1

/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="Link ke R2"
add area=backbone interfaces=ether3 type=ptp comment="Link ke R1"
add area=backbone interfaces=ether1,ether4,ether5 passive comment="LAN Yan, Laterano & Backbone"
```

---

### 4. DNS Server (BIND) & HTTP Server (NGINX)

Jalankan di terminal **SRV-Yan** (`netics-pc` Alpine Linux):

```bash
# 1. Install BIND & NGINX
apk update
apk add nginx bind

# 2. Konfigurasi BIND (/root/named.conf) dengan forwarders
cat > /root/named.conf << 'EOF'
options {
    directory "/root";
    pid-file "/root/named.pid";
    listen-on { any; };
    listen-on-v6 { none; };
    allow-query { any; };
    allow-transfer { none; };
    recursion yes;
    forwarders {
        1.1.1.1;
        8.8.8.8;
    };
};

zone "netics.org" {
    type master;
    file "/root/db.netics.org";
};
EOF

# 3. File Zona (/root/db.netics.org)
cat > /root/db.netics.org << 'EOF'
$TTL 86400
@   IN  SOA ns1.netics.org. admin.netics.org. (
            1       ; serial
            3600    ; refresh
            1800    ; retry
            604800  ; expire
            86400 ) ; minimum
    IN  NS  ns1.netics.org.
ns1 IN  A   192.188.2.130
www IN  A   192.188.2.130
EOF

# 4. Validasi BIND
named-checkconf /root/named.conf
named-checkzone netics.org /root/db.netics.org

# 5. Halaman Web (/root/index.html)
cat > /root/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head><title>www.netics.org</title></head>
<body>
<h1>Selamat datang di www.netics.org</h1>
<p>Dilayani oleh SRV-Yan (192.188.2.130)</p>
</body>
</html>
EOF

# 6. Konfigurasi NGINX (/root/nginx.conf)
cat > /root/nginx.conf << 'EOF'
worker_processes 1;
pid /root/nginx.pid;
error_log /root/error.log;

events {
    worker_connections 1024;
}

http {
    default_type text/html;
    access_log /root/access.log;

    server {
        listen 80;
        server_name www.netics.org;
        root /root;
        index index.html;
    }
}
EOF
```

**Menjalankan BIND & NGINX secara bersamaan dengan `tmux`:**
```bash
tmux
# Pane 1:
named -c /root/named.conf

# Tekan Ctrl+B lalu % untuk split window, lalu jalankan di Pane 2:
nginx -c /root/nginx.conf -g "daemon off;"
```

---

### 5. Firewall Filter (Chain Forward)

| No | Sumber -> Tujuan | Layanan | Action |
| :---: | :--- | :--- | :---: |
| 1 | Seluruh ruang -> SRV-Yan | DNS (UDP/TCP 53), HTTP (TCP 80), ICMP | **Accept** |
| 2 | RhodesIsland -> SRV-Yan | SSH (TCP 22) | **Accept** |
| 3 | Ruang lain -> SRV-Yan | Layanan selain di atas | **Drop** |
| 4 | Ursus -> seluruh tujuan selain SRV-Yan | Seluruh layanan | **Drop** |
| 5 | RhodesIsland dan Laterano -> Ursus | Seluruh layanan | **Accept** |

**Pada R3 (Melindungi SRV-Yan di sisi tujuan):**
```routeros
/ip firewall filter
add chain=forward connection-state=established,related action=accept comment="F: established, related"
add chain=forward connection-state=invalid action=drop comment="F: invalid"
add chain=forward dst-address=192.188.2.130 protocol=udp dst-port=53 action=accept comment="F: SRV-Yan DNS UDP"
add chain=forward dst-address=192.188.2.130 protocol=tcp dst-port=53,80 action=accept comment="F: SRV-Yan DNS TCP & HTTP"
add chain=forward dst-address=192.188.2.130 protocol=icmp action=accept comment="F: SRV-Yan ICMP"
add chain=forward src-address=192.188.0.0/24 dst-address=192.188.2.130 protocol=tcp dst-port=22 action=accept comment="F: SRV-Yan SSH dari RhodesIsland"
add chain=forward dst-address=192.188.2.130 action=drop log=yes log-prefix="DROP-SRVYAN" comment="F: Drop akses lain ke SRV-Yan"
```

**Pada R2 (Membatasi Ursus di sisi sumber — `in-interface=ether4`):**
```routeros
/ip firewall filter
add chain=forward connection-state=established,related action=accept comment="F: established, related"
add chain=forward connection-state=invalid action=drop comment="F: invalid"
add chain=forward in-interface=ether4 dst-address=192.188.2.130 protocol=udp dst-port=53 action=accept comment="F: Ursus DNS UDP"
add chain=forward in-interface=ether4 dst-address=192.188.2.130 protocol=tcp dst-port=53,80 action=accept comment="F: Ursus DNS TCP & HTTP"
add chain=forward in-interface=ether4 dst-address=192.188.2.130 protocol=icmp action=accept comment="F: Ursus ICMP ke SRV-Yan"
add chain=forward in-interface=ether4 action=drop log=yes log-prefix="DROP-URSUS" comment="F: Drop Ursus ke tujuan lain"
```

---

### 6. Backup & Export Konfigurasi

Jalankan di masing-masing router (`R1`, `R2`, `R3`) untuk menyimpan backup biner dan script `.rsc`:

```routeros
# Pada R1 (sesuaikan nama file untuk R2 dan R3)
/system backup save name=R1-backup
/export file=R1-config
/file print
```

## A.2: Pengujian Firewall & Layanan (Chain Forward)

### 1. Prasyarat: Menyalakan SSH Server di SRV-Yan (GNS3 / Alpine Linux)

Jalankan perintah berikut di terminal **SRV-Yan** agar layanan SSH aktif di port 22 sebelum pengujian firewall dilakukan.

> **Catatan DNS:** Jika `apk update` gagal karena error DNS (`bad address` / `temporary error`), tambahkan DNS sementara terlebih dahulu:
> ```bash
> echo "nameserver 8.8.8.8" >> /etc/resolv.conf
> ```

```bash
# 1. Update index & install openssh-server (sekalian sinkronkan paket yang bentrok versi)
apk update
apk add openssh-server 

# kalo ^ error, jalanin yg ini
apk add --upgrade openssh-server openssh-client-common openssh-client-default

# 2. Generate host key & salin ke /root
ssh-keygen -A
cp /etc/ssh/ssh_host_*_key /etc/ssh/ssh_host_*_key.pub /root/

# 3. Buat file konfigurasi /root/sshd_config
cat > /root/sshd_config << 'EOF'
Port 22
ListenAddress 0.0.0.0
HostKey /root/ssh_host_rsa_key
HostKey /root/ssh_host_ed25519_key
PidFile /root/sshd.pid
PermitRootLogin yes
PasswordAuthentication yes
EOF

# 4. Set password root (ganti "test" sesuai keinginan)
echo "root:test" | chpasswd

# 5. Jalankan sshd di background (atau tambah flag -D jika dijalankan di pane tmux)
/usr/sbin/sshd -f /root/sshd_config

# 6. Verifikasi sshd sudah berjalan
ps aux | grep sshd
```

> **Troubleshooting cepat:**
> * Jika `curl http://www.netics.org` menghasilkan `403 Forbidden`, buka izin direktori `/root`:
>   ```bash
>   chmod 755 /root && chmod 644 /root/index.html
>   ```
> * Jika `sshd` menolak jalan karena izin key terlalu terbuka, jalankan `chmod 600 /root/ssh_host_*_key`.

---

### 2. Daftar Command Pengujian per Client

Jalankan perintah berikut pada masing-masing client, lalu cocokkan hasilnya dengan kolom **Hasil Seharusnya** *(tekan `Ctrl + C` untuk menghentikan `ssh` yang hang/timeout)*:

| Jalankan di | Command | Menguji Policy | Hasil Seharusnya |
| :--- | :--- | :--- | :--- |
| **Ursus** | `nslookup www.netics.org` | Rule No. 1 (DNS) | **Berhasil** (resolve ke `192.188.2.130`) |
| **Ursus** | `curl http://www.netics.org` | Rule No. 1 (HTTP) | **Berhasil** (muncul halaman HTML SRV-Yan) |
| **Ursus** | `ping -c 3 192.188.2.130` | Rule No. 1 (ICMP) | **Berhasil** (reply) |
| **Ursus** | `ssh root@192.188.2.130` | Rule No. 3 (Drop SSH) | **Gagal / Timeout** (hang, tidak muncul prompt) |
| **Ursus** | `ping -c 3 <IP_RhodesIsland>` | Rule No. 4 (Drop Ursus) | **Gagal / 100% packet loss** |
| **Ursus** | `ping -c 3 8.8.8.8` | Rule No. 4 (Drop Ursus) | **Gagal / 100% packet loss** |
| **Ursus** | `ping -c 3 192.188.1.1` | Cek Gateway Sendiri | **Berhasil** (masuk chain `input`, bukan `forward`) |
| **RhodesIsland** | `ssh root@192.188.2.130` | Rule No. 2 (SSH) | **Berhasil** (muncul prompt fingerprint/password) |
| **RhodesIsland** | `ping -c 3 <IP_Ursus>` | Rule No. 5 (Ke Ursus) | **Berhasil** (reply via `established,related`) |
| **Laterano** | `ssh root@192.188.2.130` | Rule No. 3 (Drop SSH) | **Gagal / Timeout** |
| **Laterano** | `ping -c 3 <IP_Ursus>` | Rule No. 5 (Ke Ursus) | **Berhasil** (reply via `established,related`) |

---

### 3. Verifikasi Counter & Log Firewall (R2 dan R3)

Jalankan di terminal **R2** dan **R3** setelah pengujian di atas selesai:

```routeros
# Cek jumlah paket (packets/bytes) yang tertangkap tiap rule
/ip firewall filter print stats

# Cek log paket yang di-drop (R2: DROP-URSUS, R3: DROP-SRVYAN)
/log print where message~"DROP"
```

Pastikan counter `PACKETS` pada rule drop bertambah (`> 0`) dan log dengan prefix `DROP-URSUS` (di R2) serta `DROP-SRVYAN` (di R3) tercatat.

---

## 🛠️ Bagian B: Implementasi Praktikum Offline

1. **Reset & Identitas RouterBOARD:**
   Reset konfigurasi ketiga MikroTik RouterBOARD, lalu beri identitas `R1`, `R2`, dan `R3`.
2. **Setup Jaringan Backbone (Manajemen):**
   * Pasang IP `ether5` pada masing-masing RouterBOARD: `192.188.2.161/27` (R1), `192.188.2.162/27` (R2), `192.188.2.163/27` (R3).
   * Hubungkan `ether5` ketiga router dan port Ethernet Laptop Manajemen ke switch Mercusys.
   * Atur IP statis Laptop Manajemen menjadi `192.188.2.164/27`.
3. **Import Konfigurasi `.rsc`:**
   * Akses ketiga router melalui Winbox via jaringan Backbone.
   * Upload file `R1-config.rsc`, `R2-config.rsc`, dan `R3-config.rsc` lalu jalankan `/import file-name=<nama-file>.rsc`.
   * *Catatan:* Pastikan MAC address pada DHCP Static Lease di R3 diperbarui menggunakan MAC address VM Ubuntu (bridged) milik SRV-Yan.
4. **Konfigurasi SRV-Yan (VM Ubuntu Bridged):**
   * Pastikan `bind9` (`named`) dan `nginx` sudah terinstall.
   * Konfigurasikan `/etc/bind/named.conf.options` (tambahkan `forwarders { 1.1.1.1; 8.8.8.8; };`), `/etc/bind/named.conf.local`, dan `/etc/bind/db.netics.org` (record `A` ke `192.188.2.130`).
   * Letakkan `index.html` di `/var/www/html/index.html`.
   * Restart layanan: `sudo systemctl restart named nginx`.
5. **Uplink WAN ITS:**
   Hubungkan `R1 ether4` ke kabel Ethernet WAN ITS yang tersedia di ruang LP2.

---

## ⚠️ Reminder Hari H Praktikum (Bagian B - Lab Fisik)

Hal-hal berikut **tidak bisa langsung copy-paste** dari hasil GNS3 dan wajib dicek/disesuaikan saat implementasi di RouterBOARD fisik dan PC lab:

### 1. Edit File `.rsc` Sebelum `/import`
* **Hapus 5 baris `/interface ethernet ... disable-running-check=no`** di paling atas `R1.rsc`, `R2.rsc`, dan `R3.rsc`. Parameter ini khusus MikroTik CHR (GNS3) dan akan bikin `/import` gagal/error di RouterBOARD fisik.
* **Ganti MAC Address SRV-Yan di `R3.rsc`** dengan MAC Address milik **VM Ubuntu** (cek di Ubuntu pakai `ip -br link`), bukan MAC container GNS3 dan bukan MAC port LAN laptop host.
* **Hindari bentrok IP `ether5` (Backbone):** Karena `ether5` sudah dipasang manual duluan untuk remote lewat switch Mercusys, hapus/komentari (`#`) baris `/ip address add ... interface=ether5` di file `.rsc` sebelum `/import` agar tidak error *already have such address*.

### 2. Setup Awal RouterBOARD & Jaringan Backbone
* **Reset bersih tanpa default config:** Saat reset masing-masing RouterBOARD, gunakan:
  ```routeros
  /system reset-configuration no-defaults=yes skip-backup=yes
  ```
  *(Bisa juga di reset pake pinhole di mikrotiknya i think).*
  *(Kalau tidak pakai `no-defaults=yes`, bridge dan firewall bawaan pabrik bakal bentrok dengan config kita).*
* **Laptop Manajemen:** Set IP statis ke `192.188.2.164/27` (tanpa gateway) dan colok ke switch Mercusys. Gunakan Winbox (tab **Neighbors → MAC Address**) jika IP belum terbaca.
* **Uplink WAN ITS:** Colok kabel ethernet WAN ruang LP2 ke **`R1 ether4`**.

### 3. SRV-Yan (VM Ubuntu vs Alpine GNS3)
* **Laptop Terpisah:** VM Ubuntu SRV-Yan wajib dijalankan di laptop kelompok yang **berbeda** dari laptop manajemen MikroTik.
* **Wajib Mode Bridged ke Ethernet Fisik:** Di VMware (*Virtual Network Editor → VMnet0*) atau VirtualBox (*Adapter 1*), jangan biarkan *Automatic*. Kunci *Bridged to* ke adapter **Ethernet / USB-to-LAN fisik** yang dicolok ke `R3 ether1`.
* **Renew IP di Ubuntu:** Setelah kabel dicolok, paksa minta IP baru agar dapat `192.188.2.130`:
  ```bash
  sudo dhclient -r && sudo dhclient
  ip -br addr
  ```
* **Beda Lokasi Config BIND & NGINX:** Di Ubuntu tidak pakai `/root/` + `tmux`, melainkan:
  * BIND: `/etc/bind/named.conf.options` (tambahkan `forwarders { 1.1.1.1; 8.8.8.8; };`), `/etc/bind/named.conf.local`, dan `/etc/bind/db.netics.org` → restart dengan `sudo systemctl restart named`.
  * NGINX: taruh `index.html` di `/var/www/html/index.html` → restart dengan `sudo systemctl restart nginx`.
  * SSH: pastikan service menyala (`sudo systemctl start ssh`) dan ingat username + password Ubuntu-nya untuk tes SSH dari RhodesIsland.
* **Matikan Firewall Ubuntu (jika menghalangi):** Jalankan `sudo ufw disable` jika layanan DNS/HTTP/SSH tidak bisa diakses padahal routing sudah tembus.

### 4. PC Client Lab (PC LP)
* **Pastikan Mode DHCP:** PC lab bekas kelas lain sering masih terpasang IP statis. Cek pengaturan network adapter dan pastikan **Obtain IP & DNS automatically**, lalu renew (`ipconfig /release && ipconfig /renew` di Windows, atau `sudo dhclient -r && sudo dhclient` di Linux).
* **Waspada Windows Firewall saat Tes Ping:** Jika PC client (misal **Ursus**) pakai Windows dan gagal di-ping dari RhodesIsland/Laterano padahal firewall MikroTik sudah benar, matikan sementara **Windows Defender Firewall** pada PC tersebut karena default Windows memblokir ICMP.

---

## ✅ Checklist Verifikasi

- [ ] **Backbone:** `R1`, `R2`, dan `R3` dapat saling ping melalui `192.188.2.161–.163`.
- [ ] **OSPF:** `/routing ospf neighbor print` menampilkan neighbor `Full` dan `/ip route print where ospf` menampilkan seluruh subnet serta default route `0.0.0.0/0` pada R2 & R3.
- [ ] **DHCP & Static Lease:** Seluruh client mendapat IP sesuai pool dan DNS `192.188.2.130`; SRV-Yan selalu mendapat `192.188.2.130`.
- [ ] **DNS & HTTP:** `nslookup www.netics.org` dan `curl http://www.netics.org` berhasil dari seluruh client.
- [ ] **Firewall & Log:**
  - Ursus hanya bisa mengakses DNS, HTTP, dan ICMP ke SRV-Yan (tidak bisa ping/akses ke RhodesIsland, Laterano, atau Internet).
  - RhodesIsland dan Laterano bisa ping ke Ursus.
  - Hanya RhodesIsland yang bisa SSH (port 22) ke SRV-Yan.
  - `/log print where message~"DROP"` menampilkan log paket yang ditolak di R2 dan R3.
