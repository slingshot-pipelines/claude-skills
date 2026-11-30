# Overview

This repository is a Claude Code plugin marketplace. Plugins live in `plugins/<plugin>/` and are
listed in `.claude-plugin/marketplace.json`. Skills live in `plugins/<plugin>/skills/<skill>/SKILL.md`.
See `README.md` for the layout and the steps to add a plugin or skill.

# Conventions

- A skill's frontmatter `name` must equal its directory name, and it needs a `description`.
- A plugin's `name` and `version` must match between `plugin.json` and its marketplace entry.
- Bump the plugin version in both places when its content changes.
- Run `make check` before pushing (requires `jq` and the `claude` CLI).

# CI/CD

This project uses slingshot-pipelines for checks and automations.

Documentation is available at: https://slingshot-pipelines.github.io/docs/

Marketplace-specific checks are in `.github/workflows/check-marketplace.yml`, which is called from
`pr.yml` and gates `pr-ready`.
