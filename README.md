# laukpauk-seller

Seller dashboard for [laukpauk](https://github.com/roysitumorang/laukpauk): a single page app in plain HTML and JavaScript, with Bootstrap 5.3.9, Font Awesome Free 7.3.1 and the Firebase JS SDK 13.4.0 kept in `vendor/`, so it runs without internet access (push notifications still need it). There is no build step and no dependency to install.

## What sellers can do

- **Transaksi**: list orders by status, search by code, filter by date, and open an order to
  - process a paid order, lowering item quantities with a revision note (the refund is worked out by the backend),
  - ship a processed order with the actual delivery cost,
  - complete a shipped order,
  - approve a buyer's cancellation request.
- **Katalog**:
  - **Produk**: add, edit and delete products (with photo, category, ready stock and pinned), and their variants (stock unit, weight, base and selling price, fixed or percentage discount).
  - **Kategori**: add, edit, search and delete product categories, with photo.
  - **Resep**: recipes with photo and Instagram/Facebook links; each recipe's ingredients (product, unit, quantity, note) and steps.
- **Promosi**:
  - **Banner**: banners for the buyer app's home page, with photo; show or hide each one.
  - **Voucher**: codes for a discount on shopping or delivery cost, by buyer group, minimum purchase, quota per buyer, dates and daily hours, with an optional photo.
  - **Promo**: promotion codes with a shopping discount, quota per buyer and dates.
  - **Poin didapat** / **Poin dipakai**: points a buyer earns, and may spend, for a range of shopping totals.
  - **Riwayat poin**: the points buyers have received (read-only).
  - **Notifikasi**: push notifications to a buyer, written as a draft (with an optional photo) and sent when ready; sent ones can't be changed.
- **Jadwal Kirim**: delivery plans: the order hours per weekday group, and when those orders can be delivered (same day, next day, the day after) at what interval.
- **Pengguna**: buyers and sellers. Any seller can deactivate (with a reason) and reactivate buyers; owners also add sellers, edit them (including owner or staff level), set their passwords and deactivate them. Deactivating ends the account's sessions at once.
- **Pengaturan**: shop, delivery, payment and cancellation, voucher and referral point settings.

## Configuration

Copy `config.js.example` to `config.js` (it is not committed) and edit it:

```js
window.APP_CONFIG = Object.freeze({
  apiBaseUrl: 'https://api.example.com', // laukpauk backend, no trailing slash
});
```

If the app is served from a different origin than the backend, the backend must allow it through CORS. `index.html` carries a Content Security Policy; widen `connect-src` and `img-src` there if you lock them down to your own hosts.

## Push notifications

After sign-in the app asks for notification permission, registers `firebase-messaging-sw.js` and registers the browser with Firebase Cloud Messaging by its Firebase Installation ID (FID). The FID (from `getId()` and again from `onRegistered`) is sent to `POST /v1/seller/notification_targets` as `{"fid": "…"}` on every sign-in, so the browser follows whichever seller is signed in. Signing out removes it with `DELETE /v1/seller/notification_targets/:fid`, then deletes the JWT with `DELETE /v1/seller/users/sign_out`. A notification that arrives while the app is open shows as a toast; otherwise the service worker shows it.

The Firebase web config and the VAPID key live in `config.js` (`firebase`, `vapidKey`); leave `firebase` out to turn push off. Push needs HTTPS (or `localhost`), and browsers don't support it in private windows. Safari only shows the permission prompt after a click, so there it may never appear.

## Running locally

With Go and `minify` installed, `make run` minifies the app into `dist/`, builds the small server in `main.go` (standard library only), stops the one already running and starts the new one in the background serving `dist/`, where it keeps running after you log out:

```sh
cp .env.sample .env                        # once: PORT=3001
make run                                   # 127.0.0.1:$PORT from .env, serving the minified dist/
make run PORT=8080                         # another port, this time only
make run DIR=.                             # the unminified sources, for debugging
make stop
```

Output goes to `server.log`. The server only serves the app's own files (`index.html`, `config.js`, `firebase-messaging-sw.js`, `css/`, `js/`, `vendor/`), so the repo folder can be served as it is. It sets cache headers: the service worker is never cached, `vendor/` for 30 days, everything else is revalidated so a deploy shows at once. Any other static file server works too, e.g. `python3 -m http.server 8080`.

Then open http://localhost:3001 (or through nginx) and sign in with a seller account.

## How it works

- Sign-in posts to `POST /v1/seller/users/sign_in` (the password is sent base64-encoded, as the backend expects). The returned JWT is kept in `localStorage` until it expires and is sent as `Authorization: Bearer …`. Any 401 signs the seller out and returns to the sign-in page.
- Pages are hash routes (`#/transactions`, `#/products/:id`, …), so any static host works without rewrite rules.
- Lists use the backend's pagination; the app numbers pages from 1, the API from 0.
- Requests are JSON.
- Photos (products, categories, recipes, banners, vouchers, notifications, sellers) are uploaded first with `POST /v1/seller/photos/<table>` (raw image body); the record is then saved with the returned filename, its current photo, or the setting's `*_default_photo` when it has none (notifications may have none).

## Layout

```
index.html          page shell, navbar, CSP
config.js.example   deployment settings template (copy to config.js)
css/app.css         small additions to Bootstrap
vendor/             Bootstrap (CSS, JS bundle), Font Awesome (CSS, web fonts) and Firebase (app, installations, messaging), minified, with their licenses
firebase-messaging-sw.js  service worker that shows push notifications while the app is closed
js/app.js           routes and start-up
js/push.js          Firebase Cloud Messaging registration
js/api.js           fetch wrapper for the backend's response envelope
js/auth.js          session storage
js/router.js        hash router
js/ui.js            escaping templates, modals, toasts, pagination
js/format.js        rupiah, dates and durations
js/pages/*.js       one module per page; crud.js is the shared list-and-form page for the simpler ones
```
