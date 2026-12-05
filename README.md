# FinPal Wallet 💸

> AI-powered personal finance tracker for Gen Z — built with Flutter Web, Node.js, and deployed on Google Kubernetes Engine.

[![Deploy Status](https://img.shields.io/badge/deploy-GKE-blue)](https://35.198.224.79)
[![Monitored by](https://img.shields.io/badge/monitored%20by-Datadog-purple)](https://datadoghq.com)

---

## Overview

**FinPal Wallet** is a full-stack personal finance app with an AI companion (FIN-PAL) that helps you track expenses, analyze spending habits, and roast your financial decisions in Gen Z Indoglish slang.

### Key Features
- 💬 **AI Chat** — Talk to FIN-PAL, powered by Llama 3.2 11B Vision
- 🧾 **Receipt Scanner** — Upload receipt images for auto-categorization (Llama 3.2 Vision)
- 📊 **Dashboard** — Real-time expense breakdown with animated charts
- 🎯 **Savings Goals** — Track savings targets visually
- 😈 **Slay Mode** — Unleash maximum financial roasting
- 🏦 **Multi-Account** — Support for multiple wallet accounts + transfers
- 📱 **PWA Ready** — Installable as a Progressive Web App

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter Web (Dart) |
| Backend | Node.js + Express + TypeScript |
| AI Engine | Meta Llama 3.2 11B Vision (vLLM on GKE GPU Node) |
| Observability | Datadog RUM, APM, LLM Observability, Logs |
| Container | Docker (multi-stage build) |
| Infrastructure | Google Kubernetes Engine (GKE) |
| Registry | Google Artifact Registry |

---

## Project Structure

```
.
├── lib/                    # Flutter frontend
│   ├── main.dart           # Application entry point & all screens
│   ├── models/             # Domain data models (barrel exported)
│   └── utils/              # Theme, formatters, and constants utilities
├── web/                    # Flutter web assets
│   ├── index.html          # HTML shell (Datadog RUM initialized here)
│   ├── manifest.json       # PWA manifest
│   └── icons/              # App icons
├── k8s/                    # Kubernetes manifests
│   ├── finpal-deployment.yaml     # FinPal app Deployment + Service
│   ├── llama-deployment.yaml      # Llama 3.2 Vision Deployment + Service
│   ├── datadog-agent.yaml         # Datadog Operator config
│   ├── datadog-gpu-profile.yaml   # GPU node profile for Datadog
│   └── datadog-values-GPU-GCP.yaml # Helm values for Datadog agent
├── docs/                   # Documentation
│   ├── ARCHITECTURE.md     # System architecture diagram (Llama only)
│   ├── SYSTEM_GUIDE.md     # Internal system guide
│   └── Datadog_Guide.md    # Datadog integration guide
├── server.ts               # Node.js backend (Llama proxy)
├── package.json            # Node.js dependencies
├── pubspec.yaml            # Flutter dependencies
├── Dockerfile              # Multi-stage Docker build
└── .env.example            # Environment variable template
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/learn-flutter) >= 3.6.0
- [Node.js](https://nodejs.org/) >= 20
- [Docker](https://www.docker.com/) (for containerized builds)
- A running Llama 3.2 Vision endpoint (local or inside GKE)

### 1. Clone & Install

```bash
# Install Flutter dependencies
flutter pub get

# Install Node.js dependencies
npm install
```

### 2. Configure Environment

```bash
cp .env.example .env
# Edit .env and configure your LLAMA_URL if it differs from the default
```

### 3. Run Locally

```bash
# Terminal 1: Start the backend
npm run dev

# Terminal 2: Start Flutter web
flutter run -d chrome
```

The app will be available at `http://localhost:3000`.

---

## Deployment (GKE)

### Build & Push Docker Image

```bash
gcloud builds submit --tag asia-southeast1-docker.pkg.dev/datadogai-event/finpal-repo/finpal-app:latest .
```

### Deploy to Kubernetes

```bash
# Apply all manifests
kubectl apply -f k8s/finpal-deployment.yaml
kubectl apply -f k8s/llama-deployment.yaml
kubectl apply -f k8s/datadog-agent.yaml
kubectl apply -f k8s/datadog-gpu-profile.yaml

# Restart after new image
kubectl rollout restart deployment finpal-app -n finpal

# Get external IP
kubectl get service finpal-app-service -n finpal
```

---

## Observability (Datadog)

| Feature | Details |
|---------|---------|
| **RUM** | Browser session recording, user interactions, core web vitals |
| **APM** | Distributed tracing for all API calls |
| **LLM Observability** | Token usage, latency, and traces for Llama chat & vision calls |
| **Logs** | Container log forwarding via Datadog Agent |
| **GPU Monitoring** | NVIDIA L4 GPU utilization for Llama inference |

---

## Environment Variables

See [`.env.example`](.env.example) for full documentation of all supported environment variables.

---

## License

Private — Datadog AI Event 2026
