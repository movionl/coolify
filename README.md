# Coolify, patched

The official [Coolify](https://github.com/coollabsio/coolify) image with a few small patches, for self-hosted Coolify. It follows Coolify's stable releases: every release gets a patched image with the same version as its tag, and Coolify's own update keeps working.

Image: `ghcr.io/richardpo/coolify:<version>` (linux/amd64 and linux/arm64).

## Patches

| Patch | What it does |
|---|---|
| [`pr-id.patch`](patches/pr-id.patch) | Preview deployments get `COOLIFY_PR_ID`, the number of the pull request, next to `COOLIFY_BRANCH`. Docker Compose fills it in when it creates the containers, so a preview variable such as `APP_URL=https://pr${COOLIFY_PR_ID}.example.com` (*Is Literal* off) is filled in everywhere: in the application, in the terminal, in `docker exec … printenv` and in `docker inspect`. A variable of your own named `COOLIFY_PR_ID` wins. |
| [`wait-for-image.patch`](patches/wait-for-image.patch) | With `COOLIFY_PATCHED_IMAGE` set, Coolify offers a new version only once that image has it (`docker manifest inspect` on the Coolify server). Until then it reports the running version: no update attempt, no failed-update notification. The helper, Sentinel and Traefik versions follow Coolify's `versions.json` as usual. |

## Install

On a new server, and on a server that already runs Coolify (the install script keeps `/data/coolify/source/.env`, the database and your resources; only Coolify's own containers are recreated):

```sh
# 1. The compose override that runs the patched image (Coolify's scripts include it)
sudo mkdir -p /data/coolify/source
sudo curl -fsSL https://raw.githubusercontent.com/RichardPo/coolify/main/docker-compose.custom.yml \
  -o /data/coolify/source/docker-compose.custom.yml

# 2. Coolify's official installer, at the newest patched version
VERSION=$(curl -fsSL https://api.github.com/repos/RichardPo/coolify/releases/latest | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p')
curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash -s "$VERSION"
```

- Already have `/data/coolify/source/docker-compose.custom.yml`? Add the `image` and `COOLIFY_PATCHED_IMAGE` lines of [`docker-compose.custom.yml`](docker-compose.custom.yml) to the `coolify` service in it instead of step 1.
- The version matters: without it, the installer takes Coolify's newest version, which may not have a patched image yet.
- A server on a newer Coolify than the newest patched version: wait for its release here. Coolify does not downgrade.

Check that it runs the patched image:

```sh
docker inspect coolify --format '{{.Config.Image}}'   # ghcr.io/richardpo/coolify:<version>
docker exec coolify grep -c COOLIFY_PR_ID /var/www/html/app/Jobs/ApplicationDeploymentJob.php
```

## Updates

Nothing to do. When Coolify releases a version:

1. Dependabot opens a pull request here that moves the `FROM` line of the [`Dockerfile`](Dockerfile).
2. CI builds it as a test. Green: the pull request is merged, CI pushes `ghcr.io/richardpo/coolify:<version>` and creates the release `<version>`.
3. Coolify sees the new version at its next update check (`wait-for-image.patch`) and updates itself as usual: Coolify's upgrade script pulls the image of `docker-compose.custom.yml` with the new version as its tag.

A patch that no longer applies to a new version makes the pull request red. No image is built, so Coolify keeps running the last patched version until the patch is fixed here.

## Back to the official image

Remove the lines of this repository from `/data/coolify/source/docker-compose.custom.yml` (or the file), then run the installer at the version that runs now:

```sh
VERSION=$(docker inspect coolify --format '{{.Config.Image}}' | sed 's/.*://')
curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash -s "$VERSION"
```

Preview variables that use `${COOLIFY_PR_ID}` are empty without the patch.

## Your own patches

Fork this repository, add or change files in `patches/` (a `git diff` against the Coolify version in the `Dockerfile`, applied in `/var/www/html`), and set both values in `docker-compose.custom.yml` to the image of your fork (`ghcr.io/<you>/coolify`). In a fork, enable Dependabot version updates in the repository settings first.

Make a patch:

```sh
git clone --depth 1 --branch v<version> https://github.com/coollabsio/coolify.git && cd coolify
# change the code
git diff > ../patches/my-change.patch
```

After the first build, set the visibility of the package to public (Package settings → Danger Zone), so servers can pull it without logging in.
