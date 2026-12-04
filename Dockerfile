# The official Coolify image with the patches in patches/ applied.
# Dependabot moves this version when Coolify releases a new one. CI then builds
# and pushes this image with the same version as its tag, which is the tag that
# Coolify's upgrade script asks for (see docker-compose.custom.yml).
FROM coollabsio/coolify:4.7.10

COPY --chown=www-data:www-data patches /tmp/coolify-patches
RUN git -C /var/www/html apply --verbose /tmp/coolify-patches/*.patch \
    && rm -rf /tmp/coolify-patches
