import {
  imageCache,
  staticResourceCache,
  offlineFallback
} from "workbox-recipes";
import { registerRoute } from "workbox-routing";
import { NetworkFirst, NetworkOnly } from "workbox-strategies";
import { CacheableResponsePlugin } from "workbox-cacheable-response";
import { ExpirationPlugin } from "workbox-expiration";

// Override of the Decidim service worker: it does not cache the pages with personal data
// and it removes the cached pages when a session starts or ends.

const pagesCache = "pages";

const privatePaths = [
  "admin",
  "users",
  "account",
  "conversations",
  "notifications",
  "notifications_settings",
  "profiles",
  "download_your_data",
  "authorizations",
  "private_downloads",
  "change_password",
  "solid_queue"
];

// Requests that can start or end a session: the forms and links under /users and /account (sign in, sign out, passwords,
// invitations, account deletion...) and the GET requests that sign in from an external provider or a confirmation email
const changesSession = ({ method, url }) => {
  const { pathname } = new URL(url);
  return (method !== "GET" && (/\/(users|account)(\/|$)/).test(pathname)) ||
    (/\/users\/(auth|confirmation)(\/|$)/).test(pathname);
};

// https://developers.google.com/web/tools/workbox/guides/troubleshoot-and-debug#debugging_workbox
self.__WB_DISABLE_DEV_LOGS = true;

/**
 * This is a workaround to bypass a webpack compilation error
 *
 * The InjectManifest function requires the __WB_MANIFEST somewhere in this file,
 * however, we cannot add precacheAndRoute as the issue suggests,
 * as the other workbox-recipes will not work properly
 *
 * See more: https://github.com/GoogleChrome/workbox/issues/2519#issuecomment-634164566
 */
// eslint-disable-next-line no-unused-vars
const dummy = self.__WB_MANIFEST;

self.addEventListener("push", (event) => {
  const { title, ...opts } = event.data.json();
  event.waitUntil(self.registration.showNotification(title, { ...opts }));
});

// Event handler for click on the notification event
self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  // Get all the Window clients
  event.waitUntil(
    self.clients.matchAll({ type: "window" }).then((clientsArr) => {
      const windowToFocus = clientsArr.find(
        (windowClient) => windowClient.url === event.notification.data.url
      );
      if (windowToFocus) {
        // If a Window tab matching the targeted URL already exists, focus that
        windowToFocus.focus();
      } else {
        // Otherwise, open a new tab to the applicable URL and focus it
        self.clients.
          openWindow(event.notification.data.url).
          then((windowClient) => windowClient && windowClient.focus());
      }
    })
  );
});

// The pages cached by a previous version of the service worker can contain personal data
self.addEventListener("activate", (event) => {
  event.waitUntil(caches.delete(pagesCache));
});

self.addEventListener("fetch", (event) => {
  if (changesSession(event.request)) {
    event.waitUntil(caches.delete(pagesCache));
  }
});

// Decidim sends "no-store" in all the pages rendered for a signed in participant. The pages cached before signing in
// are removed, otherwise they are shown to the participant when the server does not answer
const skipNoStorePlugin = {
  cacheWillUpdate: async ({ response }) => {
    if (response.headers.get("Cache-Control")?.includes("no-store")) {
      await caches.delete(pagesCache);
      return null;
    }
    return response;
  }
};

// avoid caching the paths with personal data
registerRoute(
  ({ url }) =>
    privatePaths.some((pathSegment) => url.pathname.split("/").includes(pathSegment)),
  new NetworkOnly()
);

// https://developers.google.com/web/tools/workbox/modules/workbox-recipes#pattern_3
registerRoute(
  // the files opened in the browser (/rails/active_storage) are not cached
  ({ request, url }) => request.mode === "navigate" && !url.pathname.startsWith("/rails/"),
  new NetworkFirst({
    networkTimeoutSeconds: 3,
    cacheName: pagesCache,
    plugins: [
      skipNoStorePlugin,
      new CacheableResponsePlugin({
        statuses: [0, 200]
      }),
      new ExpirationPlugin({
        maxAgeSeconds: 60 * 60
      })
    ]
  })
);

// common recipes
staticResourceCache();

imageCache();

// Without cookies, so the cached page does not include the header of the signed in participant
offlineFallback({ pageFallback: new Request("/offline", { credentials: "omit" }) });
