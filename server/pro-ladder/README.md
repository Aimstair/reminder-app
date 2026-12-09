# pro-ladder — Pro seat counter

The app's only backend (`docs/architecture.md` §10, decision D1). It counts real `pro_lifetime`
sales from Google Play, publishes the spots left, and raises the Play price when a step of 25 fills
($2.99 → +$1 per step → $9.99 from buyer 176). Refunds don't give a spot back. Test (license-tester)
purchases are never counted (PRO-10). It stores only a SHA-256 of each purchase token and the count.

| Endpoint | Who calls it | What it does |
|---|---|---|
| `GET /pro/ladder` | the app's Pro screen (PRO-6) | `{ step, priceUsd, nextPriceUsd, spotsLeft, stepSize }`, cached 60 s |
| `POST /pubsub` | Pub/Sub push (OIDC token checked) | Play RTDN → verify → count once → raise price if a step filled |

`npm test` runs the ladder math tests.

## One-time setup (Google Cloud + Play Console)

Run in a shell with `gcloud` logged in. Pick a region close to most buyers; `europe-west1` below.

```sh
PROJECT=reminder-app-517212         # the project RevenueCat and the Play topic live in
REGION=europe-west1
gcloud config set project $PROJECT
gcloud services enable run.googleapis.com pubsub.googleapis.com firestore.googleapis.com \
  androidpublisher.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com
gcloud firestore databases create --location=$REGION

# Service account the service runs as. In Play Console → Users and permissions, invite this
# e-mail with ONLY: "View financial data" and "Manage store presence".
gcloud iam service-accounts create pro-ladder
RUN_SA=pro-ladder@$PROJECT.iam.gserviceaccount.com
gcloud projects add-iam-policy-binding $PROJECT --member=serviceAccount:$RUN_SA --role=roles/datastore.user

# Deploy (public, because GET /pro/ladder is public; POST /pubsub checks the push token itself).
gcloud run deploy pro-ladder --source . --region $REGION --service-account $RUN_SA \
  --allow-unauthenticated --max-instances 2 --memory 256Mi
URL=$(gcloud run services describe pro-ladder --region $REGION --format='value(status.url)')

# Play allows ONE notification topic per app, and RevenueCat needs it too. Connect RevenueCat
# first (RevenueCat → app → Google Play → "Connect to Google Real-Time Developer Notifications"
# with this project): it creates the topic here and puts its name in Play Console. Copy the topic
# ID it shows (the last part of projects/$PROJECT/topics/<ID>) into TOPIC. Our subscription below
# is a second subscriber on the same topic, so both receive every notification.
TOPIC=Play-Store-Notifications   # created by RevenueCat in project reminder-app-517212
gcloud iam service-accounts create pro-ladder-push
PUSH_SA=pro-ladder-push@$PROJECT.iam.gserviceaccount.com
gcloud pubsub subscriptions create play-rtdn-pro-ladder --topic $TOPIC \
  --push-endpoint=$URL/pubsub --push-auth-service-account=$PUSH_SA --push-auth-token-audience=$URL/pubsub \
  --ack-deadline=60 --min-retry-delay=30s --max-retry-delay=600s
gcloud run services update pro-ladder --region $REGION \
  --set-env-vars PUSH_AUDIENCE=$URL/pubsub,PUSH_SERVICE_ACCOUNT=$PUSH_SA
```

Then:

1. **Play Console → Monetize → Monetization setup → Real-time developer notifications:** check the
   topic is the one RevenueCat set, with notifications for *all one-time products*. Press **Send test
   notification** — RevenueCat shows it as received and this service's log shows a 204.
2. **Owner e-mail on a failed raise:** Cloud Logging → create a log-based alert on
   `resource.type="cloud_run_revision" AND severity>=ERROR AND jsonPayload.message="PRICE RAISE FAILED"`
   with an e-mail notification channel. Pub/Sub redelivers the notification, so the raise retries too.
3. **Check:** `curl $URL/pro/ladder` → `{"step":0,"priceUsd":2.99,"nextPriceUsd":3.99,"spotsLeft":25,"stepSize":25}`.
4. **App build:** add `--dart-define=PRO_LADDER_URL=$URL/pro/ladder` to `flutter build appbundle`.

## Before launch: verify the price raise once

`raiseTo()` uses Play's newer one-time-products API (`monetization.onetimeproducts`). Before real
sales, create a throwaway product, point `PRODUCT` at it locally, call `raiseTo(1)` with the
service account's key, and check in Play Console that every country's price moved to the $3.99
equivalent. Then delete the throwaway product.
