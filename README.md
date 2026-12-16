# site

My personal blog, at [site.zanelab.com](https://site.zanelab.com/).

This site uses [Hugo](https://gohugo.io/) to generate the static assets from markdown.
This site is a little more complicated than it needs to be, using flask to serve up the assets, I had intentions of possibly hosting API's and other things.

## CI

CI runs on Woodpecker via `.woodpecker/ci.yaml`; the old Drone pipeline has been removed.

On every push to `master` and every pull request:

- `init-submodules` checks out the pinned [PaperMod](https://github.com/adityatelange/hugo-PaperMod) theme with plain `git` in an `alpine/git` container (no privileged git).
- `helm-checks` lints and renders `helm/site` with `alpine/helm`.

On pushes to `master` only:

- `build-image` uses `woodpeckerci/plugin-docker-buildx` to publish a `linux/amd64` image to `git.h2.zanelab.com/zhala/site`, tagged with the seven-character commit SHA. The Dockerfile checks the built site's main pages before publishing.
- `publish-chart` packages the chart as `<Chart.yaml version>-ci.<pipeline number>` with `--app-version` set to the same 7-character commit SHA, then uploads it to the Gitea Helm registry (`https://git.h2.zanelab.com/api/packages/zhala/helm/api/charts`). If that chart version already exists (HTTP 409, e.g. after restarting the pipeline), the already-published package is verified against this build: an identical version counts as success, a mismatch fails the step.

Woodpecker uses the repository's push-only `gitea_registry_token`, a `gitea_admin` token scoped to `write:package`. The publishing steps run only for pushes to `master`. Leave the secret's plugin image filter empty so the Helm command step can use it.

To use the published chart:

```
helm repo add zhala https://git.h2.zanelab.com/api/packages/zhala/helm
helm upgrade --install site zhala/site --version "$CHART_VERSION"
```

## Bumping chart and image refs

- Chart changes: bump `version` in `helm/site/Chart.yaml`. CI builds publish `<version>-ci.<pipeline number>`; `appVersion` is overwritten on every build with the built commit's short SHA, so there is nothing to bump by hand for app changes.
- Deploying: pin the published chart version. The chart defaults to the image tag in `appVersion`; set `image.digest` to pin that image by digest instead.
