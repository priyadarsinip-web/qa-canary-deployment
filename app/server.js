const http = require("http");

const VERSION = process.env.APP_VERSION || "1.0.0";
const COLOR = process.env.APP_COLOR || "blue";
const PORT = process.env.PORT || 8080;

const server = http.createServer((req, res) => {
  if (req.url === "/health") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ status: "healthy", version: VERSION }));
    return;
  }

  if (req.url === "/version") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ version: VERSION, color: COLOR }));
    return;
  }

  if (req.url === "/metrics") {
    const uptime = process.uptime();
    res.writeHead(200, { "Content-Type": "text/plain" });
    res.end(
      [
        `# HELP app_requests_total Total HTTP requests`,
        `# TYPE app_requests_total counter`,
        `app_requests_total{version="${VERSION}"} ${Math.floor(uptime * 10)}`,
        `# HELP app_request_duration_seconds Request duration`,
        `# TYPE app_request_duration_seconds histogram`,
        `app_request_duration_seconds_bucket{le="0.1",version="${VERSION}"} ${Math.floor(uptime * 9)}`,
        `app_request_duration_seconds_bucket{le="0.5",version="${VERSION}"} ${Math.floor(uptime * 10)}`,
        `# HELP app_error_rate Error rate`,
        `# TYPE app_error_rate gauge`,
        `app_error_rate{version="${VERSION}"} 0.01`,
      ].join("\n")
    );
    return;
  }

  res.writeHead(200, { "Content-Type": "text/html" });
  res.end(`
    <!DOCTYPE html>
    <html>
    <head><title>Canary Demo App</title></head>
    <body style="background:${COLOR};color:white;font-family:sans-serif;display:flex;align-items:center;justify-content:center;height:100vh;margin:0">
      <div style="text-align:center">
        <h1>🐤 Canary Demo</h1>
        <p style="font-size:2rem">Version: <strong>${VERSION}</strong></p>
        <p style="font-size:1.2rem">Color: <strong>${COLOR}</strong></p>
        <p style="font-size:0.9rem;opacity:0.7">Hostname: ${require("os").hostname()}</p>
      </div>
    </body>
    </html>
  `);
});

server.listen(PORT, () => {
  console.log(`Canary demo app v${VERSION} listening on port ${PORT}`);
});
