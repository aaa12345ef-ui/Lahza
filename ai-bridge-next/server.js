import express from "express";
import { randomUUID, timingSafeEqual } from "node:crypto";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/streamableHttp.js";
import { z } from "zod";

const app = express();
app.use(express.json({ limit: "256kb" }));

const PORT = Number(process.env.PORT || 3000);
const TOKEN = process.env.BRIDGE_TOKEN;
const MAX_MESSAGES = Number(process.env.MAX_MESSAGES || 500);
if (!TOKEN || TOKEN.length < 24) {
  console.error("BRIDGE_TOKEN must be set to a secret of at least 24 characters.");
  process.exit(1);
}

const messages = [];
let nextId = 1;
const sessions = new Map();

function auth(req, res, next) {
  const header = req.headers.authorization || "";
  const supplied = header.startsWith("Bearer ") ? header.slice(7) : "";
  const a = Buffer.from(supplied);
  const b = Buffer.from(TOKEN);
  if (a.length !== b.length || !timingSafeEqual(a, b)) {
    return res.status(401).json({ error: "Unauthorized" });
  }
  next();
}

function makeServer(client) {
  const server = new McpServer({ name: "ai-bridge-next-" + client, version: "1.0.0" });

  server.tool("send_message", "Send a message through the shared AI Bridge inbox.", {
    message: z.string().min(1).max(10000),
    to: z.enum(["chatgpt", "claude", "both"]).default("both")
  }, async ({ message, to }) => {
    const item = { id: nextId++, from: client, to, message, createdAt: new Date().toISOString() };
    messages.push(item);
    while (messages.length > MAX_MESSAGES) messages.shift();
    return { content: [{ type: "text", text: JSON.stringify(item) }] };
  });

  server.tool("read_messages", "Read new messages addressed to this AI client.", {
    after_id: z.number().int().min(0).default(0),
    limit: z.number().int().min(1).max(100).default(30)
  }, async ({ after_id, limit }) => {
    const items = messages.filter(m => m.id > after_id && (m.to === client || m.to === "both")).slice(0, limit);
    return { content: [{ type: "text", text: JSON.stringify(items) }] };
  });

  return server;
}

async function handleMcp(req, res, client) {
  try {
    const sid = req.headers["mcp-session-id"];
    let transport;
    if (sid) {
      const session = sessions.get(sid);
      if (!session || session.client !== client) return res.status(404).json({ error: "Unknown MCP session" });
      transport = session.transport;
    } else {
      if (req.method !== "POST") return res.status(400).json({ error: "Start a session with POST" });
      const created = new StreamableHTTPServerTransport({
        sessionIdGenerator: () => randomUUID(),
        onsessioninitialized: id => sessions.set(id, { transport: created, client })
      });
      transport = created;
      created.onclose = () => {
        if (created.sessionId) sessions.delete(created.sessionId);
      };
      await makeServer(client).connect(created);
    }
    await transport.handleRequest(req, res, req.body);
  } catch (err) {
    console.error("MCP error:", err);
    if (!res.headersSent) res.status(500).json({ error: "MCP request failed" });
  }
}

app.get("/", (_req, res) => res.json({
  name: "AI Bridge Next",
  status: "running",
  endpoints: { chatgpt: "/mcp/chatgpt", claude: "/mcp/claude" },
  security: "Bearer token required"
}));
app.get("/health", (_req, res) => res.json({ ok: true }));
app.all("/mcp/chatgpt", auth, (req, res) => handleMcp(req, res, "chatgpt"));
app.all("/mcp/claude", auth, (req, res) => handleMcp(req, res, "claude"));

app.listen(PORT, "0.0.0.0", () => console.log("AI Bridge Next listening on " + PORT));