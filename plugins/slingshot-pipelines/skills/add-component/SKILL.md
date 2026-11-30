---
name: add-component
description: Add a new component to a Slingshot Pipelines repository. Checks the documentation for the fields the component type requires, creates `.components/<name>/info.yml`, and updates the repository's GitHub workflows so the component is validated in pull requests and released or deployed on push to main. Use when the user asks to add, register, or onboard a component (a lambda, library, s3-website, terragrunt-infra, terraform module, github action, json schemas, etc.).
---

# Add a component

Adding a component has two parts: describing it in `.components`, and wiring the repository's
workflows so it is checked on pull requests and released or deployed on merge to `main`. The
requirements differ per component type and change over time, so **read the documentation every
time instead of relying on memory**.

Documentation: https://slingshot-pipelines.github.io/docs/

If a local clone of `slingshot-pipelines/docs` is available, read `docs/` there. Otherwise fetch
the pages from the published site. Source of truth for schemas is
`slingshot-pipelines/jsonschemas`, and for workflow inputs it is each workflow's `workflow_call`
block in `slingshot-pipelines/workflows`.

## 1. Gather what is needed

Establish, asking the user for anything that cannot be determined from the repository:

- The component's **name** (use the same name for its directory in `.components`).
- Its **type**. The list of types is under *Configuring components*
  (`configuring-components/index.md`). Do not guess: if the content does not clearly match one
  type, ask.
- Its **`path`**: the directory holding its files. It must exist, because changes under `path`
  are what mark the component as changed.

## 2. Check the docs for the component's parameters

Read the page for the chosen type under *Configuring components*
(`configuring-components/<type>.md`) and note:

- Every **required field** and the allowed values (for example `source-language`, `subpaths`,
  `tag-prefix`).
- Optional fields such as `release: false` or a component-level `deployments` block, and which
  types accept them. Fields not listed for the type are rejected.
- The **Workflows** table on that page: which check, release or deploy workflows apply, and
  their inputs.

Fill in every required value from the repository's actual layout where you can (for example,
confirm that `subpaths` directories exist). Ask the user only for values you cannot determine.

## 3. Create the component file

Create `.components/<name>/info.yml`, exactly one directory below `.components`, with the schema
modeline, matching the existing components in the repository:

```yaml
# yaml-language-server: $schema=https://raw.githubusercontent.com/slingshot-pipelines/jsonschemas/main/schemas/component/v1/component.schema.json

component: <name>
type: <type>
path: <path>
# ...fields required by the type
```

If the type deploys (`lambda`, `s3-website`, `terragrunt-infra`) check `.components/info.yml`:

- The project's `deployments` must declare the environments and sequence. If it does not and
  the user wants deployments, tell them and ask before adding it.
- Environment names are mapped to something real by the component type, for example a
  Terragrunt stack named after each environment. Confirm those exist for the new component.

Validate with the same tool CI uses, if the `jsonschema` CLI
(https://github.com/sourcemeta/jsonschema) is installed:

```bash
jsonschema install https://raw.githubusercontent.com/slingshot-pipelines/jsonschemas/main/schemas/component/v1/component.schema.json /tmp/component-schema/component.schema.json
jsonschema validate /tmp/component-schema/component.schema.json .components/<name>/info.yml
```

If it is not installed, say so and carry on. CI's `check-components` will validate the file.

## 4. Check the workflows for needed changes

Read *Workflows & actions* (`workflows-and-actions/`) and the *Quick start*
(`quick-start.md`) for the current workflow patterns, then compare against the repository's
`.github/workflows/`. Work out, for this component's type, what is missing.

### Pull request validation (`pr.yml`)

- If the type has a **check** workflow, there needs to be a job in `pr.yml` that runs it for
  changed components of that type. If an equivalent job already exists for the type, the new
  component is covered; do not add a duplicate.
- Otherwise add one, following the pattern of the existing jobs and the docs: gated on
  `changed-component-types` from `detect-changes`, a `matrix` over
  `changed-components-by-type`, and the workflow pinned as
  `<workflow>/v<major>` from the Workflows table.
- Pass the inputs the workflow requires, and `secrets: inherit` as the other jobs do.
- Add the new job to the `needs` of the `pr-ready` job so it gates merging.

### Release and deploy on push (`on-push.yml` and a deploy workflow)

- **Deployable types** (those with a `deploy-*` workflow): `on-push.yml` must call
  `deploy-sequence-start` for changed components of that type. Also check that the repository
  has the type's own `.github/workflows/deploy-<type>.yml`, per *Writing a deploy workflow*
  (`workflows-and-actions/deploy-workflows.md`). If it exists, confirm its `repository_dispatch`
  `types` lists `deploy-<type>-<environment>` for **every** environment, since a missing event
  silently stops the sequence. If it does not exist, create it from the *Quick start* example,
  changing the type in the file name, event names, and the reusable workflow it calls.
- **Release types** (those with a `release-*` workflow, such as `library` and
  `terraform-module(s)`): `on-push.yml` must call that release workflow for changed components
  of that type.
- **Types with neither** (for example `json-schemas`): no push workflow is needed. Say so.
- If `release: false` is set on the component, it skips releasing; do not wire a release for it.

`on-push.yml` currently may contain only change detection. If the jobs it needs do not exist yet,
add them following the *Quick start*, and make sure its `permissions` suit the workflows it
calls (check each workflow's `workflow_call` block).

Keep the repository's existing conventions (formatting, `secrets: inherit`, pinned versions).
Make the smallest change that covers the new component. Do not rewrite unrelated jobs.

## 5. Report

Summarise for the user:

- The component file created and the values you chose, noting any you could not verify.
- Which workflow changes were needed, and which already covered the component.
- Anything that needs the user's action: missing environments or stacks, secrets, repository
  settings, or decisions you deferred.

Do not commit or push unless the user asks.
