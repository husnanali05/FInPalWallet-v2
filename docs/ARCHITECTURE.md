# FinPal Wallet — System Architecture

## Overview

FinPal Wallet is a full-stack AI-powered personal finance application consisting of:
- A **Flutter Web** frontend (compiled to WASM/JS)
- A **Node.js/TypeScript** backend API
- One core **AI model**: Meta Llama 3.2 Vision (on-premise GKE GPU Node)
- **Datadog** for full observability: RUM, APM, LLM Observability, and GPU monitoring
- Deployed on **Google Kubernetes Engine (GKE)**

---

## System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          USER (Browser / PWA)                               │
│                    Flutter Web App (Dart → WASM/JS)                         │
│               Datadog RUM SDK | Datadog Browser Logs SDK                    │
└──────────────────────────┬──────────────────────────────────────────────────┘
                           │ HTTP (Port 80)
                           ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                  GKE — namespace: finpal                                     │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │  LoadBalancer Service (35.198.224.79:80)                            │   │
│  └─────────────────────────┬───────────────────────────────────────────┘   │
│                             │                                               │
│  ┌──────────────────────────▼──────────────────────────────────────────┐   │
│  │  finpal-app Pod ×2 replicas                                          │   │
│  │                                                                      │   │
│  │  ┌──────────────────────────────────────────────────────────────┐   │   │
│  │  │  Node.js Express Server (:3000)                              │   │   │
│  │  │                                                              │   │   │
│  │  │  POST /api/llama/chat      → Llama Service (ClusterIP)      │   │   │
│  │  │  GET  /*                   → Flutter web build/web/         │   │   │
│  │  │                                                              │   │   │
│  │  │  dd-trace: APM + LLM Observability spans                    │   │   │
│  │  └──────────────────────────────────────────────────────────────┘   │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
              │                              
              │ POST /v1/chat/completions    
              ▼                              
┌───────────────────────────┐   
│  GKE — namespace: default │   
│                           │   
│  Llama 3.2 11B Vision Pod │   
│  ─────────────────────── │   
│  vLLM Server (:7080)      │   
│  2× NVIDIA L4 GPU         │   
│  58Gi RAM                 │   
│  tensor-parallel-size=2   │   
└───────────────────────────┘   

┌─────────────────────────────────────────────────────────────────────────────┐
│                  GKE — namespace: datadog                                    │
│                                                                             │
│  DatadogAgent DaemonSet (on every node)                                     │
│  ─────────────────────────────────────────────────────────────────────────  │
│  APM Trace Agent | Log Collection | GPU Metrics (DCGM/NVML) | Process Agent │
│                                                                             │
│  DatadogAgentProfile/gpu-nodes → affinity to GPU nodes                      │
└──────────────────────────────────────────┬──────────────────────────────────┘
                                           │ HTTPS → datadoghq.com
                                           ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Datadog Cloud Platform                              │
│                                                                             │
│  ┌────────────┐  ┌────────────┐  ┌─────────────────┐  ┌───────────────┐   │
│  │    RUM     │  │    APM     │  │ LLM Observability│  │ GPU Monitoring│   │
│  │            │  │            │  │                  │  │               │   │
│  │ Session    │  │ Distributed│  │ llama-vision-chat│  │ NVIDIA L4     │   │
│  │ Replay     │  │ Tracing    │  │                  │  │               │   │
│  │ Core Web   │  │ Error      │  │ Token metrics    │  │ Utilization   │   │
│  │ Vitals     │  │ Tracking   │  │ Latency p50/p95  │  │ Memory        │   │
│  │ User       │  │ Service    │  │                  │  │ Temperature   │   │
│  │ Journeys   │  │ Map        │  │                  │  │               │   │
│  └────────────┘  └────────────┘  └─────────────────┘  └───────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Component Breakdown

### Frontend — Flutter Web

| File/Folder | Responsibility |
|-------------|---------------|
| `lib/main.dart` | App entry point, `MainChassis` shell, all screens |
| `lib/models/transaction.dart` | Transaction domain model |
| `lib/models/chat_message.dart` | Chat message domain model |
| `lib/models/account.dart` | FinAccount model, buildAccountIcon helper |
| `lib/models/savings.dart` | Budget, SavingsHistoryLog, SavingsGoal models |
| `lib/models/models.dart` | Barrel export for all models |
| `lib/utils/theme.dart` | `NectarTheme` design system (dark/light, color tokens) |
| `lib/utils/formatters.dart` | `formatRupiah`, `formatFullRupiah`, `getCategoryEmoji` |
| `lib/utils/constants.dart` | API endpoints, SharedPreferences keys, default categories |
| `web/index.html` | HTML shell with Datadog RUM & Logs SDK |

**State Management:** Local `StatefulWidget` + `SharedPreferences` (no external state manager).

**Screens (inside `_MainChassisState`):**
| Screen | Description |
|--------|-------------|
| 🏠 Dashboard | Balance summary, spending chart, quick-add transaction |
| 💬 Chat | FIN-PAL AI companion (text + image/receipt input) |
| 📋 Transactions | Filtered list, search, category filter, delete |
| 🐖 Savings | Savings goals progress, deposit/withdraw |
| 🏦 Accounts | Multi-wallet management, transfers |
| 📊 Reports | Monthly trend chart, donut chart by category |
| ⚙️ Settings | Theme, currency, slay mode, data export/import |

---

### Backend — Node.js/TypeScript

| File | Responsibility |
|------|---------------|
| `server.ts` | Express server, API routes, Datadog LLM tracing |
| `package.json` | `express`, `dd-trace`, `dotenv`, `esbuild` |
| `Dockerfile` | Multi-stage build: Flutter Web → Node.js runtime |

**API Routes:**
| Method | Path | Description |
|--------|------|-------------|
| `POST` | `/api/llama/chat` | CORS proxy to Llama Vision inference service |
| `GET` | `/*` | Serve Flutter web SPA (fallback to `index.html`) |

---

### AI Models

```
Llama 3.2 11B Vision (GKE GPU Node)
├── Receipt image OCR & item extraction
├── Encouraging or savage Gen-Z Indoglish chat replies & transaction parsing
├── OpenAI-compatible API via vLLM
├── 2× NVIDIA L4 GPU, tensor-parallel-size=2
└── Proxied through Node.js (CORS bypass)
```

---

### Infrastructure (Kubernetes)

```
GKE standard-cluster (asia-southeast1, 9 nodes, e2-standard-8)
│
├── namespace: finpal
│   ├── Deployment/finpal-app     ← 2 replicas
│   │   resources: 200m–500m CPU, 256–512Mi RAM
│   │   image: asia-southeast1-docker.pkg.dev/datadogai-event/finpal-repo/finpal-app:latest
│   └── Service/finpal-app-service ← LoadBalancer → 35.198.224.79:80
│
├── namespace: default
│   ├── Deployment/llama-3-2-11b-vision ← 1 replica, GPU node
│   │   resources: 15 CPU, 58Gi RAM, 2× nvidia.com/gpu
│   │   nodeSelector: cloud.google.com/gke-accelerator: nvidia-l4
│   └── Service/llama-3-2-11b-vision-service ← ClusterIP :8000
│
└── namespace: datadog
    ├── DatadogAgent/datadog          ← Operator CR (DaemonSet)
    │   features: APM, logs, orchestrator, GPU, admissionController
    └── DatadogAgentProfile/gpu-nodes ← GPU affinity profile
```

**Kubernetes Manifests (`k8s/`):**
| File | Description |
|------|-------------|
| `finpal-deployment.yaml` | App Deployment + LoadBalancer Service |
| `llama-deployment.yaml` | Llama 3.2 Vision GPU Deployment + Service |
| `datadog-agent.yaml` | DatadogAgent Custom Resource (Operator) |
| `datadog-gpu-profile.yaml` | GPU node affinity profile |
| `datadog-values-GPU-GCP.yaml` | Helm values for Datadog chart install |

---

### Observability (Datadog)

```
Data Collection Sources:
┌───────────────────┐   ┌───────────────────┐   ┌───────────────────┐
│  Browser (RUM)    │   │  Node.js (dd-trace)│   │  DD Agent DaemonSet│
│                   │   │                   │   │                   │
│ - User sessions   │   │ - APM spans       │   │ - Container logs  │
│ - Click tracking  │   │ - LLM spans       │   │ - GPU metrics     │
│ - Core Web Vitals │   │   · llama-chat    │   │ - Node metrics    │
│ - Network errors  │   │ - Token counts    │   │ - K8s events      │
│ - JS errors       │   │                   │   │ - Process metrics │
│ - Session replay  │   │                   │   │                   │
└───────────────────┘   └───────────────────┘   └───────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                                 ▼
                    Datadog Cloud (datadoghq.com)
```

**LLM Trace Spans:**
| Span | Model | Metrics Tracked |
|------|-------|-----------------|
| `llama-vision-chat` | Llama 3.2 11B Vision | input_tokens, output_tokens, latency, messages |

---

## Data Flow — AI Transaction Entry

```
1. User: "beli boba 25k"
         │
2. Flutter → POST /api/llama/chat
   { model: "meta-llama/Llama-3.2-11B-Vision-Instruct", messages: [...] }
         │
3. Node.js:
   - Start LLM span: llmobs.trace({ name: 'llama-vision-chat' })
   - Proxy request to vLLM on default namespace GKE service
   - llmobs.annotate(tokens, input, output)
         │
4. Llama 3.2 Vision returns:
   {
     "choices": [{
       "message": {
         "role": "assistant",
         "content": "{\"date\":\"2026-07-02\",\"category\":\"Food\",\"amount\":25000,\"description\":\"Boba drink\",\"type\":\"expense\",\"slangExplanation\":\"Literally sedekah ke boba bestie 💀\",\"reply\":\"25k on boba AGAIN?! Your wallet is crying 💸\"}"
       }
     }]
   }
         │
5. Flutter:
   - Saves Transaction to SharedPreferences
   - Shows FIN-PAL reply in chat bubble
   - Updates dashboard balance
         │
6. Datadog:
   - LLM span visible in LLM Observability dashboard
   - Token usage tracked
   - RUM records user interaction
```

---

## CI/CD Pipeline

```
git push → gcloud builds submit
         │
         ▼ Cloud Build (~4 minutes)
┌─────────────────────────────────────────────────────────────┐
│  Stage 1 (Flutter Web)                                       │
│  flutter pub get && flutter build web --release              │  ~70s
│  Output: build/web/                                          │
├─────────────────────────────────────────────────────────────┤
│  Stage 2 (Node.js)                                           │
│  npm ci && npm run build                                     │  ~15s
│  Output: dist/server.cjs                                     │
├─────────────────────────────────────────────────────────────┤
│  Stage 3 (Final Image)                                       │
│  Copy build/web + dist/ → node:20-alpine runtime            │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
Artifact Registry: asia-southeast1-docker.pkg.dev/datadogai-event/finpal-repo/finpal-app:latest
         │
         ▼
kubectl rollout restart deployment finpal-app -n finpal
         │
         ▼
GKE: Rolling update (zero downtime, 2 replicas)
     imagePullPolicy: Always → always pulls latest
```

---

## Environment Variables Reference

| Variable | Set In | Required | Description |
|----------|--------|----------|-------------|
| `DD_API_KEY` | K8s Secret `datadog-secret` | ✅ | Datadog API key |
| `LLAMA_URL` | K8s Deployment env | ✅ | Llama ClusterIP URL |
| `DD_LLMOBS_ENABLED` | K8s Deployment env | ✅ | Enable LLM Observability |
| `DD_LLMOBS_ML_APP` | K8s Deployment env | ✅ | App name in Datadog LLM dashboard |
| `DD_LLMOBS_AGENTLESS_ENABLED` | K8s Deployment env | ✅ | Direct API submission |
| `DD_SITE` | K8s Deployment env | ✅ | `datadoghq.com` |
| `NODE_ENV` | K8s Deployment env | ⚠️ | `production` |

---

*FinPal Wallet v1.0.0 — July 2026*
