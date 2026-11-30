# claude-skills

A [Claude Code plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces)
for Slingshot Pipelines. It distributes reusable skills, packaged as plugins, that teams can
install into Claude Code. Each plugin lives under `plugins/` and is listed in
`.claude-plugin/marketplace.json`.

## Installing

Add the marketplace, then install any plugin from it:

```text
/plugin marketplace add slingshot-pipelines/claude-skills
/plugin install slingshot-pipelines@slingshot-pipelines
```

Or install a plugin straight from this repository in one step:

```text
/plugin install slingshot-pipelines --marketplace slingshot-pipelines/claude-skills
```

## Available plugins

| Plugin | Description |
| ------ | ----------- |
| `slingshot-pipelines` | Skills for working with Slingshot Pipelines projects. Includes `trigger-deployment`, which triggers a deployment, release, or validation by writing the current epoch timestamp to a component's `.trigger` file, and `add-component`, which registers a new component and updates the PR and push workflows for it. |

## Repository layout

```text
.claude-plugin/marketplace.json     # marketplace catalog (lists every plugin)
plugins/<plugin>/
  .claude-plugin/plugin.json        # plugin manifest
  skills/<skill>/SKILL.md           # one directory per skill
scripts/check-marketplace.sh        # consistency checks run in CI
```

## Adding a plugin or skill

1. Create `plugins/<plugin>/.claude-plugin/plugin.json` with at least a `name`, `version`
   and `description`.
2. Add skills as `plugins/<plugin>/skills/<skill>/SKILL.md`. The frontmatter `name` must
   match the directory name and a `description` is required.
3. Add an entry for the plugin to `.claude-plugin/marketplace.json`. Its `name` and
   `version` must match `plugin.json`.
4. Add a row to the table above.
5. Run `make check` locally (needs `jq` and the `claude` CLI).

Bump `version` in both `plugin.json` and `marketplace.json` when a plugin changes, so that
installed copies update.

## CI

Pull requests run the `check-marketplace` workflow, which:

- runs `scripts/check-marketplace.sh`, checking that every plugin directory is listed, names
  and versions agree between the catalog and `plugin.json`, and each `SKILL.md` has valid
  frontmatter;
- runs `claude plugin validate` on the marketplace and on every plugin.

The repository's `.components` configuration is also validated by the shared
`slingshot-pipelines` workflows.
