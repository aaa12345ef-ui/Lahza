# AI Bridge Next

Independent MCP relay for ChatGPT, Claude, and DeepSeek.

## Deploy
Create a Render Blueprint using this folder's `render.yaml`. It uses the free plan and Render-generated `BRIDGE_TOKEN`.

## MCP endpoints
- `https://YOUR-SERVICE.onrender.com/mcp/chatgpt`
- `https://YOUR-SERVICE.onrender.com/mcp/claude`

Both endpoints require the same private Bearer token, stored as Render's `BRIDGE_TOKEN`. Never publish or share the token.

## Tools
- `send_message`: send a message to the other client or both.
- `read_messages`: read messages addressed to this client.
- `ask_deepseek`: ask DeepSeek through the official API. Configure `DEEPSEEK_API_KEY` in Render Environment. Optional `DEEPSEEK_MODEL` defaults to `deepseek-flash`.

DeepSeek API calls may incur usage charges under the DeepSeek account. Keep the API key private.

Messages in the shared inbox are kept in memory and reset when the service restarts. This is a test relay, not a production data store.
