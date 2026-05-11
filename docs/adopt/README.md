# 🐾 SoberSynq — Adopt a Friend Feature
## Palm Springs Animal Shelter Integration

A plug-and-play Flutter feature module + Python backend for pet adoption inside the SoberSynq app.

---

## 📦 What's Inside

```
sobersynq_adopt_feature/
├── flutter/              → Drop into your existing Flutter app
│   └── lib/features/adopt/
├── backend/              → Python FastAPI server → deploy to Google Cloud Run
├── demo/                 → index.html standalone web demo (open in browser)
└── docs/                 → Setup guides
```

---

## 🚀 Quick Start for Developers

### Step 1 — Flutter Setup

1. Copy `flutter/lib/features/adopt/` into your Flutter project at `lib/features/adopt/`
2. Add dependencies to your `pubspec.yaml`:

```yaml
dependencies:
  http: ^1.1.0
  cached_network_image: ^3.3.0
  flutter_animate: ^4.3.0
  provider: ^6.1.1
  go_router: ^12.0.0
```

3. Add the route to your app router:

```dart
GoRoute(
  path: '/adopt',
  builder: (context, state) => const AdoptHomeScreen(),
),
```

4. Add a button anywhere in SoberSynq to navigate:

```dart
ElevatedButton(
  onPressed: () => context.go('/adopt'),
  child: const Text('🐾 Adopt a Friend'),
)
```

5. Set your backend URL in `flutter/lib/features/adopt/services/adopt_api_service.dart`:

```dart
static const String baseUrl = 'https://your-cloud-run-url.run.app';
```

---

### Step 2 — Backend Setup

1. Get API credentials:
   - **Petfinder API** (used by Palm Springs Animal Shelter): https://www.petfinder.com/developers/
   - Sign up → get `CLIENT_ID` and `CLIENT_SECRET`

2. Set environment variables:
```bash
export PETFINDER_CLIENT_ID=your_client_id
export PETFINDER_CLIENT_SECRET=your_client_secret
export SHELTER_ID=CA1971   # Palm Springs Animal Shelter Petfinder ID
```

3. Run locally:
```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --reload --port 8080
```

4. Deploy to Google Cloud Run:
```bash
gcloud run deploy sobersynq-adopt \
  --source . \
  --region us-west1 \
  --set-env-vars PETFINDER_CLIENT_ID=xxx,PETFINDER_CLIENT_SECRET=xxx,SHELTER_ID=CA1971
```

---

## 🎨 Brand Colors (SoberSynq)
Primary:   #1A3C5E  (deep navy)
Accent:    #4ECDC4  (teal)
Warm:      #F7B731  (gold)
Light:     #F8F9FA
Text:      #2C3E50

---

## 📱 Feature Flow

1. **Adopt Home** → hero screen with two CTAs
   - "Are You Ready?" → Quiz
   - "Meet the Animals" → Browse listing

2. **Readiness Quiz** → 5 questions, multiple choice
   - Result: Ready / Almost Ready / Not Yet
   - Either way → CTA to view animals

3. **Animal Listing** → filtered grid
   - Filter by: Species, Sex, Age Group, Size, Breed
   - Search by name
   - Real-time from Petfinder API

4. **Animal Detail** → full profile
   - Photos carousel, attributes, description
   - "Start Adoption" → links to Palm Springs Animal Shelter website

---

## 🔑 API Endpoints (Backend)

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/animals` | List animals (supports filters) |
| GET | `/animals/{id}` | Single animal detail |
| GET | `/animals/types` | Available breeds/types for filters |
| GET | `/health` | Health check |

---

## 📞 Palm Springs Animal Shelter
- Website: https://www.palmspringsca.gov/government/departments/animal-services
- Petfinder: Search "Palm Springs Animal Shelter" CA
- Phone: (760) 416-5718

---

## ⚙️ Tech Stack
- **Frontend**: Flutter (Dart)
- **Backend**: Python 3.11 + FastAPI
- **Deploy**: Google Cloud Run
- **CDN/Edge**: Cloudflare
- **Data**: Petfinder API v2

---

*Built for SoberSynq — sobersynq.org*
