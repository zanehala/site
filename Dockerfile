FROM debian:trixie-slim AS content

# The pinned PaperMod revision still relies on Hugo's .Site.Social API.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL -o /tmp/hugo.tar.gz https://github.com/gohugoio/hugo/releases/download/v0.128.2/hugo_extended_0.128.2_linux-amd64.tar.gz \
    && echo 'a83253c155d76c197f1bee375662e3a2bc8c2335d2ffdfa7ec43e59c38c412c5  /tmp/hugo.tar.gz' | sha256sum -c - \
    && tar -xzf /tmp/hugo.tar.gz -C /usr/local/bin hugo \
    && rm /tmp/hugo.tar.gz

WORKDIR /site
COPY config.toml ./
COPY assets/ ./assets/
COPY content/ ./content/
COPY themes/ ./themes/
RUN hugo

FROM python:3.12-alpine3.23@sha256:545c16f72456e1861ce634f615cb3ec858099c4e989a441f9b1a9345d3361752

WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py wsgi.py ./
COPY --from=content /site/public /public

USER 65534:65534
RUN python -B -c 'from wsgi import app; client = app.test_client(); assert client.get("/test").data == b"1234"; assert all(client.get(path).status_code == 200 for path in ("/", "/about/", "/gravel-map/")); assert client.get("/metrics").status_code == 404'
EXPOSE 8080
CMD ["gunicorn", "--bind=0.0.0.0:8080", "--workers=4", "wsgi:app"]
