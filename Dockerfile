FROM postgres:17-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-venv pgbackrest curl ca-certificates && rm -rf /var/lib/apt/lists/*
RUN python3 -m venv /opt/patroni && /opt/patroni/bin/pip install --no-cache-dir 'patroni[etcd3]' 'psycopg[binary]'
ENV PATH="/opt/patroni/bin:$PATH"
COPY docker/entrypoint.sh /usr/local/bin/patroni-entrypoint
RUN chmod 0755 /usr/local/bin/patroni-entrypoint
USER postgres
ENTRYPOINT ["/usr/local/bin/patroni-entrypoint"]
