# 🚀 Deployment Guide — Google Cloud Run + Cloudflare

## Prerequisites
- Google Cloud account with billing enabled
- `gcloud` CLI installed and authenticated
- Cloudflare account (for CDN/edge)
- Petfinder developer account (free at petfinder.com/developers)

---

## Step 1: Get Petfinder API Keys

1. Go to https://www.petfinder.com/developers/
2. Create a free developer account
3. Note your `API Key` (client_id) and `Secret` (client_secret)
4. Find Palm Springs Animal Shelter ID:
   - Go to https://www.petfinder.com/animal-shelters-and-rescues/search/
   - Search "Palm Springs Animal Shelter, CA"
   - The ID appears in the URL (e.g., CA1971)

---

## Step 2: Create Google Cloud Project

```bash
# Create project
gcloud projects create sobersynq-adopt --name="SoberSynq Adopt"
gcloud config set project sobersynq-adopt

# Enable required APIs
gcloud services enable run.googleapis.com
gcloud services enable cloudbuild.googleapis.com
gcloud services enable secretmanager.googleapis.com
```

---

## Step 3: Store Secrets Securely

```bash
# Store API keys in Secret Manager (never hardcode!)
echo -n "YOUR_PETFINDER_CLIENT_ID" | \
  gcloud secrets create petfinder-client-id --data-file=-

echo -n "YOUR_PETFINDER_CLIENT_SECRET" | \
  gcloud secrets create petfinder-client-secret --data-file=-
```

---

## Step 4: Deploy to Cloud Run

```bash
cd backend

# Deploy (Cloud Run builds from source automatically)
gcloud run deploy sobersynq-adopt \
  --source . \
  --region us-west1 \
  --allow-unauthenticated \
  --set-env-vars="SHELTER_ID=CA1971" \
  --set-secrets="PETFINDER_CLIENT_ID=petfinder-client-id:latest,PETFINDER_CLIENT_SECRET=petfinder-client-secret:latest" \
  --memory=512Mi \
  --cpu=1 \
  --min-instances=0 \
  --max-instances=10
```

After deploy, you'll get a URL like:
`https://sobersynq-adopt-xxxxxx-uw.a.run.app`

---

## Step 5: Configure Cloudflare (CDN + Edge)

1. In Cloudflare dashboard → Add your domain
2. Create a CNAME record:
   - Name: `adopt-api`
   - Target: `sobersynq-adopt-xxxxxx-uw.a.run.app`
   - Proxy: ✅ Enabled (orange cloud)

3. Enable caching rules for `/animals` endpoint (5 min TTL):
   - Cloudflare → Rules → Cache Rules
   - Match: `hostname contains adopt-api.sobersynq.org AND uri.path contains /animals`
   - Cache TTL: 300 seconds

4. Update Flutter app:
   ```dart
   static const String baseUrl = 'https://adopt-api.sobersynq.org';
   ```

---

## Step 6: Update Flutter App

In `flutter/lib/features/adopt/services/adopt_api_service.dart`:
```dart
static const String baseUrl = 'https://adopt-api.sobersynq.org';
// or use your direct Cloud Run URL
```

---

## Testing

```bash
# Health check
curl https://sobersynq-adopt-xxxxxx-uw.a.run.app/health

# Get dogs
curl "https://sobersynq-adopt-xxxxxx-uw.a.run.app/animals?type=Dog"

# Get cats, female, small
curl "https://sobersynq-adopt-xxxxxx-uw.a.run.app/animals?type=Cat&gender=Female&size=Small"

# Get specific animal
curl "https://sobersynq-adopt-xxxxxx-uw.a.run.app/animals/12345678"
```

---

## Cost Estimate (Google Cloud Run)
- First 2M requests/month: **FREE**
- Beyond: ~$0.40/million requests
- Memory: ~$0.00002 per GB-second
- **Expected monthly cost for moderate usage: $0–$5**

---

## Monitoring

```bash
# View logs
gcloud run services logs read sobersynq-adopt --region us-west1

# View metrics in Cloud Console
open https://console.cloud.google.com/run/detail/us-west1/sobersynq-adopt/metrics
```
