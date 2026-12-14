import express from "express";
import { randomUUID, timingSafeEqual } from "node:crypto";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/streamableHttp.js";
import { z } from "zod";

const app = express();
app.use(express.json({ limit: "256kb" }));

const PORT = Number(process.env.PORT || 3000);
const BRIDGE_TOKEN = process.env.BRIDGE_TOKEN;
const MAX_MESSAGES = Number(process.env.MAX_MESSAGES || 500);

if (!BRIDGE_TOKEN || BRIDGE_TOKEN.length < 24) {
  console.error("Set BRIDGE_TOKEN to a random secret of at least 24 characters.");
  process.exit(1);
}

const messages = [];
let nextId = 1;
const sessions = new Map();

function safeTokenEqual(a, b) {
  const left = Buffer.from(a);
  const right = Buffer.from(b);
  return left.length === right.length && timingSafeEqual(left, right);
}

function authenticate(req, res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!token || !safeTokenEqual(token, BRIDGE_TOKEN)) {
    return res.status(401).json({ error: "Unauthorized" });
  }
  next();
}

function createMcpServer(clientName) {
  const server = new McpServer({
    name: `ai-bridge-${clientName}`,
    version: "1.0.0"
  });

  server.tool(
    "send_message",
    "Send a text message to the other AI client through the shared bridge.",
    {
      message: z.string().min(1).max(10000),
      from: z.enum(["chatgpt", "claude"]).default(clientName),
      to: z.enum(["chatgpt", "claude", "both"]).default("both")
    },
    async ({ message, from, to }) => {
      const item = {
        id: nextId++,
        from,
        to,
        message,
        createdAt: new Date().toISOString()
      };
      messages.push(item);
      while (messages.length > MAX_MESSAGES) messages.shift();
      return {
        content: [{ type: "text", text: JSON.stringify(item) }]
      };
    }
  );

  server.tool(
    "read_messages",
    "Read messages addressed to this client, or messages sent to both clients.",
    {
      after_id: z.number().int().min(0).default(0),
      limit: z.number().int().min(1).max(100).default(30)
    },
    async ({ after_id, limit }) => {
      const found = messages
        .filter((m) => m.id > after_id && (m.to === clientName || m.to === "both"))
        .slice(-limit);
      return {
        content: [{ type: "text", text: JSON.stringify(found) }]
      };
    }
  );

  return server;
}

async function handleMcp(req, res, clientName) {
  try {
    let transport;
    const sessionId = req.headers["mcp-session-id"];

    if (sessionId) {
      const entry = sessions.get(sessionId);
      if (!entry || entry.clientName !== clientName) {
        return res.status(404).json({ error: "Unknown MCP session" });
      }
      transport = entry.transport;
    } else {
      if (req.method !== "POST") {
        return res.status(400).json({ error: "A new MCP session must start with POST" });
      }
      transport = new StreamableHTTPServerTransport({
        sessionIdGenerator: () => randomUUID(),
        onsessioninitialized: (id) => sessions.set(id, { transport, clientName })
      });
      transport.onclose = () => {
        const id = transport.sessionId;
        if (id) sessions.delete(id);
      };
      const server = createMcpServer(clientName);
      await server.connect(transport);
    }

    await transport.handleRequest(req, res, req.body);
  } catch (error) {
    console.error("MCP request failed:", error);
    if (!res.headersSent) res.status(500).json({ error: "MCP request failed" });
  }
}

app.get("/", (_req, res) => {
  res.json({
    name: "AI Bridge",
    status: "running",
    endpoints: ["/mcp/chatgpt", "/mcp/claude"],
    note: "MCP endpoints require a Bearer token."
  });
});

app.get("/health", (_req, res) => res.json({ ok: true }));

app.all("/mcp/chatgpt", authenticate, (req, res) => handleMcp(req, res, "chatgpt"));
app.all("/mcp/claude", authenticate, (req, res) => handleMcp(req, res, "claude"));

app.listen(PORT, "0.0.0.0", () => {
  console.log(`AI Bridge listening on port ${PORT}`);
});
