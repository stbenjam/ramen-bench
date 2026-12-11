# Ramen Bench

Every model gets the same prompt: create a polished, interactive bowl of vegan ramen in one dependency-free HTML file. Browse the results at <https://stbenjam.github.io/ramen-bench/>.

## Generate new ramens

```sh
harbor run -d stbenjam/ramen-bench -a claude-code -m anthropic/claude-fable-5-2 \
  --ak reasoning_effort=high
```

The [`stbenjam/ramen-bench`](https://hub.harborframework.com/datasets/stbenjam/ramen-bench) dataset on Harbor Hub (source in [`harbor/`](harbor/)) checks that each page is well-formed, standalone, and drawn with code, and awards reward 1.0 or 0.0. For Claude Code on a subscription, set `CLAUDE_CODE_OAUTH_TOKEN` to a token from `claude setup-token`. After adding or editing a task in `harbor/`, run `harbor sync harbor` before publishing.

## Import a run

```sh
python3 scripts/import_harbor.py .harbor/jobs/<job>
python3 scripts/static_checks.py --write
python3 scripts/validate_registry.py
```

Each run lives at `runs/<vendor>/<model>/<variation>/` with the model's unmodified `index.html`, a `run.json` manifest, and a public `transcript.json`. The importer works from each trial's ATIF trajectory and collected `index.html` for any Harbor agent, and prices runs the harness left unpriced at the pinned rates in `scripts/list_prices.py`. Install its dependencies from `requirements-backfill.txt`.

## Run the site locally

```sh
python3 scripts/serve.py
```

Then open <http://localhost:8000>. Pushes to `main` deploy to GitHub Pages. Community ratings are served by the Cloudflare Worker in `api/`; see `api/wrangler.jsonc.example`.
