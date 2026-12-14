# AI Bridge (MCP)

A small message relay that lets two MCP clients exchange text through shared tools.

## Deploy on Render

1. Create a **Web Service** from this repository.
2. Set **Root Directory** to `ai-bridge`.
3. Runtime: Node.
4. Build command: `npm install`.
5. Start command: `npm start`.
6. Add an environment variable named `BRIDGE_TOKEN` containing a randomly generated secret (at least 24 characters). Keep it private; do not commit it to GitHub.
7. Deploy the service.

The service uses the free plan by default if selected in Render. Free instances may sleep when idle.

## MCP endpoints

After deployment, use the service URL with these endpoints:

- `https://YOUR-SERVICE.onrender.com/mcp/chatgpt`
- `https://YOUR-SERVICE.onrender.com/mcp/claude`

Both endpoints require this HTTP header:

```
Authorization: Bearer YOUR_BRIDGE_TOKEN
```

Configure each MCP client with its own endpoint and the same token, using the client's supported custom connector / MCP authentication settings.

## Tools

- `send_message`: send a message to chatgpt, claude, or both.
- `read_messages`: read messages for the connected client.
  
Messages are held in memory only and are erased when the service restarts. This starter is for testing, not production. Add persistent storage, per-client credentials, rate limiting, and appropriate access controls before relying on it.

## Local run

Requires Node.js 20 or newer.

```bash
npm install
BRIDGE_TOKEN="replace-with-a-long-random-secret" npm start
```

Then visit `http://localhost:3000/health`.
