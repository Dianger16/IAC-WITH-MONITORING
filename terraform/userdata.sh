#!/bin/bash
# userdata.sh — runs automatically on EC2 first boot
# Logs everything to /var/log/userdata.log
# To debug: ssh into EC2 and run: cat /var/log/userdata.log

exec > /var/log/userdata.log 2>&1

echo "=== Setup started: $(date) ==="

# ── Update package list ───────────────────────────────────────────────────────
apt-get update -y
echo "--- apt-get update done ---"

# ── Install curl and wget ─────────────────────────────────────────────────────
apt-get install -y curl wget
echo "--- curl/wget installed ---"

# ── Install Node.js 18 ────────────────────────────────────────────────────────
curl -fsSL https://deb.nodesource.com/setup_18.x -o /tmp/nodesource_setup.sh
bash /tmp/nodesource_setup.sh
apt-get install -y nodejs
echo "--- Node.js installed: $(node --version) ---"

# ── Create demo app ───────────────────────────────────────────────────────────
mkdir -p /opt/app

cat > /opt/app/index.js << 'APPEOF'
const http = require("http");
const os   = require("os");

const PORT    = 3000;
const VERSION = "1.0.0";
const PROJECT = "iac-monitoring";

const server = http.createServer((req, res) => {
  res.setHeader("Content-Type", "application/json");

  if (req.url === "/health") {
    res.writeHead(200);
    res.end(JSON.stringify({ status: "healthy", version: VERSION }));
    return;
  }

  res.writeHead(200);
  res.end(JSON.stringify({
    status:    "ok",
    version:   VERSION,
    project:   PROJECT,
    host:      os.hostname(),
    platform:  os.platform(),
    cpu_count: os.cpus().length,
    uptime_s:  Math.floor(os.uptime()),
    memory: {
      total_mb: Math.round(os.totalmem() / 1024 / 1024),
      free_mb:  Math.round(os.freemem()  / 1024 / 1024),
    },
    timestamp: new Date().toISOString(),
  }));
});

server.listen(PORT, "0.0.0.0", () => {
  console.log("App v" + VERSION + " listening on 0.0.0.0:" + PORT);
});

process.on("uncaughtException", (err) => {
  console.error("Uncaught exception:", err);
});
APPEOF

echo "--- App file written ---"

# Fix permissions
chown -R ubuntu:ubuntu /opt/app

# ── Create systemd service ────────────────────────────────────────────────────
cat > /etc/systemd/system/demo-app.service << 'SVCEOF'
[Unit]
Description=IaC Monitoring Demo App
After=network.target
Wants=network-online.target

[Service]
Type=simple
User=ubuntu
WorkingDirectory=/opt/app
ExecStart=/usr/bin/node /opt/app/index.js
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal
Environment=NODE_ENV=production

[Install]
WantedBy=multi-user.target
SVCEOF

echo "--- Systemd service file written ---"

# ── Start the service ─────────────────────────────────────────────────────────
systemctl daemon-reload
systemctl enable demo-app
systemctl start demo-app

sleep 3

if systemctl is-active --quiet demo-app; then
  echo "--- demo-app is RUNNING ---"
else
  echo "--- ERROR: demo-app FAILED ---"
  journalctl -u demo-app --no-pager -n 20
fi

# Quick local health check
sleep 2
HTTP=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/health || echo "000")
echo "--- Local health check: HTTP $HTTP ---"

echo "=== Setup complete: $(date) ==="