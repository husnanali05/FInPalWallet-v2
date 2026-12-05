# Panduan Spesifikasi Sistem & Arsitektur IT
## Project: FinPal Wallet — Gen-Z Personal Finance Tracker
**Status Dokumen:** Aktif / Release v1.0.0  
**Disusun Oleh:** Senior IT & Cloud Infrastructure Team  
**Tanggal:** 19 Juni 2026

---

## 1. Ringkasan Sistem (System Overview)

**FinPal Wallet** adalah aplikasi manajemen keuangan personal interaktif yang dirancang khusus untuk generasi muda (Gen-Z). Aplikasi ini menggabungkan pencatatan keuangan tradisional (pemasukan, pengeluaran, target tabungan) dengan **AI Companion** interaktif bergaya bahasa gaul (Indoglish/slang). AI ini dapat memberikan kritik pedas (*Slay Mode*) atau dukungan bersahabat (*Friendly Mode*).

Aplikasi ini menggunakan framework **Flutter** untuk antarmuka pengguna (Web & Mobile), didukung oleh **Node.js Express** sebagai gateway API backend, dan memanfaatkan model **Llama 3.2 Vision (11B)** yang berjalan di klaster **Google Kubernetes Engine (GKE) Autopilot** dengan akselerasi GPU NVIDIA untuk pembacaan struk belanja otomatis (OCR). Seluruh kesehatan infrastruktur dipantau secara langsung menggunakan **Datadog**.

### Arsitektur Aliran Data (Data Flow Architecture)

```mermaid
graph TD
    User([User / Browser])
    FlutterWeb[Flutter Web Frontend - Port 3000/Web]
    ExpressServer[Express.js Backend - Port 3000/API]
    K8sLB[Kubernetes LoadBalancer Llama - Port 8000]
    LlamaVision[Llama 3.2 Vision Pod - GKE GPU Node]
    Datadog[Datadog Agent - GKE DaemonSet]

    User -->|Akses UI / Unggah Struk| FlutterWeb
    FlutterWeb -->|POST /api/llama/chat| ExpressServer
    ExpressServer -->|Proxy Request| K8sLB
    K8sLB -->|Route Traffic| LlamaVision
    LlamaVision -->|Ekstraksi JSON Transaksi| ExpressServer
    ExpressServer -->|Kirim JSON Response| FlutterWeb
    FlutterWeb -->|Render Kartu Konfirmasi / Rp0 Fallback| User
    
    LlamaVision -.->|Metrik VRAM/GPU & Logs| Datadog
    ExpressServer -.->|CPU/Memory Metrics & App Logs| Datadog
```

---

## 2. Struktur Direktori & Fungsi Berkas (Directory Mapping)

Repositori telah dirapikan sepenuhnya dengan menghapus seluruh berkas frontend React (lama) yang *deprecated*. Sistem kini berbasis monorepo bersih yang menyatukan Flutter Web frontend dan Express.js backend.

```
gen-z-personal-finance-tracker/
├── .env                          # Konfigurasi environment variables lokal
├── Dockerfile                    # Containerization manifest multi-stage
├── app-deployment.yaml           # Manifest deployment aplikasi ke Kubernetes GKE
├── datadog-values-GPU-GCP.yaml   # Nilai konfigurasi Helm untuk Datadog Agent GKE
├── package.json                  # Dependensi dan script build Express backend
├── server.ts                     # Kode Express.js server & proxy API
├── pubspec.yaml                  # Konfigurasi dependensi Flutter
├── lib/                          # Sumber kode Flutter utama
│   └── main.dart                 # Core UI, state management, & API handler Flutter
├── web/                          # Aset pendukung Flutter Web (index.html, dll)
├── build/                        # Output kompilasi lokal (diabaikan dari Git)
└── docs/
    └── SYSTEM_GUIDE.md           # Panduan sistem ini
```

### Rincian Fungsi Berkas Utama

| Nama Berkas / Folder | Tipe | Fungsi Teknis dalam Sistem |
| :--- | :--- | :--- |
| **`lib/main.dart`** | File | **Core Entrypoint UI.** Mengatur seluruh state transaksi, tabungan, integrasi Speech to Text, visualisasi grafik, rendering antarmuka Cyber-Pastel, serta logic parsing UI kartu konfirmasi. |
| **`pubspec.yaml`** | File | Mendefinisikan dependensi Flutter seperti `shared_preferences` untuk caching lokal, `speech_to_text` untuk input suara, dan `google_fonts` untuk tipografi modern. |
| **`server.ts`** | File | **Express Gateway Server.** Mengatur CORS, menyajikan aset Flutter Web statis dari `build/web/` secara efisien, serta menyediakan proxy endpoint API `/api/llama/chat` untuk menghubungkan frontend ke klaster Llama Vision di GKE secara aman tanpa terkendala browser CORS block. |
| **`Dockerfile`** | File | Menyusun proses build container dengan model multi-stage (Stage 1: build Flutter Web; Stage 2: build backend Express; Stage 3: runtime container ramping berbasis Node Alpine). |
| **`app-deployment.yaml`** | File | Manifest deklaratif Kubernetes untuk deployment pod replika (2 unit untuk ketersediaan tinggi) dan service LoadBalancer. |
| **`datadog-values-GPU-GCP.yaml`** | File | Konfigurasi Datadog GKE Autopilot DaemonSet dengan dukungan auto-discovery logs dan deteksi NVIDIA GPU metrics. |

---

## 3. Fitur Unggulan & Implementasi Kode

### A. Slay Mode Toggle Switch
Sakelar kustom di AppBar yang mengubah mode kepribadian AI secara dinamis. Pilihan mode ini dikirimkan ke backend melalui payload `/api/llama/chat` untuk mengubah instruksi prompt sistem (*System Prompt*) pada model Llama.
* **Slay Mode:** Merespons secara sarkastik, savage, dan menghibur menggunakan tren bahasa slang Gen-Z Indoglish.
* **Friendly Mode:** Merespons secara hangat, memotivasi, dan memberikan saran finansial dengan ramah.

### B. Speech to Text (Input Suara)
Aplikasi mendukung input pesan menggunakan suara. Diimplementasikan menggunakan paket `speech_to_text` dengan penanganan izin mikrofon secara otomatis di tingkat peramban/perangkat.

### C. Smart Receipt Scanning & Fallback UI (Rp0)
User dapat mengambil gambar struk menggunakan kamera atau galeri untuk dianalisis oleh Llama 3.2 Vision. Karena model AI terkadang menemui kendala pembacaan jika kualitas foto kurang memadai (buram/gelap), sistem menerapkan **Fallback UI cerdas**:
1. Jika nominal yang berhasil dideteksi adalah `0` (atau null), sistem **tetap memunculkan kartu verifikasi transaksi**.
2. Sistem akan menandai nama barang sebagai "Scan Struk / Receipt" dengan penjelasan gen-z kustom: *"Gagal memproses struk secara otomatis, bestie. 💀 Silakan klik Edit untuk mengisi nominal!"*.
3. User dapat mengeklik tombol **✏ Edit** untuk memperbaiki nominal, deskripsi, atau kategori secara manual sebelum disimpan ke memori aplikasi.

---

## 4. Containerization & GKE Cloud Deployment

Aplikasi ini telah dikemas menggunakan container Docker dan dideploy secara langsung di Google Cloud Platform.

### A. Dockerfile Multi-Stage Build
Dockerfile dirancang dengan performa optimal untuk mengurangi ukuran image akhir (hanya memuat file runtime esensial):

```dockerfile
# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build-env
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY lib/ ./lib/
COPY web/ ./web/
COPY analysis_options.yaml ./
RUN flutter build web --release --no-tree-shake-icons

# Stage 2: Build Node.js backend
FROM node:20-alpine AS backend-env
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY server.ts ./
RUN npm run build

# Final Stage: Production runtime environment
FROM node:20-alpine
WORKDIR /app
COPY --from=backend-env /app/dist ./dist
COPY --from=backend-env /app/package.json ./
COPY --from=backend-env /app/node_modules ./node_modules
COPY --from=build-env /app/build/web ./build/web
EXPOSE 3000
ENV NODE_ENV=production
CMD ["npm", "run", "start"]
```

### B. Manifest Kubernetes (`app-deployment.yaml`)
Aplikasi berjalan di klaster **GKE Autopilot** pada namespace kustom **`finpal`** (menggunakan namespace terpisah karena admission webhook Datadog mengecualikan namespace `default` dari auto-instrumentasi) dengan konfigurasi high-availability (2 replika pods) dan diposisikan di belakang Service LoadBalancer:

* **Image:** `asia-southeast1-docker.pkg.dev/datadogai-event/finpal-repo/finpal-app:latest`
* **Namespace:** `finpal`
* **Port Publik:** `80` (di-forward ke Container port `3000`)
* **Environment Variable:** `LLAMA_URL` diarahkan secara internal lintas-namespace ke nama service DNS Kubernetes `http://llama-3-2-11b-vision-service.default.svc.cluster.local:8000`. Hal ini membuat komunikasi antar-pod menjadi sangat aman dan berlatensi rendah tanpa terekspos ke internet.
* **Datadog Tagging & APM:** Ditambahkan label `admission.datadoghq.com/enabled: "true"` agar modul tracer Datadog APM (`dd-trace`) otomatis di-inject di tingkat container startup oleh admission controller, lengkap dengan Unified Service Tagging (`tags.datadoghq.com/...`).

---

## 5. Panduan Pemeliharaan & Deployment Ulang (Developer Guide)

Gunakan panduan berikut untuk melakukan pembaharuan kode dan men-deploy kembali aplikasi ke cloud.

### A. Persiapan Environment Lokal
1. Pastikan Anda telah masuk ke akun GCP yang sesuai dan mengarahkan gcloud ke project yang benar:
   ```bash
   gcloud config set project datadogai-event
   ```
2. Pastikan kubectl terhubung dengan klaster GKE Autopilot:
   ```bash
   gcloud container clusters get-credentials autopilot-cluster --region asia-southeast1
   ```

### B. Menjalankan Pengembangan secara Lokal
1. Install dependensi Express backend:
   ```bash
   npm install
   ```
2. Jalankan Express server dengan tsx (Hot reload server):
   ```bash
   npm run dev
   ```
3. Di terminal terpisah, jalankan Flutter Web app:
   ```bash
   flutter run -d chrome
   ```

### C. Panduan Detail Build & Deploy Mandiri ke GKE (Menggunakan Cloud Build)

Berikut adalah panduan langkah demi langkah yang sangat detail untuk melakukan build ulang dan deploy mandiri langsung dari terminal PowerShell/Command Prompt Anda pada direktori utama proyek (`c:\Users\ANUNG\Downloads\gen-z-personal-finance-tracker`):

#### **Langkah 1: Segarkan Sesi Login Google Cloud (GCP)**
Karena token akses GCP memiliki batas waktu kedaluwarsa, lakukan autentikasi ulang terlebih dahulu:
```bash
gcloud auth login
```
* **Penjelasan:** Perintah ini membuka peramban secara otomatis untuk masuk menggunakan akun Google Cloud yang memiliki hak akses ke proyek `datadogai-event`.

#### **Langkah 2: Atur Project GCP Aktif**
Mata-matai agar konsol `gcloud` mengarah ke proyek event Datadog yang tepat:
```bash
gcloud config set project datadogai-event
```
* **Verifikasi:** Pastikan muncul output konfirmasi `Updated property [core/project].`

#### **Langkah 3: Ambil Kredensial Klaster GKE Autopilot**
Hubungkan tool `kubectl` lokal ke klaster Kubernetes GKE Autopilot yang berjalan di region Singapura (`asia-southeast1`):
```bash
gcloud container clusters get-credentials autopilot-cluster --region asia-southeast1
```
* **Verifikasi:** Pastikan muncul output `Fetching cluster endpoint and auth data...` dan diakhiri dengan `kubeconfig entry generated for autopilot-cluster`.

#### **Langkah 4: Kompilasi & Build Image Container ke GCP Cloud Build**
Kirimkan seluruh berkas lokal ke Google Cloud Build untuk dirakit menjadi container image (Flutter Web frontend & Express backend) dan diunggah ke Artifact Registry. Ini menghemat kuota internet dan memori lokal karena proses kompilasi dilakukan di server cloud GCP:
```bash
gcloud builds submit --tag asia-southeast1-docker.pkg.dev/datadogai-event/finpal-repo/finpal-app:latest
```
* **Penjelasan:** Proses ini memakan waktu sekitar 3–5 menit untuk mengunduh SDK Flutter, menjalankan `flutter build web`, memasang package NPM, dan melakukan build Docker.
* **Verifikasi:** Tunggu hingga log terminal selesai bergulir dan menampilkan baris sukses seperti:
  `STATUS: SUCCESS`

#### **Langkah 5: Terapkan Manifest Aplikasi Baru ke Kubernetes**
Kirimkan konfigurasi deployment dan LoadBalancer service ke namespace kustom `finpal`:
```bash
kubectl apply -f app-deployment.yaml -n finpal
```
* **Verifikasi:** Terminal harus menampilkan output:
  ```text
  deployment.apps/finpal-app configured
  service/finpal-app-service configured
  ```

#### **Langkah 6: Lakukan Rollout Restart Pods**
Guna memaksa pod-pod lama mati dan digantikan dengan pod baru yang menarik image container terbaru hasil build Langkah 4 (sekaligus memicu auto-injection tracer Datadog APM):
```bash
kubectl rollout restart deployment finpal-app -n finpal
```
* **Verifikasi:** Harus muncul output:
  `deployment.apps/finpal-app restarted`

#### **Langkah 7: Pantau Jalannya Rollout Restart**
Perhatikan proses pergantian pod secara bertahap (rolling update) sampai selesai sepenuhnya:
```bash
kubectl rollout status deployment finpal-app -n finpal
```
* **Verifikasi:** Tunggu sampai terminal menampilkan pesan keberhasilan:
  `deployment "finpal-app" successfully rolled out`

#### **Langkah 8: Dapatkan Alamat IP Publik (Link Web) Baru Anda**
Dapatkan alamat IP publik (LoadBalancer) baru yang dialokasikan oleh Google Cloud:
```bash
kubectl get svc finpal-app-service -n finpal
```
* **Verifikasi:** Anda akan melihat tabel output seperti berikut:
  ```text
  NAME                 TYPE           CLUSTER-IP    EXTERNAL-IP     PORT(S)        AGE
  finpal-app-service   LoadBalancer   10.xx.xx.xx   34.xx.xx.xx     80:3xxxx/TCP   10m
  ```
* Salin IP di bawah kolom **`EXTERNAL-IP`** dan buka di peramban Anda (contoh: `http://34.xx.xx.xx`) untuk mengakses aplikasi web FinPal yang baru dideploy.


---

## 6. Integrasi Pemantauan (Datadog Monitoring)

Infrastruktur FinPal Wallet dipantau 24/7 menggunakan Datadog.

1. **Dashboard Datadog:** Pantau utilisasi CPU/Memory klaster, request logs Express.js backend, dan utilisasi GPU NVIDIA di GPU Nodes.
2. **GPU Monitoring:** Menggunakan NVIDIA DCGM Exporter yang terintegrasi di Datadog Agent GKE untuk mendeteksi temperatur GPU, pemakaian VRAM oleh Llama 3.2 Pods, dan utilitas Tensor Core secara real-time.
3. **Pencarian Log:** Semua container stdout diarahkan ke Datadog Logs dengan tag `service:finpal-app` dan `env:production` untuk mempermudah troubleshooting dan audit transaksi keuangan.

---
**Dokumen Akhir IT Spesifikasi Sistem FinPal Wallet.**
