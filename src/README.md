# 💻 Panduan Setup Laptop — Praktikum Final (Bagian B)

Sesuai ketentuan Bagian B, kelompok menggunakan **2 laptop berbeda**:
* **Laptop 1 (Manajemen MikroTik):** Terhubung ke `SW-Backbone` (Switch Mercusys) untuk meremote R1, R2, dan R3.
* **Laptop 2 (SRV-Yan):** Menjalankan **VM Ubuntu (Bridged)** dan terhubung langsung ke `R3 ether1`.

---

## 🎒 Persiapan Sebelum Masuk Lab (Saat Masih Ada Wi-Fi)

### Siapkan Topologi Fisik

<img width="1101" height="706" alt="image" src="https://github.com/user-attachments/assets/58b8ba03-67c9-40d6-9d2c-824f2eafb3bc" />

Notes: 
- PC lain bisa pake PC Lab/Laptop bebas tergantung hari-h nya gimana
- SRV-Yan laptop Fateh
- Winbox di laptop Dilil
- port ether nya SAMAIN PERSIS biar confignya tinggal import

### Laptop 1 (Manajemen)
- [ ] Sudah install **Winbox**.
- [ ] File `R1.rsc`, `R2.rsc`, dan `R3.rsc` sudah siap di Desktop dan sudah dibersihkan:
  - Hapus 5 baris `/interface ethernet ... disable-running-check=no` di semua file.
  - Pastikan baris paling bawah `R2.rsc` adalah `/system identity set name=R2`.

### Laptop 2 (VM Ubuntu SRV-Yan)
- [ ] Install paket DNS, HTTP, dan SSH di dalam VM Ubuntu sebelum masuk lab:
  ```bash
  sudo apt update
  sudo apt install -y bind9 bind9utils nginx openssh-server
  ```
- [ ] Siapkan file `index.html` sesuai ketentuan soal.

---

## 🛠️ Setup Laptop 1: Manajemen MikroTik

### 1. Koneksi Fisik & IP Statis Windows
1. Colok kabel LAN dari `R1 ether5`, `R2 ether5`, `R3 ether5`, dan **Laptop 1** ke port bebas pada **Switch Mercusys** (*plug-and-play*, switch tidak perlu dikonfigurasi).
2. Atur IP statis pada adapter Ethernet Laptop 1 (Windows):
   * Tekan `Win + R` → ketik `ncpa.cpl` → Enter.
   * Klik kanan adapter **Ethernet** → **Properties** → klik dua kali **Internet Protocol Version 4 (TCP/IPv4)**.
   * Pilih *Use the following IP address*:
     * **IP address:** `192.188.2.164`
     * **Subnet mask:** `255.255.255.224` (`/27`)
     * **Default gateway:** *(kosongkan saja)*
   * Klik **OK**.

### 2. Reset RouterBOARD & Pasang IP Backbone
1. Buka **Winbox** → klik tab **Neighbors**. Ketiga MikroTik akan muncul lewat **MAC Address**.
2. Login ke masing-masing router (user: `admin`, password: kosong), buka **New Terminal**, lalu reset bersih:
   ```routeros
   /system reset-configuration no-defaults=yes skip-backup=yes
   ```
3. Setelah reboot, login lagi lewat MAC Address di Winbox, lalu beri identitas dan IP `ether5`:
   * **R1:** `/system identity set name=R1` dan `/ip address add address=192.188.2.161/27 interface=ether5`
   * **R2:** `/system identity set name=R2` dan `/ip address add address=192.188.2.162/27 interface=ether5`
   * **R3:** `/system identity set name=R3` dan `/ip address add address=192.188.2.163/27 interface=ether5`

### 3. Import Config `.rsc`
1. **Penting:** Sebelum di-import, beri tanda `#` (komentar) pada baris `/ip address add ... interface=ether5` di file `.rsc` supaya tidak error bentrok dengan IP yang baru saja dipasang.
2. Pada `R3.rsc`, masukkan **MAC Address VM Ubuntu** dari Laptop 2.
3. *Drag & drop* file `R1.rsc`, `R2.rsc`, `R3.rsc` ke menu **Files** di masing-masing Winbox.
4. Jalankan di **New Terminal** masing-masing router:
   ```routeros
   /import file-name=R1.rsc
   ```
   *(Sesuaikan `R2.rsc` dan `R3.rsc`).*

---

## 🐧 Setup Laptop 2: SRV-Yan (VM Ubuntu)

### 1. Kunci Network Adapter ke Mode Bridged (Ethernet Fisik)
Colok kabel dari **`R3 ether1`** ke port LAN (atau USB-to-LAN) Laptop 2 terlebih dahulu, lalu atur VM:

* **Jika pakai VMware:**
  1. *VM Settings* → *Network Adapter* → pilih **Bridged (Connected directly to the physical network)**.
  2. Buka menu *Edit* → *Virtual Network Editor* → klik *Change Settings*.
  3. Pilih **VMnet0 (Bridged)** → pada *Bridged to*, ubah dari *Automatic* ke nama **adapter Ethernet fisik** laptop.
* **Jika pakai VirtualBox:**
  1. *Settings* → *Network* → *Adapter 1*.
  2. *Attached to:* **Bridged Adapter** → *Name:* pilih **adapter Ethernet fisik** laptop.

### 2. Cek MAC Address & Minta IP Static Lease
1. Buka terminal di Ubuntu VM, cek MAC Address interface Ethernet-nya (biasanya `ens33` atau `enp0s3`):
   ```bash
   ip -br link
   ```
2. Berikan MAC Address tersebut ke **Laptop 1** untuk dimasukkan ke static lease di **R3**.
3. Setelah R3 selesai dikonfigurasi, paksa Ubuntu meminta IP baru:
   ```bash
   sudo dhclient -r && sudo dhclient
   ip -br addr
   ```
   Pastikan IP yang didapat adalah **`192.188.2.130/27`** dan `ping -c 3 192.188.2.129` berhasil.

### 3. Konfigurasi DNS (BIND9)
Jalankan blok perintah berikut secara berurutan di terminal Ubuntu:

```bash
# 1. named.conf.options (dengan forwarders 1.1.1.1 & 8.8.8.8)
cat << 'EOF' | sudo tee /etc/bind/named.conf.options
options {
    directory "/var/cache/bind";
    listen-on { any; };
    listen-on-v6 { none; };
    allow-query { any; };
    recursion yes;
    forwarders {
        1.1.1.1;
        8.8.8.8;
    };
    dnssec-validation no;
};
EOF

# 2. named.conf.local
cat << 'EOF' | sudo tee /etc/bind/named.conf.local
zone "netics.org" {
    type master;
    file "/etc/bind/db.netics.org";
};
EOF

# 3. db.netics.org
cat << 'EOF' | sudo tee /etc/bind/db.netics.org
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

# 4. Validasi & Restart BIND9
sudo named-checkconf
sudo named-checkzone netics.org /etc/bind/db.netics.org
sudo systemctl restart named
```

### 4. Konfigurasi HTTP (NGINX)
```bash
# 1. Buat / timpa index.html
cat << 'EOF' | sudo tee /var/www/html/index.html
<!DOCTYPE html>
<html>
<head><title>www.netics.org</title></head>
<body>
<h1>Selamat datang di www.netics.org</h1>
<p>Dilayani oleh SRV-Yan (192.188.2.130)</p>
</body>
</html>
EOF

# 2. Atur server block default
cat << 'EOF' | sudo tee /etc/nginx/sites-available/default
server {
    listen 80 default_server;
    server_name www.netics.org;
    root /var/www/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
EOF

# 3. Validasi & Restart NGINX
sudo nginx -t
sudo systemctl restart nginx
```

### 5. Aktifkan SSH & Matikan Firewall Ubuntu
```bash
sudo systemctl enable --now ssh
sudo ufw disable

# Verifikasi port 22 (SSH), 53 (DNS), dan 80 (HTTP) sudah LISTEN
sudo ss -tulpn | grep -E ':22|:53|:80'
```

---

## ✅ Checklist Cepat Sebelum Dinilai
- [ ] **Laptop 1** bisa ping ke `192.188.2.161`, `.162`, `.163` dan buka Winbox ketiga router.
- [ ] **Laptop 2 (SRV-Yan)** mendapat IP `192.188.2.130/27`, serta `nslookup www.netics.org 127.0.0.1` dan `curl http://127.0.0.1` berhasil.
- [ ] **PC Lab (Client)** sudah diset ke *Obtain IP & DNS automatically* (DHCP) dan Windows Firewall dimatikan jika menghalangi tes ping.
