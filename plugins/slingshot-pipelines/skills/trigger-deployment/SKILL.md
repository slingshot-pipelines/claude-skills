---
name: trigger-deployment
description: Trigger a deployment, release, or deployment validation for a component in a Slingshot Pipelines repository by upserting a `.trigger` file containing the current epoch timestamp in the component's directory. Use when the user asks to deploy, release, redeploy, re-run, or validate a component.
---

# Trigger a deployment, release, or validation

Slingshot Pipelines starts a deployment, release, or deployment validation for a component when
a `.trigger` file in the component's directory changes. To trigger one, write the current epoch
timestamp into that file. The change to the file is what the pipeline reacts to.

## Procedure

1. **Identify the component.** Use the component the user named. If they did not name one and
   several exist, list them and ask which one. Do not guess.

2. **Locate the component's directory.**
   - Components are defined in `.components/<name>/info.yml`. The `path` field is the
     directory, relative to the repository root.
   - Read the `info.yml` for the chosen component and take `path` from it.
   - If `path` is missing or the directory does not exist, stop and tell the user rather than
     creating the directory.

3. **Upsert `<path>/.trigger`.** Create the file if it does not exist, otherwise overwrite it.
   The content is the current epoch time in seconds, as a single line with a trailing newline:

   ```bash
   date +%s > "<path>/.trigger"
   ```

   Always write a fresh timestamp, even if the file already holds one, so the file changes.

4. **Report what you did.** State the component, the file path, and the timestamp written.

## Notes

- Only `.trigger` changes. Do not edit other files in the component.
- Committing and pushing the change is what starts the pipeline. Do not commit or push unless
  the user asks, and follow the repository's branch and pull request conventions when they do.
- For several components, repeat steps 2 and 3 for each, using the same timestamp.
