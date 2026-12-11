#!/bin/bash
set -e

cat <<EOF > /tmp/index.html
<h1>Hello, World</h1>
<p>DB address: ${db_address}</p>
<p>DB port: ${db_port}</p>
EOF

if ! command -v busybox >/dev/null 2>&1; then
    apt-get update -y && apt-get install -y busybox-static
fi

mkdir -p /var/log/busybox-http
cd /tmp
nohup busybox httpd -f -p "${server_port}" >/var/log/busybox-http/http.log 2>&1 &
