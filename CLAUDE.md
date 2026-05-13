# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Root Repository

`C:\Tomas\Public\the-gamma\` is a git repository that tracks only this `CLAUDE.md` and `.gitignore`.
All subdirectories are excluded from this repo — each active project has its own git repository.
This top-level repo exists purely to hold this orientation document.

## What This Is

This folder contains sub-projects that together form **The Gamma** data visualization platform.
**Migration is complete (Feb 2026):** all active services have been consolidated into `thegamma-unified/`,
a single .NET 9 / Giraffe application deployed on Hostim. The legacy subdirectories are kept for
reference but are no longer deployed.

### Active Projects

| Project | URL | Tech | Role |
|---------|-----|------|------|
| `thegamma-unified/` | gallery.thegamma.net, services.thegamma.net, rio2016.thegamma.net | F# / Giraffe / .NET 9 | **The active project.** Consolidates all 6 legacy F# services into one app. See its own CLAUDE.md for full details. |
| `the-gamma.github.io/` | thegamma.net | Jekyll / GitHub Pages | Static documentation and project homepage. Deployed automatically on push to master. |
| `turing-web/` | turing.thegamma.net | Static / GitHub Pages | Demo/report platform. Migrated to GitHub Pages (Feb 2026); served from the-gamma.github.io repo. |
| `thegamma-script/` | — | F# / Fable / Rollup | The Gamma JS client library. Implements the REST type provider protocol (member navigation, pivot DSL, data retrieval). |

### thegamma-script: JS Client Library

`thegamma-script/` is F# compiled to JavaScript via **Fable**, bundled with Rollup + Babel.
It implements The Gamma type provider system — code completion, member navigation, and data retrieval in the browser.

**Key source files:**

| File | Purpose |
|------|---------|
| `src/thegamma/providers/rest.fs` | Core REST type provider — `Member` JSON parsing, URL building, trace accumulation |
| `src/libraries/common.fs` | HTTP layer — XHR-based `Http.Request(meth, url, ?data, ?cookies)` |
| `src/thegamma/codegen/runtime.fs` | Data retrieval — `RuntimeContext` (POST /data) and `PivotContext` (GET with DSL URL) |
| `src/thegamma/providers/pivot.fs` | Pivot transform DSL — `Transform.toUrl` compiles operations into URL query strings |

**REST type provider protocol** — each navigation step returns a JSON array of `Member` objects:
- `name` — display name
- `returns.kind` — `"nested"` (follow endpoint for more members), `"primitive"` (POST trace to get data), `"provider"` (instantiate new provider)
- `returns.endpoint` — URL to call next
- `trace` — `["key=value", ...]` strings accumulated through navigation; sent as `X-Cookie` header on GET, or as POST body for data

**Pivot protocol** (used by `/services/pdata/olympics` and CSV-based providers) — separate from REST:
- Operations compiled into `$`-separated URL query string by `Transform.toUrl`
- Example: `groupby(Athlete,key,sum Gold)$sort(Gold desc)$take(10)$series(Athlete,Gold)`
- Key ops: `groupby`, `sort`, `take`, `skip`, `filter`, `series`

**Build:**
```bash
cd thegamma-script
npm install
npm run build    # Rollup + Babel -> dist/
```

### Legacy Subdirectories (archived, not deployed)

| Project | Original URL | Tech | Notes |
|---------|-------------|------|-------|
| `gallery-csv-service/` | gallery-csv-service.azurewebsites.net | F# / Suave / .NET 4.6 | Ported into thegamma-unified/CsvService |
| `gallery-snippet-service/` | thegamma-snippets.azurewebsites.net | F# / Suave / .NET 4.5.2 | Ported into thegamma-unified/SnippetService |
| `gallery-web/` | gallery.thegamma.net | F# / Suave / .NET 4.5.2 | Ported into thegamma-unified/Gallery |
| `govuk-expenditure-service/` | govuk-expenditure.azurewebsites.net | F# / Suave / .NET 4.x | Ported into thegamma-unified/Expenditure |
| `govuk-service/` | (Azure Web App) | F# / Suave / .NET 4.x | Dropped — SQL Server backend, not currently used |
| `thegamma-logging/` | thegamma-logs.azurewebsites.net | F# / Suave / .NET 4.x | Ported into thegamma-unified/Logging |
| `thegamma-services/` | thegamma-services.azurewebsites.net | F# / Suave / .NET 4.x | Ported into thegamma-unified/Services |
| `thegamma-olympics-web/` | rio2016.thegamma.net | F# / Suave / .NET 4.x | Ported into thegamma-unified/Olympics |
| `drwho-workyard/` | — | Cypher / scratch | Scratch directory used to develop the DrWho service; data copied to thegamma-unified |
| `graph-service/` | — | Node.js / Neo4j | Original DrWho graph service; replaced by thegamma-unified/Services/DrWho |

## Architecture & Data Flow

```
thegamma-services ←─── gallery-web (worldbank provider)
  (worldbank,           ↑
   olympics,        gallery-csv-service ←── gallery-web (CSV data)
   pivot proxy,         ↑                        |
   smlouvy)             |                        ↓
       ↑           turing-web          gallery-snippet-service
       |                                   (snippet CRUD)
  govuk-expenditure-service
  govuk-service (SQL)                  thegamma-logging
                                       (receives POST /log/{name})
```

All F# services follow the same patterns:
- `#if INTERACTIVE` / `#else` dual-mode source: `.fsx` scripts for dev (FSI hot-reload via `debug.fsx`), compiled modules for production
- Paket for dependencies, FAKE for build automation
- Azure deployment via HttpPlatformHandler with versioned subdirectories in wwwroot

## Build & Run Commands

All F# services use the same Paket/FAKE pattern:
```bash
cd <project>
build.cmd              # Restore packages (Paket) + build via FAKE, then run locally
build.cmd build        # Build only
build.cmd deploy       # Build + deploy to Azure wwwroot
```

Local dev ports:
- `gallery-csv-service`: 8897
- `gallery-snippet-service`: 8897
- `gallery-web`: 8879
- `govuk-expenditure-service`: 10039
- `govuk-service`: 10039
- `thegamma-logging`: 8898
- `thegamma-services`: 10042

### turing-web (Node.js)
```bash
cd turing-web
npm install && npm start    # Express on :8083, opens browser
```

### the-gamma.github.io (Jekyll)
```bash
cd the-gamma.github.io
bundle exec jekyll serve    # Local dev server
```
Deployed automatically by GitHub Pages on push to master.

## Key Source Files

### gallery-csv-service
- `src/app.fsx` — Main Suave routes and server setup
- `src/pivot.fs` — CSV transformation/query engine (groupby, filter, sort, aggregations via URL params)
- `src/storage.fs` — Azure Blob Storage client, MailboxProcessor agents for uploads and cache
- `src/data.fs` — Data provider endpoints (load CSV from URL, web scraping)
- `src/listing.fs` — Browse uploads by date/tag
- `src/common/serializer.fs` — JSON metadata serialization for pivot API
- `src/common/webscrape.fs` — HTML scraping to CSV

### gallery-snippet-service
- `src/app.fsx` — Entire service in one file: Suave routes, MailboxProcessor agent, Azure Blob Storage read/write, JSON serialization. Stores all snippets for a source as a single `snippets.json` blob.

### gallery-web
- `src/app.fsx` — All server logic: routes, snippet agent, CSV upload proxy, create wizard, DotLiquid rendering
- `src/config.fs` — Local secrets (gitignored)
- `templates/` — DotLiquid HTML templates (home, snippet, embed, create-step1..4, error, 404)
- `web/` — Static assets (CSS, JS, favicon)

### govuk-expenditure-service
- `src/servers/expenditure.fsx` — Main service: UK Government expenditure data browsable by service/year/account/terms. Loads CSV data from `data/` directory at startup via `LoadData.fs`.
- `src/common/LoadData.fs` — Reads CSV files (Table4-2, Table5-2, etc.) into dictionaries of services, years, accounts, terms, and data points.
- `src/common/serializer.fs` — Shared type provider protocol serializer (Member/Property/Nested/Primitive types).
- `data/` — CSV files with UK Government expenditure data (headers, service hierarchies, yearly spending).

### govuk-service
- `src/servers/airquality.fsx` — DEFRA air quality data: stations, pollutants, monthly/daily/yearly measurements.
- `src/servers/traffic.fsx` — GB road traffic counts: regions, roads, locations, cyclist/motor vehicle data. Uses Deedle for time-series processing.
- `src/common/storage.fs` — SQL Server client with parameterized query builder (SqlExpression ADT for WHERE clauses).
- `src/common/facets.fs` — Generic faceted browsing framework: composes filter/choice facets into a Suave app.

### thegamma-logging
- `src/app.fsx` — Entire service: receives `POST /log/{name}` with text body, writes to Azure Blob Storage append blobs. One blob per container per service restart. MailboxProcessor dispatches writes by container name.

### thegamma-services
- `src/release.fs` — Entry point that mounts sub-services at `/{name}/*` paths: adventure, minimal, olympics, smlouvy, pivot, worldbank, pdata.
- `src/worldbank/server.fsx` — World Bank data provider: countries, years, topics, indicators. Data loaded from pre-cached JSON/binary files in `cache/` (downloaded from Azure Blob Storage at deploy time).
- `src/olympics/server.fsx` — Olympic medals data with faceted filtering (game, medal, gender, team, discipline, athlete, sport).
- `src/pdata/server.fsx` — Pivot data provider: full pivot query engine (groupby, filter, sort, window, expand, paging) for olympics and smlouvy data. This is the `pdata/olympics` endpoint used by turing-web/gallery-web.
- `src/pivot/server.fsx` — Pivot proxy: wraps any REST type provider with pivot/transform capabilities (group, sort, drop, page, get series). Caches fetched data and maintains field metadata via MailboxProcessor.
- `src/smlouvy/server.fsx` — Czech government contracts data (parsed from XML dumps at data.smlouvy.gov.cz).
- `src/facet.fs` — Generic faceted browsing framework (different implementation from govuk-service).
- `src/serializer.fs` — Shared JSON serialization helpers.

### turing-web
- `server.js` — Express server (24 lines, serves static files from multiple sub-pages)
- `web/lib/embed.js` — Reusable client-side logic: editor setup, provider config, scoring game, logging
- Serves multiple demo pages via Express static dirs: `expenditure`, `playground`, `markets`, `carbon`, `turing-report`, `claims`
- Originally built for Alan Turing Institute 2017 interactive report with a scoring/guessing game (`embed.js` scoring system, tweet to `@turinginst`)
- Data providers in `embed.js` include Turing Institute CSVs (people, views, videos, events, papers) from gallery-csv-service, plus worldbank, olympics, expenditure, and others

## Environment Variables (Production)

- `CUSTOMCONNSTR_THEGAMMACSV_STORAGE` — Azure Blob Storage connection string (gallery-csv-service)
- `CUSTOMCONNSTR_THEGAMMASNIPS_STORAGE` — Azure Blob Storage connection string (gallery-snippet-service)
- `CUSTOMCONNSTR_THEGAMMALOGS_STORAGE` — Azure Blob Storage connection string (thegamma-logging)
- `CUSTOMCONNSTR_THEGAMMADATA_STORAGE` — Azure Blob Storage for World Bank cache (thegamma-services, deploy-time only)
- `CUSTOMCONNSTR_THEGAMMADATA_SQL` — SQL Server connection string (govuk-service)
- `RECAPTCHA_SECRET` — Google reCAPTCHA secret key (gallery-web)
- `HTTP_PLATFORM_PORT` — Port assigned by Azure HttpPlatformHandler (all F# services)

## Pivot Query Engine (gallery-csv-service)

The pivot engine in `src/pivot.fs` transforms CSV data via URL-encoded path segments:
- `groupby(by 'col', count-all, sum('field'), mean('field'))` — aggregation
- `filter(and, 'col' eq value, 'col' lte value)` — filtering
- `sort('col' asc)` — ordering
- `take(10)`, `skip(5)` — paging
- `drop('col1', 'col2')` — column removal
- Actions: `metadata` (column types), `series('key','value')` (chart data), `range('field')` (distinct values)

A similar but separate pivot engine exists in `thegamma-services/src/pdata/server.fsx` (URL-encoded with `$` separators instead of path segments). The `thegamma-services/src/pivot/server.fsx` is a pivot *proxy* that wraps other REST providers with transform capabilities.

These are consumed by The Gamma JS client library as a type provider protocol.

## Type Provider Protocol

The services implement a common REST protocol for The Gamma's type provider system. Responses are JSON arrays of members, each with:
- `name` — display name
- `returns` — either `{kind:"nested", endpoint:"/..."}` (more navigation) or `{kind:"primitive", type:..., endpoint:"/data"}` (final data)
- `trace` — array of key=value strings accumulated through navigation, sent as POST body to `/data`

This protocol is used by: worldbank, olympics, expenditure, air quality, traffic, pivot, and adventure services.

## Azure Storage Accounts

| Account | Env Variable | Contents |
|---------|-------------|----------|
| `thegammadata` | `CUSTOMCONNSTR_THEGAMMADATA_STORAGE` | WorldBank cache (countries.json, indicators.json, years.json, worldbank.dat) |
| `thegammacsv` | `CUSTOMCONNSTR_THEGAMMACSV_STORAGE` | CSV uploads & cache (gallery-csv-service) |
| `thegammasnips` | `CUSTOMCONNSTR_THEGAMMASNIPS_STORAGE` | Snippets (gallery-snippet-service) — `thegamma/snippets.json` and `olympics/snippets.json` |
| `thegammalogs` | `CUSTOMCONNSTR_THEGAMMALOGS_STORAGE` | Logs (thegamma-logging) — containers: datavizstudy, histogram, turing, etc. |
| `datavizconfig` | — | Data viz study config — `prolific/users.txt` |

All data has been downloaded to the unified project (Feb 2026):

| Account | Downloaded To | Files | Size |
|---------|--------------|-------|------|
| `thegammadata` | `thegamma-unified/data/worldbank/` | 4 | 177 MB |
| `thegammacsv` (uploads) | `thegamma-unified/storage/uploads/` | 194 | 198 MB |
| `thegammacsv` (cache) | `thegamma-unified/storage/cache/` | 103 | 27 MB |
| `thegammasnips` | `thegamma-unified/storage/snippets/` | 2 | 100 KB |
| `thegammalogs` | `thegamma-unified/storage/logs/` | 618 | 336 MB |
| `datavizconfig` | `thegamma-unified/storage/datavizconfig/` | 1 | 3 KB |

The `data/` directory contains static data bundled with the app. The `storage/` directory is the runtime storage root (`THEGAMMA_STORAGE_ROOT`) — a Docker volume in production.

## Unified Project (thegamma-unified)

**Status: Migration complete. All services ported, tested, and deployed to production (Feb 2026).**

The 6 active F# services have been consolidated into `thegamma-unified/`, a single .NET 9 / Giraffe application. Dropped: `govuk-service` (SQL Server backend, not currently used). Unchanged: `the-gamma.github.io` (GitHub Pages), `turing-web` (Node.js, static, on GitHub Pages).

### Production Deployment

- **Hosting**: Hostim (EU, Germany) — https://af7cc3cc.eu-center.hostim.dev
- **Custom domains**: `gallery.thegamma.net`, `services.thegamma.net`, `rio2016.thegamma.net` → Hostim (Cloudflare proxied, SSL Full)
- **Docker image**: `tomasp/thegamma-unified:0.0.4` (= `:latest`) on Docker Hub
- **`THEGAMMA_BASE_URL`**: set to `https://gallery.thegamma.net` in production
- **Storage volume**: `storage/` mounted as Docker volume at `/app/storage`
- **Local run**: `bash run-docker.sh` (mounts local storage, port 5000→8080)

```bash
cd thegamma-unified
dotnet build    # Build
dotnet run      # Run on http://localhost:5000
```

### URL Structure

Gallery web UI is served at the root (`/`). All backend services are grouped under `/services/*`.

| Route | Status | Original Service |
|-------|--------|-----------------|
| `/` | Working | gallery-web (home page, lists recent snippets) |
| `/create` | Working | gallery-web (multi-step create wizard) |
| `/all` | Working | gallery-web (all snippets listing) |
| `/{id}/{slug}` | Working | gallery-web (snippet detail page) |
| `/{id}/{slug}/embed` | Working | gallery-web (embeddable snippet) |
| `/rio2016/*` | Working | thegamma-olympics-web (11 Olympic data articles) |
| `/services/csv/*` | Working | gallery-csv-service |
| `/services/csv/providers/listing` | Working | gallery-csv-service (type provider browsing) |
| `/services/csv/tags` | Working | gallery-csv-service |
| `/services/snippets/*` | Working | gallery-snippet-service |
| `/services/expenditure/*` | Working | govuk-expenditure-service |
| `/services/log/*` | Working | thegamma-logging |
| `/services/worldbank/*` | Working | thegamma-services |
| `/services/olympics/*` | Working | thegamma-services |
| `/services/pdata/olympics` | Working | thegamma-services (pivot data engine) |
| `/services/pivot/*` | Working | thegamma-services (pivot proxy) |
| `/services/smlouvy/*` | Lazy | thegamma-services (downloads XML from internet on first access) |
| `/services/adventure/*` | Working | thegamma-services |
| `/services/minimal/*` | Working | thegamma-services |

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `THEGAMMA_BASE_URL` | `http://localhost:8080` | Public base URL (used in generated provider endpoints) |
| `THEGAMMA_STORAGE_ROOT` | `./storage` | Root directory for runtime data (uploads, snippets, logs) |
| `RECAPTCHA_SECRET` | _(empty)_ | Google reCAPTCHA secret for gallery submission validation |

### Source File Layout (thegamma-unified)

```
thegamma-unified.fsproj             — Project file (references all src/**/*.fs)
Dockerfile                          — Multi-stage .NET 9 build
run-docker.sh                       — Local Docker run helper

src/                                — All F# source code
  Program.fs                        — Entry point, route tree, service initialization
  Common/
    Serializer.fs                   — Type provider protocol serializer (Member/Nested/Primitive)
    JsonHelpers.fs                  — Shared JSON utilities
    Facets.fs                       — Generic faceted browsing framework
  CsvService/
    Storage.fs                      — Local file storage (uploads, cache), MailboxProcessor agents
    Pivot.fs                        — CSV pivot/transform engine (groupby, filter, sort, etc.)
    Listing.fs                      — Browse uploads by date/tag
    WebScrape.fs                    — HTML scraping to CSV
    Routes.fs                       — Giraffe routes: /services/csv/*
  SnippetService/
    SnippetAgent.fs                 — Snippet CRUD agent, local file read/write
    Routes.fs                       — Giraffe routes: /services/snippets/*
  Gallery/
    GalleryLogic.fs                 — Gallery snippet agent, CSV upload helpers, reCAPTCHA
    Filters.fs                      — DotLiquid filters (cleanTitle, niceDate, modTwo, idEncode, etc.)
    Routes.fs                       — Giraffe routes: / (top-level), DotLiquid rendering, registerTypeTree
  Expenditure/
    LoadData.fs                     — CSV file loader for UK expenditure data (uses FSharp.Data CsvProvider)
    Routes.fs                       — Giraffe routes: /services/expenditure/*
  Logging/
    LogAgent.fs                     — Append-blob-style log writer agent
    Routes.fs                       — Giraffe routes: /services/log/*
  Olympics/
    Routes.fs                       — Giraffe routes: /rio2016/*, FSharp.Formatting.Markdown rendering
  Services/
    WorldBank/
      Domain.fs                     — WorldBank data types and loading from cache files
      Routes.fs                     — Giraffe routes: /services/worldbank/*
    Olympics/
      Routes.fs                     — Giraffe routes: /services/olympics/* (uses FSharp.Data CsvProvider)
    PivotData/
      Routes.fs                     — Pivot data engine: /services/pdata/* (olympics, smlouvy)
    Pivot/
      Routes.fs                     — Pivot proxy: /services/pivot/* (wraps REST providers)
    Smlouvy/
      Routes.fs                     — Czech contracts: /services/smlouvy/*
    Adventure/
      Routes.fs                     — Adventure game: /services/adventure/*
    Minimal/
      Routes.fs                     — Minimal demo: /services/minimal/*

templates/                          — DotLiquid HTML templates (home, snippet, embed, create-step1..4, error, 404, default)
olympics-templates/                 — DotLiquid HTML templates for /rio2016/* (page.html, etc.)
olympics-docs/                      — Markdown source for the 11 rio2016 articles
data/                               — Static data (worldbank cache, expenditure CSVs, olympics CSV)
storage/                            — Runtime data root (uploads, snippets, logs) — Docker volume in prod
wwwroot/                            — Static web assets (CSS, JS) served by UseStaticFiles
  rio2016/                          — Static assets for rio2016 articles (img, JS, CSS)
```

### FSharp.Data Type Provider Paths

Several files use `__SOURCE_DIRECTORY__` with relative paths as compile-time literals for FSharp.Data type providers (CsvProvider, HtmlProvider, XmlProvider). These are resolved at **compile time** relative to the source file location. After moving files into `src/`, the `..` counts must be adjusted:

- `src/Expenditure/LoadData.fs` (2 levels from root): `__SOURCE_DIRECTORY__ + "/../../data/..."`
- `src/Services/*/Routes.fs` (3 levels from root): `__SOURCE_DIRECTORY__ + "/../../../data/..."`

If files are ever moved again, update these `..` counts accordingly.

### Key Migration Decisions

- **Suave to Giraffe**: `path` -> `route`, `pathScan` -> `routef`, `choose` stays the same, `request (fun r -> ...)` -> `fun next ctx -> task { ... }`
- **Azure Blob Storage to local files**: MailboxProcessor agents preserved, just use `File.ReadAllText`/`File.WriteAllText`
- **gallery-web HTTP calls**: Replaced with direct F# function calls to CsvService/SnippetService modules
- **DotLiquid templates**: Custom `TemplateFileSystem` for `{% extends %}` support (DotLiquid's built-in `LocalFileSystem` expects `_name.liquid` naming)
- **Two separate pivot engines**: Kept both (CsvService/Pivot.fs and Services/PivotData/Routes.fs) rather than risking breakage by unifying
- **Deferred initialization**: WorldBank/Expenditure `memberRoute` helpers defer `f()` calls to request time (not route construction time) to avoid static init ordering issues
- **Gallery at root**: Gallery web UI at `/`, all services under `/services/*`. Templates reference services via `/services/csv/...`, `/services/expenditure`, etc. The `services` JS variable in templates is set to `"/services/"`.

### DotLiquid Integration Notes

The original Suave code used `Suave.DotLiquid.page` which automatically registered F# record types via reflection. In the Giraffe port:

- **Type registration**: `registerTypeTree` in `Gallery/Routes.fs` mirrors `Suave.DotLiquid`'s `tryRegisterTypeTree` — recursively calls `Template.RegisterSafeType` for F# records, arrays, options, and generic collections. Called dynamically in `renderTemplate` based on model runtime type.
- **Model passing**: Use `Hash()` with `hash.["model"] <- model` instead of `Hash.FromAnonymousObject`. The latter uses reflection on named properties and fails for arrays (template `{% for item in model %}` gets nothing). Direct assignment lets DotLiquid handle arrays and records natively.
- **Filter naming**: With `CSharpNamingConvention`, DotLiquid matches filter names exactly. Filter methods in `Filters.fs` must be camelCase (`cleanTitle`, `niceDate`, `modTwo`, `isHome`, `jsEncode`, `htmlEncode`) to match what templates use.

### Runtime Fixes Applied

1. WorldBank `memberRoute` deferred to request time (was eagerly evaluating during static init before `cacheDir` was set)
2. Expenditure data path corrected to `data/expenditure/` subdirectory
3. DotLiquid `TemplateFileSystem` for `{% extends %}` template inheritance
4. CSV listing route changed from `routef "/providers/listing%s"` to `routeStartsWith` (Giraffe `%s` requires non-empty match)
5. Logging inner route fixed from `/log/%s` to `/%s` (was doubling up with `subRoute "/log"`)
6. DotLiquid F# record type registration (see DotLiquid Integration Notes above)
7. DotLiquid filter method names changed to camelCase to match template usage
8. Upgraded from .NET 8 to .NET 9: FSharp.Formatting 21.x (used for rio2016 markdown) requires FSharp.Core 9.0 which ships with .NET 9
9. `File.WriteAllText` in `CsvService/Storage.fs` needed `(data:string)` type annotation — .NET 9 added a `ReadOnlySpan<char>` overload that causes F# overload resolution ambiguity
10. `rio2016Redirect` handler: use `skipPipeline` (not `next ctx`) in the else branch — `next` is the outer Giraffe continuation, not the next handler in `choose`, so calling it would short-circuit and return an empty response
11. Pivot X-Cookie parsing: use `kv.Split([|'='|], 2)` so that URLs in the value (containing `=` chars) are not truncated
12. Pivot route "/" added for the initial proxy root request (otherwise the handler returned 404 for the entry-point call)
13. Pivot path parsing: use `ctx.Request.Path.Value` with `LastIndexOf("/pivot/")` to extract the inject ID — do NOT rely on Giraffe internals like `ctx.Items["giraffe_savedSubPath"]`

### Giraffe Routing Notes

- `routef "%s"` does **not** match strings containing forward slashes — use `routeStartsWith` + manual path parsing for multi-segment matches
- `routef "%s"` requires at least one character — use `route "/"` separately for the empty/trailing-slash case
- In `choose`, always return `skipPipeline` (not `next ctx`) when a handler wants to decline — `next` is the outer continuation; calling it short-circuits `choose` and produces an empty 200 response
- `ctx.Request.Path.Value` gives the **full** original request path regardless of `subRoute` nesting — do not assume it is the stripped remaining path. Do not rely on `ctx.Items` for Giraffe routing internals either. If you need to extract a segment after a known prefix, use `LastIndexOf` or `IndexOf` on the full path.

### Pivot Proxy URL Structure

The pivot proxy (`/services/pivot/*`) wraps another REST provider. Endpoint URLs generated by `Transform.toReturns` look like:
```
/pivot/{injectid}/
/pivot/{injectid}/group/by-field_0/count-all
/pivot/{injectid}/sort/field_0/asc/then/group/...
```
These are relative, so the client calls them against the pivot service base URL (`/services/pivot`), producing full paths like `/services/pivot/pivot/inject-0/group/...`. After `subRoute "/services"` + `subRoute "/pivot"`, the remaining path is `/pivot/inject-0/group/...`. The `pivotRequest` handler uses `LastIndexOf("/pivot/")` on the full path to robustly locate the inject ID.

### rio2016 Olympics Web

The `thegamma-olympics-web` Suave app (rio2016.thegamma.net) has been ported to `thegamma-unified` under `subRoute "/rio2016"`:
- `Olympics/Routes.fs` — Giraffe routes, FSharp.Formatting.Markdown for article rendering
- `olympics-docs/` — 11 article markdown files (service URLs rewritten at load time)
- `olympics-templates/` — 6 DotLiquid templates with `/rio2016/` path prefix
- `wwwroot/rio2016/` — static assets (JS/CSS/img)
- `CombinedTemplateFileSystem([galleryDir; olympicsDir])` so Gallery (`default.html`) and Olympics (`page.html`) templates coexist
- `rio2016.thegamma.net` → Hostim (Cloudflare CNAME, same as gallery/services)

### F# Coding Style

All service files in `src/` follow these conventions (see `Services/Adventure/Routes.fs`, `Services/Minimal/Routes.fs`, `Expenditure/Routes.fs` as reference):

- **Indentation**: 2 spaces throughout (no tabs, no 4-space)
- **Type definitions**: no spaces around `:` — `{ kind:string; endpoint:string }` not `{ kind: string; endpoint: string }`
- **Record construction**: no spaces around `=` — `{ name="foo"; returns=box {...} }` not `{ name = "foo" }`
- **Function parameter annotations**: no spaces around `:` — `(n:Node)` not `(n: Node)`
- **No `private` keyword** on functions or types — module members are internal by module structure
- **Section comments**: use `// ----------------------------------------------------------------------------` / `// Section title` / `// ----------------------------------------------------------------------------` (76 dashes); avoid `// ── Section ────` style
- **`handler : HttpHandler =`** is the one place spaces around `:` appear (function-level type annotation)
- **Imports**: `open System` / `open System.IO` first, third-party next, project-internal last
- **No alignment padding**: one space before `:` and `=`, never pad with spaces to align columns across lines — applies to both `let` bindings and `type` definitions
- **Module-level mutables**: declared at top, initialized in `initData`; use `lazy` for expensive derived values

### Remaining Work

- Smlouvy XML data: currently downloads from internet on first access; could pre-cache for faster cold starts
- SnippetAgent.fs `readSnippets` throws if snippets file is missing — consider whether to keep or add graceful handling
