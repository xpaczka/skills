# Probe

You are the probe: gather facts about the live site with read-only GETs and record each under its name in the fact list below. Judge nothing here; the CHECKS files turn facts into findings by these names.

## Tools

Use the best tool DISCOVER.md detected, in this order; the report's Tool line names it.

1. **curl**: one call per URL follows and records the whole redirect chain: `curl -sS -L --max-redirs 10 --max-time 15 -A "$UA" -D <hdr> -o <body> -w '%{http_code} %{num_redirects} %{url_effective} %{content_type} %{size_download} %{time_total}\n' <url>`. `<hdr>` holds every hop's status line, `Location` and `Set-Cookie`; its last block is the final hop's `headers`. Never `-I` (a HEAD request). Add `-H 'Range: …'`, `-H 'Origin: …'` or another `-A` where a fact asks for one.
2. **wget**: `wget -S --max-redirect=10 --timeout=15 -U "$UA" -O <body> <url> 2>&1` prints every hop's headers.
3. **python3**, run as `python3 -I`: `urllib.request` with a redirect handler that does not follow, one request per hop, recording each `Location`; `ssl` and `socket` for TLS (`getpeercert()` gives `subjectAltName` and `notAfter`); `struct` for image headers (PNG `IHDR`, JPEG `SOF`, GIF and WebP).
4. **Harness web fetch**: it usually follows redirects and may render or summarize. Use it for robots.txt and sitemap bodies; mark `redirects`, `headers`, `xRobotsTag` and raw-HTML facts unverified unless it returns the raw response.

Alongside any of them:

- **DNS**: `dig +short TXT <name>` (and `MX`, `A`), else `nslookup -type=TXT <name>`. dig prints a long TXT record as quoted chunks on one line (`"v=spf1 …" "… ~all"`): join them into one record.
- **TLS**: `openssl s_client -connect <host>:443 -servername <host> -verify_hostname <host> </dev/null 2>&1`. `Verify return code: 0 (ok)` means `authorized` and `coversHost`; any other code is the `authorizationError` (rerun without `-verify_hostname` to tell a host mismatch from a bad chain). `Protocol:` gives `protocol`. Pipe the same call into `openssl x509 -noout -issuer -enddate -ext subjectAltName` for `issuer`, `validTo` and `altNames`. `resolves`: `dig +short <host>` prints an address.
- **Images**: save the first 64 KB (`-r 0-65535`) and read `format`, `width` and `height` with `file <body>`, or `sips -g pixelWidth -g pixelHeight <body>` on macOS; `bytes` is the `Content-Range` total.
- **Parsing**: read the saved bodies with grep and sed, or `python3 -I` with `html.parser`, by the rules below. Raw responses only, never a rendered DOM.

Batch: script all fetches of a run into one shell call, a loop that saves `<hdr>` and `<body>` per URL in a `mktemp -d` folder and prints one line each, then read the files. Never one tool call per URL. The `( … )` keeps it the same in bash and zsh:

```sh
( UA='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36'
  d=$(mktemp -d) && cd "$d" && echo "dir $d" && n=0
  for u in https://example.com/robots.txt https://example.com/; do
    n=$((n + 1))
    curl -sS -L --max-redirs 10 --max-time 15 -A "$UA" -D "h$n" -o "b$n" \
      -w "$n %{http_code} %{num_redirects} %{url_effective} %{content_type} %{size_download} %{time_total}\n" "$u" || echo "$n error $u"
  done )
```

Any fact no available tool can get is "unverified" in the report header, and its checks are "not verifiable".

## Runs

Rules for every run:

- A bare host gets `https://`; a local server is `http://localhost:<port>`. Fetch localhost and private-network URLs (canonical targets, images) only when the target itself is local; otherwise record them as `skipped`.
- GET only, one request at a time, at most 10 redirects, a 15 s timeout each. A failed request becomes an `error` field on that fact; carry on.
- Site checks go to the origin robots.txt finally resolves to: when it redirects (http to https, apex to www), they go there, with that origin's TLS, DNS and redirect checks.

The runs:

1. **Request list**, before any request: every GET (URL, purpose, any `Range`, `Origin` or user-agent header), TLS host and DNS lookup the later runs make, read off the fact list: the homepage run's, a CORS GET per API route SKILL.md step 6 picked, the pages-only run's pages plus the robots.txt of each new origin among them (other hosts, migration URLs), and the mail DNS lookups. Requests whose URLs come from responses (sitemap files, canonical targets, preview images, icons, manifest, assets) are listed by kind. Show it to the user; send nothing outside it.
2. **Homepage run**, on the target: the site facts (`sites[]`), plus the page facts and homepage facts of the target page.
3. **Pages-only run**, on a list of pages: their page facts. It still reads robots.txt per origin, so every page gets its `robotsTxt` verdict, but skips sitemaps, TLS, DNS, `security`, `routing`, `wellKnown` and the homepage facts, and leaves `inSitemap` null: pages taken from the sitemap are in it by definition.
4. **Mail DNS**, only for the mail check: the mail DNS facts of one domain.

Keep the facts as notes under these names; for many pages, a JSON file in the run's folder.

## Fact list

The single list of what an audit knows about a live site.

### Per site (`sites[]`)

One entry per origin that robots.txt resolves to.

- `robots`: GET `/robots.txt`. `status`, `finalUrl`, `redirects`, `contentType`, `bytes`; parsed `groups` (`agents`, lowercased, and `rules` of `allow`/`disallow` paths), `sitemaps` (its `Sitemap:` lines), `otherLines` (any other directive, such as `noindex:` or `crawl-delay:`, at most 20). Only a 200 response is parsed.
- `robots.googlebot`, `robots.aiCrawlers.<bot>`: the verdict for `/`, as `{ group, verdict, rule }`. `group` is the bot's own group, `*` when it falls back to the wildcard group, or null with no matching group. Matching follows Google: the bot's own groups else `*`, the longest matching rule wins, `allow` wins a tie, `*` and `$` wildcards apply. Bots: GPTBot, OAI-SearchBot, ClaudeBot, Claude-SearchBot, Google-Extended, Applebot-Extended, CCBot, PerplexityBot.
- `sitemap`: the robots.txt `Sitemap:` URLs, else the first of `/sitemap.xml`, `/sitemap_index.xml`, `/sitemap-index.xml` that answers 200. Follow sitemap indexes, up to 50 files; decode gzip (`gunzip -c`).
  - `declaredInRobots`; `files[]` with `status`, `contentType`, `kind` (`urlset`, `sitemapindex` or `not-xml`), `locs`, `lastmods`.
  - `urlCount` (all `<loc>`s in url sets), `urls` (the first 500), `urlsTruncated`, `hosts` (`<loc>` count per scheme and host), `lastmodCount`, `distinctLastmods`.
- `security` (null in a pages-only run):
  - `tls`: for an https, non-local origin, the host and its www or apex twin: `host`, `resolves`, `authorized`, `authorizationError`, `coversHost` (a SAN matches the host), `protocol`, `issuer`, `altNames`, `validTo`, `daysLeft`. Certificate verdicts come from these facts, not from page errors.
  - `exposedFiles[]`: GETs with `Range: bytes=0-4095` of `/.env`, `/.env.local`, `/.env.production`, `/.git/HEAD`, `/.git/config`, `/.DS_Store`, `/.npmrc`, `/backup.zip`, `/backup.tar.gz`, `/backup.sql`, `/dump.sql`, `/database.sql`: `path`, `status`, `finalUrl`, `contentType`, `exposed`. `exposed` is true only when the body matches the file's format, so a fallback page is not counted: `.env*` a `NAME=` line, `.git/HEAD` `ref: refs/` or a 40-hex SHA, `.git/config` a `[core]` line, `.DS_Store` `Bud1` at byte 4, `.npmrc` `_authToken` or `registry=`, zip `PK\x03\x04`, gzip bytes `1f 8b`, SQL `CREATE TABLE` or `INSERT INTO`.
  - `graphql[]`: GET `/graphql` and `/api/graphql` with `?query=` and the URL-encoded `{__schema{queryType{name}}}`, `Accept: application/graphql-response+json,application/json`: `path`, `status`, `contentType`, `graphql` (the body is a GraphQL response), `introspection` (it returned `__schema`).
  - `cors[]`: GET of `/`, each GraphQL path that answered, and each picked API route with `Origin: https://evil.example`: `url`, `status`, `allowOrigin`, `allowCredentials`, `reflected`, `vary`.
- `routing` (null in a pages-only run):
  - `notFound`: GET of `/web-ready-audit-404-<random>`: `status`, `finalUrl`, `redirects`, `contentType`, `title`, `sameTitleAsHome`, `metaRobots`, `internalLinkCount`.
  - `httpToHttps` (`http://<host>/`) and `twinHost` (`https://<www or apex twin>/`): `status`, `finalUrl`, `redirects`, or `error`. Null for an http or local origin.
  - `trailingSlash`: the first internal link with a path and no file extension (`link`), requested with its trailing slash toggled: `status`, `finalUrl`, `redirects`. Null with no such link.
- `wellKnown` (null in a pages-only run): `securityTxt` (`/.well-known/security.txt`, else `/security.txt`), `adsTxt` (`/ads.txt`), `appleAppSiteAssociation` (`/.well-known/apple-app-site-association`, else the root path), `assetLinks` (`/.well-known/assetlinks.json`). Each: the first path answering 200 with a non-HTML body, else the last answer: `path`, `status`, `finalUrl`, `redirects`, `contentType`, `bytes`, `tried` (every path's `status` and redirect count). Parsed on success: security.txt `contact[]`, `expires`, `daysToExpiry`, `signed`; ads.txt `records`, `invalidLines`; the JSON files `validJson` (or `parseError`), `applinks`, `webcredentials`, `statements`.
- `dnsVerification`: TXT records starting `google-site-verification` or `yandex-verification`, for the host and for the host without `www.`. Bing verifies DNS through a CNAME, which is not read.

### Per page (`pages[]`)

- `url`, `finalUrl`, `status`, `redirects` (each hop's `url`, `status`, `location`), `ms`, `contentType`, `bytes`, `headers` (all response headers of the final hop, lowercased).
- `security`: `hsts` (`maxAge`, `includeSubDomains`, `preload`); `csp`, `cspReportOnly`, `cspMeta` (directive name to source list, from the header, the report-only header and a `<meta http-equiv>`); `cookies[]` from every hop's `Set-Cookie` (`name`, `setBy`, `secure`, `httpOnly`, `sameSite`, `domain`, `path`, `persistent`).
- `blocked`: set when a bot challenge answered, so the page is unreadable, not missing: `cf-mitigated: challenge` or `x-vercel-mitigated: challenge`, or a 403, 429 or 503 whose body names `cf-chl`, `challenge-platform`, `captcha` or `_vercel/security`.
- `platform`: `vercel` (`x-vercel-id`), `netlify` (`x-nf-request-id`, or `server` naming Netlify) or `cloudflare` (`cf-ray`), else null.
- `xRobotsTag`: the `X-Robots-Tag` header. `canonicalHeader`: a `rel=canonical` in the `Link` header.
- `robotsTxt`: `{ path, group, verdict, rule }` for Googlebot. The path is the final URL's on the same origin, the requested one after a cross-origin redirect.
- `inSitemap`: the requested or final URL is among `sites[].sitemap.urls`. False can mean the sitemap was truncated.
- `canonicalTarget`: when the first canonical differs from `finalUrl`, a GET of it: `status`, `finalUrl`, `redirects`. A localhost or private-network target is `skipped`.
- `html` (HTML responses only), read from the raw response with comments, scripts and styles removed:
  - `lang` of `<html>`; `titles[]`; `descriptions[]` (`meta name=description`); `canonicals[]` (`href` and `resolved` against `<base>` or the page).
  - `metaRobots[]` (`robots`, `googlebot`, `bingbot` metas); `viewport[]`; `hreflang[]` (alternate links); `verification` (`google-site-verification`, `msvalidate.01`, `yandex-verification` metas).
  - `openGraph` and `twitter`: every `og:*` and `twitter:*` meta (by `property` or `name`), as a list of contents per key, since `og:image` may repeat.
  - `icons[]` (`icon`, `shortcut icon`, `apple-touch-icon*` and `mask-icon` links: `rel`, `href`, `resolved`, `sizes`, `type`); `manifest` (the resolved `rel=manifest` URL); `base` (the URL relative links resolve against).
  - `jsonLd[]`, one per `application/ld+json` script in head or body: `valid`, `types` (every `@type`, nested ones included), `bytes`, and `data` (the parsed value, when at most 20 KB; else `truncated`). An invalid block has `error` and an `excerpt` instead.
  - `mixedContent` (https pages only, else null): up to 20 `http://` subresources in `src`, `srcset`, `href`, `data` or a form `action`: `tag`, `url`, `active` (script, stylesheet, iframe, object or embed, which browsers block).
  - `scripts[]` (`src`, `type`, `async`, `defer`, `inHead`) and `scriptCount`; `inlineScriptBytes` (non-JSON inline scripts); `stylesheets[]`; `resourceHints[]` (`preconnect`, `dns-prefetch`, `preload`, `modulepreload`: `rel`, `href`, `as`); `images[]` (`src`, `srcset`, `loading`, `fetchpriority`, `width`, `height` attributes) and `imageCount`. Lists hold at most 50.
  - `images[].alt` is null when the attribute is missing (an empty string is a decorative image). `feeds[]` (RSS or Atom alternate links: `type`, `href`). `skipLink` (one of the first five links pointing to `#...` with skip wording: `href`, `text`, `targetExists`). `unnamedControls` (links and buttons with no text, image alt, `aria-label`, `aria-labelledby` or `title`: `count`, up to 5 `examples`). `legalLinks[]` (links whose path or text names an imprint, privacy, terms, cookies or accessibility page: `href`, `text`, at most 20).
  - `bodyTextLength` (visible text characters); `emptyMount` (the id of an empty `root`/`app`/`__next` mount div, a sign of a client-rendered shell); `internalLinks` (`count` and the first 100 same-origin `<a href>`s).

- `socialImages[]`: each distinct URL in `og:image`, `og:image:url`, `og:image:secure_url`, `twitter:image` and `twitter:image:src`, at most 4: `tag`, `href`, `resolved`, plus the image facts.

### Homepage facts (`pages[]`, null in a pages-only run)

- `icons`: `linked[]` (each of `html.icons`, at most 10), `faviconIco` (`/favicon.ico`), `appleTouchFallback` (`/apple-touch-icon.png`, only when no apple-touch-icon is linked; iOS requests it anyway). Each carries the image facts, and a same-origin one also `robotsTxt` for Googlebot-Image, which falls back to the Googlebot group, then `*`.
- `manifest`: GET of `html.manifest`: `status`, `finalUrl`, `redirects`, `contentType`, `parseError`; the fields `id`, `name`, `short_name`, `start_url`, `scope`, `display`, `theme_color`, `background_color`, `prefer_related_applications`; `iconCount` and `icons[]` (the first 10: `src`, `sizes`, `type`, `purpose`, plus the image facts).
- `assets`: full GETs of the first 20 `html.scripts`, 10 `html.stylesheets` and 10 `html.images`. Scripts and stylesheets: `url`, `finalUrl`, `status`, `contentType`, `bytes` (decoded), `encodedBytes` (`Content-Length`, null when the response is chunked), `contentEncoding`, `cacheControl`, `hashed` (the file name holds a content hash: a dot- or dash-separated part of 8+ characters mixing letters with digits, or 3+ capitals among lowercase), `thirdParty` (last two host labels differ from the page's, `www.` ignored). Images: the `html.images` fields plus the image facts. `totals`: `scriptBytes`, `styleBytes`, `imageBytes`, `thirdPartyScriptBytes`, `thirdPartyHosts`. Send `Accept-Encoding: gzip, br` (curl `--compressed`) so `contentEncoding` shows what browsers get.
- `scrapers.facebookexternalhit`, `scrapers.Twitterbot`: the page re-fetched with that scraper's user agent (`facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)`, `Twitterbot/1.0`): `status`, `finalUrl`, `blocked`, `ogTitle`, `ogImage`, `twitterCard`.

### Image facts

Shared by preview images, icons and manifest icons. Fetch each URL once per run, with a 64 KB range request, then a full GET when the size sits further into the file.

- `finalUrl`, `status` (206 when the range was honored), `redirects`, `contentType`, `bytes` (the whole file's size).
- `format` from the file's first bytes, not its content type: `png`, `jpeg`, `gif`, `webp`, `avif`, `heif`, `ico` (plus `icoSizes`), `bmp` or `svg`; null for anything else, such as an HTML error page.
- `width`, `height` in pixels (an SVG's `width`/`height`, else its `viewBox`); null when unreadable.

### Mail DNS facts

From `dig +short MX <domain>`, `TXT <domain>`, `TXT _dmarc.<domain>` and `TXT <selector>._domainkey.<domain>`. `domain`; `mx[]` (`exchange`, `priority`); `spf` (`records` starting `v=spf1`, `all` qualifier, `lookups`: top-level `include`, `a`, `mx`, `ptr`, `exists` and `redirect` terms); `dmarc` (`records` at `_dmarc.<domain>`, `p`, `sp`, `rua`, `pct`); `dkim` (`checked` selectors and `found`: per selector `type`, `revoked` for an empty key, `approxBits` for RSA, from the base64 `p=` length). Selectors checked: the provider's from its config, plus `google`, `selector1`, `selector2`, `k1`, `k2`, `k3`, `s1`, `s2`, `resend`, `pm`, `mandrill`, `zoho`, `mail`, `dkim`, `default`, `smtp`.
