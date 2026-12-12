# What's In Store — Roadmap

_Last updated: 2026-11-28_

## Vision

A crowdsourced, local "what's in stock right now" app — for chain stores **and** small local
shops that have no online inventory. It replaces buy/find Facebook groups (e.g. YEG Costco)
with something searchable, fresh, and location-aware, and gives small shop owners a free way
to tell their loyal customers what's on the shelf.

**Two kinds of users:**

| | Shoppers | Store owners (and their staff) |
|---|---|---|
| Find | Search/browse stores and products near them | — |
| Report | Post finds, stock levels, prices, photos | Post official stock updates ("just in", "sold out", specials) |
| Ask | Request a stock check at a store | Answer requests for their store |
| Follow | Follow stores, watch items, get push alerts | Build a follower list of loyal customers |
| Trust | Earn points for helpful, confirmed reports | Verified badge; their posts marked official |

**Guiding constraints:** stay on free tiers as long as possible; launch narrow (Edmonton),
then grow; never brand as or imply affiliation with any retailer (no logos/trademarks).

---

## Data model direction

- **stores** — from OpenStreetMap import + user-added (map pin). Location, category, hours.
- **products** — optional barcode (UPC/EAN) for cross-store matching; otherwise scoped to one
  store (bakery bread, thrift finds, local goods).
- **stock_reports** — product × store × time: level, price, quantity, photo, reporter.
  Freshness shown everywhere ("seen 2h ago"); confirmations ("still there" / "gone").
- **requests** — "can someone check X at store Y?"; visible to everyone near/at that store.
- **profiles** — every account is a person. Shopper by default.
- **store_members** — `(user_id, store_id, role: owner | staff, verified_at)`.
  Owner powers come from membership, not from a fixed account type, so one person can own
  several stores, add staff, or be a shopper elsewhere. Sign-up can still ask "Are you a
  store owner?" to route them into the claim flow.
- **store_claims** — pending claims with verification method and status.
- **follows** / **watches** — user → store, user → product; drive push notifications.
- **store_posts** — owner announcements to followers (new arrivals, specials, events).

All access enforced with Postgres row-level security (shoppers can't edit owner posts, staff
can only post for their store, etc.).

---

## Stage 0 — Redo the basics

- [x] Install Flutter; get the existing tests running
- [x] Fix current bugs:
  - [x] Home page re-fetches profile every build (infinite Firestore reads, duplicate profiles)
  - [x] Product create/update not awaited (errors swallowed; new product has no id → crash)
  - [x] "Last Updated" / "Active Request" sorts never match; bad isRequested comparator
  - [x] Crashes: decimal quantity, double spaces in names, missing price/isRequested fields
  - [x] `decativateRequest` writes `active` instead of `isActive`
  - [x] Home buttons push new HomePage instead of returning
  - [x] Camera crashes on devices with no camera; missing iOS camera usage string
  - [x] Unneeded storage permissions; test packages in main dependencies; unused `app_state.dart`
- [x] Move backend Firebase → **Supabase** (Auth, Postgres + RLS, Storage)
- [x] New schema per the data model above (stores with location, products w/ optional barcode,
      profiles + store_members)
- [x] Product variants (size/color/flavor/…), shared editing with full history and restore;
      claimed stores' products are edited by their team, others send suggestions
- [ ] Owner review screen for suggestions (Stage 2 owner dashboard)
- [ ] Web build deployed as a PWA on **Cloudflare Pages**
- [ ] GitHub Actions CI: analyze + tests on every push
- [x] Real app id (`ca.whatsinstore.app`) and app name
- [x] App icon
- [x] Runs in Chrome and the iOS simulator; sign-up and login tested with a real account
- [x] Theme: indigo / golden yellow / spring green / vibrant rose / white (final branding on `brand/logo`)

## Stage 1 — The core loop (shoppers)

- [ ] Import Edmonton stores from OpenStreetMap (Overpass, one-time; ODbL attribution)
- [ ] "Add a missing store" with map pin; duplicate-store detection
- [x] Near me: search by your location or a city, distances, nearest first, and a map of
      stores (tiles: see "Before going live")
- [ ] Browse by store / category
- [ ] Finds & stock reports with photos (client-side compressed to ~200KB), freshness,
      "still there" / "gone" confirmations
- [ ] Barcode scanning (`mobile_scanner`) → autofill from Open Food Facts family; manual entry
      for everything else
- [x] Stock-level labels on search results and request lists (Lots / Some / Few left / Sold out)
- [ ] Open requests feed per store ("3 people want checks at this store")
- [ ] Push notifications via **Firebase Cloud Messaging** (request answered, watched item seen)

## Stage 2 — Owners & community

- [ ] **Owner sign-up path** and **claim a store** (verify via store phone/email, or an
      in-store code), verified badge
- [ ] Owner dashboard: post stock updates marked official, new arrivals, sold out, daily specials,
      hours/closures, store photos
- [ ] Answer shopper requests for their store
- [ ] Add staff to a store (owner invites; staff can post, can't transfer ownership)
- [ ] **Followers**: shoppers follow stores, get pushed owner posts — the "loyal customers" channel
- [ ] Watchlists ("tell me when X is in at any store nearby")
- [ ] Comments, reactions, reputation points for confirmed reports
- [ ] Report content + moderation queue
- [ ] Price history & price-drop alerts (strongest for barcoded chain products)
- [ ] Share links with image previews (for posting into Facebook groups / neighbourhood pages)

## Stage 3 — Grow

- [ ] Android on Play Store ($25 one-time); iOS later ($99/yr) when demand justifies it
- [ ] More cities; more store types
- [ ] Weekly local finds email digest (Resend free tier)
- [ ] Analytics (PostHog free tier)
- [ ] **Owner premium (first revenue):** featured posts, follower insights, simple inventory
      lists, loyalty perks (e.g. digital punch cards, follower-only specials), events
- [ ] Partner shop kit: window sticker / QR code "check our stock on What's In Store"

## Stage 4 — AI integrations

- [ ] On-device shelf-tag OCR (Google ML Kit, free) → autofill name/price
- [ ] **Owner: shelf photo → draft stock list** (vision model; Gemini Flash free tier or Claude
      Haiku) — makes keeping inventory current nearly effortless
- [ ] Product photo → name, category, tags for items without barcodes
- [ ] Natural-language search ("gluten-free bread near Whyte Ave") with pgvector embeddings
- [ ] Auto-moderation, duplicate store/product detection and merge suggestions
- [ ] "Ask the app" assistant answered from real reports
- [ ] AI-written weekly digest of local finds and trends

---

## Before going live

- [ ] **Map tiles: switch to Mapbox.** The map uses OpenStreetMap's own tile servers, which are
  fine for testing but not allowed for a released app. Create a free Mapbox account (the free tier
  covers about 200,000 tiles a month, roughly 7,000 to 13,000 map views; check it allows our
  commercial use) and make a public access token limited to tile requests. Build with
  `--dart-define=MAP_TILES_URL=https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=...`
  (see `lib/config/env.dart`). Add "© Mapbox" next to the "OpenStreetMap contributors" credit
  in `lib/widgets/results_map.dart`, as Mapbox's terms require. If map use grows enough to cost
  real money, self-hosting a Canada map with Protomaps on Cloudflare R2 is the cheaper next step
  (about $0 to $5 a month, a day of setup).
- [ ] **Custom email (SMTP) for Supabase Auth.** Supabase's built-in sender only delivers to
  project team members, a couple of emails an hour, and locks the email templates. Connect a
  provider (e.g. Resend's free tier, which needs a domain we own) under Authentication → Emails →
  SMTP Settings. Then install the reset-code email with `bash supabase/push-reset-email.sh` (or
  paste `supabase/templates/recovery.html` into the Reset Password template). Until then,
  "Forgot password?" emails carry only a link, not the 6-digit code the app asks for.

---

## Free-tier budget

| Service | Free limit | Notes |
|---|---|---|
| Supabase | 500MB DB, 1GB storage, 50k MAU | Pauses after 7 days idle — keep-alive ping until there's steady traffic |
| Cloudflare R2 | 10GB, zero egress | Overflow photo storage |
| Cloudflare Pages | Unlimited static | Web/PWA hosting |
| Firebase Cloud Messaging | Free | Push only |
| OpenStreetMap | Free (attribution) | Store data |
| Mapbox | Free tier (~200k tiles/mo), then ~$0.15–0.25 per 1,000 tiles | Map tiles (OSM's own tile servers aren't for app traffic) |
| ML Kit / Gemini free tier | Free | AI features |
| GitHub Actions | Free for public repos | CI |

First likely paid step: Supabase Pro ($25/mo) at thousands of active users.

## Risks

- **Cold start** — an empty app loses to a busy group. Launch with 10–20 friendly local shops
  posting their own stock, plus seeded finds at busy chain stores.
- **Trademarks** — no retailer logos/colours; never imply official affiliation.
- **Moderation load** — reporting tools and trusted moderators from day one.
- **Claim abuse** — someone claiming a store they don't own; verification + owner-dispute flow.
- **Supabase free pausing** — scheduled keep-alive.
