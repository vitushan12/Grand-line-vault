# Grand Line Vault — v0.1

An unofficial, local-first One Piece TCG collection app. Mobile-first web interface inspired by the workflows described in the Reddit scanner post and OPlayTCG, not a copy of their code or artwork.

## Run the app

1. Extract this ZIP on a computer with Python 3 installed.
2. In Terminal (macOS) or Command Prompt (Windows), change into the extracted `grand-line-vault` folder.
3. Run `python3 server.py` (Mac/Linux) or `py server.py` (Windows).
4. Open http://localhost:8765 in the browser. Do not double-click index.html: browser security restrictions can block modules and camera access.
5. Click **Sync catalogue**. The four feeds are fetched sequentially and cached locally. A failed feed is reported; existing records are preserved. If the upstream is unavailable, import JSON or enter a printing manually.
6. For iPhone use, deploy the static frontend files to an HTTPS origin (e.g., a private development preview or GitHub Pages if publishing the code is acceptable), open in Safari and use Share → Add to Home Screen. GitHub Pages cannot run `server.py`, so browser CORS must work or a separately deployed backend proxy is necessary. The included server is a local development server bound to loopback only, not a production server.

## Three IndexedDB databases (per browser origin/device)

- `grand-line-vault-catalogue`: `printings`, `meta`; one row per printing, searchable attributes, source and quote date.
- `grand-line-vault-recognition`: `references`, `scans`; card numbers, printing IDs, artwork URLs, scan status and confirmed printing. No photo is stored by default.
- `grand-line-vault-binder`: `entries`, `prices`, `decks`, `settings`; quantity, named binder, condition, purchase cost in CAD, snapshots of USD market prices, deck and FX settings.

The browser can clear this data; export a full JSON backup periodically. A restore merges by ID, not a destructive replacement. No cloud account, shared database or cross-device synchronization is included. Use a separate profile for a separate binder collection.

## Scan workflow

Start camera, align one card, use supported hardware zoom, capture, and let Tesseract.js OCR read the printed card number; you can also upload a photo or enter the number. OCR requires internet to download the worker/model initially. The app searches local printing data and, on a missing set/starter card, tries a specific upstream endpoint. It displays candidate artwork and asks the collector to confirm the exact printing. For missing cards it links to Bandai and TCGplayer searches and offers manual entry. It does not perform image-embedding matching, background scanning or automatic visual variant classification. Photos stay in the browser; external CDN downloads the OCR code/model. Test using actual physical cards on the target phone.

## Catalogue and pricing

The public GET endpoints documented at https://www.optcgapi.com/documentation are `allSetCards`, `allSTCards`, `allPromoCards` and `allDonCards`. English coverage may lag current releases; the API home page currently describes OP01–OP15 coverage. Promo images may be missing. Actual availability, CORS and response schema need live-device verification. The adapter is built against documented fields (`card_set_id`, `card_image_id`, `card_image`, `card_name`, `card_color`, `card_type`, `market_price`, etc.). Provider coverage and identifiers vary: check alternate printings before using any valuation. No live data is bundled. Never assume an absent price is $0. USD market estimates are not condition-adjusted or guaranteed sale prices. Enter a current USD/CAD rate manually to see estimated CAD value; purchase costs are always CAD. Gain/loss uses only entries with both a purchase price and market price. Price snapshots are captured when sync/import is run; there is no background refresh.

Import a JSON array containing the API fields or normalized records like this synthetic example (not an actual quote):

```json
[{"id":"example-print-1","code":"OP00-001","name":"Example card","variant":"Base","language":"EN","set":"OP-00","color":"Red","type":"Character","rarity":"C","price":null,"source":"Manual entry"}]
```

Use consistent unique IDs for the same printing; never use the card number alone as a unique key across variants. Use official Bandai list https://en.onepiece-cardgame.com/cardlist/ to verify card attributes. For international coverage, add a licensed/authorized data provider and language-aware identifiers. Do not mirror the reference websites or bypass restrictions. Request permission for large-scale scraping or commercial use where necessary. Data and artwork remain the property of their respective owners.

## Deck workspace

One locally saved deck; add cards via library, adjust copy counts, export a plain text list. Basic leader count, main deck size, colour and four-copy checks only. Official banlists, rotation, card-specific exceptions and simulator gameplay are not implemented.

## Tests

`npm test` (Node 18+; no packages required) runs core parsing, printing identity, and valuation tests. `node --check app.js` checks the frontend syntax. `python3 -m py_compile server.py` checks the server. Browser end-to-end, API network and actual camera/OCR testing are still required.

## Next milestones

1. Deploy an HTTPS test environment with a server-side cache and daily ingestion; verify actual API payloads, completeness and price freshness.
2. Add a permitted second data provider, canonical product/printing mapping, English/Japanese and other languages; track set coverage and conflicts.
3. Add perspective correction, glare checks, image embeddings and confidence-based candidate matching; verify variant accuracy on physical cards.
4. Add managed database/account authentication and backups for cross-device collections. Add pricing currency API, market source comparisons, price history graphs, and alerts.
5. Add rule-aware deck builder and a separately designed deterministic gameplay engine, matchmaking and tests if desired.

References: https://www.reddit.com/r/OnePieceTCG/s/iEU8ZEoUxz · https://oplaytcg.com/play · https://www.optcgapi.com/documentation

## v0.2 cloud preview — setup pending

See [cloud setup](docs/cloud-setup.md). Local guest storage is unchanged. Cloud accounts are only enabled after a Supabase project is provisioned, schema applied, email redirects configured and public configuration filled. Cloud binder edits are saved directly to the account; local migration is explicit, not automatic or two-way synchronization. User-submitted market prices and artwork are not promoted to the community catalogue. Admin access is checked by PostgreSQL, not by browser settings. Do not invite users before two-account privacy tests, moderation tests, a published privacy notice, and account deletion/support procedures are in place.
