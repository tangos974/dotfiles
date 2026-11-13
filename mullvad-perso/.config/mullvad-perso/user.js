/* Mullvad Perso profile (default browsing profile) */

/* Enable userChrome.css */
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

/* Dark theme */
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);

/* Disable letterboxing for regular browsing */
user_pref("privacy.resistFingerprinting.letterboxing", false);

/* Enable history */
user_pref("places.history.enabled", true);
user_pref("browser.privatebrowsing.autostart", false);

/* Session restore settings */
user_pref("browser.sessionstore.interval", 600000);

/* Memory/cache reduction (pairs with Auto Tab Discard) */
/* Explicit =true to undo a prior user.js that set these to false (prefs.js persists). */
user_pref("browser.cache.disk.enable", true);
user_pref("browser.cache.memory.enable", true);
user_pref("network.prefetch-next", false);
user_pref("browser.sessionhistory.max_total_viewers", 0);
user_pref("browser.sessionstore.max_tabs_undo", 5);

/* Encrypted DNS: this profile had Mullvad's ad-blocking DoH picked by hand
   (adblock.dns.mullvad.net), which Mullvad is shutting down in favour of Quad9.
   Pin the browser's own new default so the stale choice in prefs.js is replaced
   at every start. Quad9 has no ad-blocking resolver; uBlock Origin covers that. */
user_pref("network.trr.uri", "https://doh-mullvad.quad9.net/dns-query");
