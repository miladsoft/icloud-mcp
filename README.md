# iCloud Personal Assistant for Claude Desktop

Connect Claude Desktop to your iCloud account for seamless access to your Calendar, Contacts, and Email.

![Claude + iCloud](https://img.shields.io/badge/Claude-iCloud-blue?style=for-the-badge)
![macOS](https://img.shields.io/badge/macOS-Compatible-green?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge)

## Features

| Feature | Description |
|---------|-------------|
| 📅 **Calendar** | View calendars, get events, create new events |
| 👥 **Contacts** | Browse and search your iCloud contacts |
| 📧 **Email** | Read emails from any folder, search messages |

## Quick Install (One Command)

```bash
curl -sSL https://raw.githubusercontent.com/jersilb1400/icloud-mcp/main/install.sh | bash
```

Or clone and run manually:

```bash
git clone https://github.com/jersilb1400/icloud-mcp.git
cd icloud-mcp
./install.sh
```

## Prerequisites

1. **macOS** with Claude Desktop installed
2. **Apple ID** with two-factor authentication enabled
3. **App-Specific Password** (see below)

## Getting an App-Specific Password

iCloud requires an app-specific password for third-party access:

1. Go to [appleid.apple.com](https://appleid.apple.com)
2. Sign in with your Apple ID
3. Navigate to **Sign-In and Security** → **App-Specific Passwords**
4. Click **Generate an app-specific password**
5. Name it "Claude iCloud" and click **Create**
6. Copy the password (format: `xxxx-xxxx-xxxx-xxxx`)

> ⚠️ **Important**: Use your `@icloud.com`, `@me.com`, or `@mac.com` email address for best compatibility.

## What You Can Do

After installation, ask Claude things like:

### Calendar
- "Show my calendars"
- "What's on my calendar this week?"
- "Create a meeting tomorrow at 2pm called 'Team Sync'"
- "Show events on my Work calendar for January"

### Contacts
- "Show my contacts"
- "Search for contacts named John"
- "Find Sarah's email address"

### Email
- "Show my last 10 emails"
- "Check my inbox"
- "Search for emails from Apple"
- "Show emails with 'invoice' in the subject"

## Manual Installation

If the install script doesn't work, follow these steps:

### 1. Download the MCP Client

```bash
curl -o /tmp/icloud-mcp-client.py https://raw.githubusercontent.com/jersilb1400/icloud-mcp/main/icloud-mcp-client.py
chmod +x /tmp/icloud-mcp-client.py
```

### 2. Configure Claude Desktop

Edit `~/Library/Application Support/Claude/claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "apple-icloud": {
      "command": "/usr/bin/python3",
      "args": ["/tmp/icloud-mcp-client.py"],
      "env": {
        "WORKER_URL": "https://apple-calendar-mcp.jeremy-caf.workers.dev",
        "ICLOUD_USERNAME": "your-email@icloud.com",
        "ICLOUD_PASSWORD": "your-app-specific-password"
      }
    }
  }
}
```

### 3. Restart Claude Desktop

Quit Claude Desktop completely (Cmd+Q) and reopen it.

## Troubleshooting

### "Server disconnected" error
- Make sure the Python client exists at `/tmp/icloud-mcp-client.py`
- Verify your iCloud credentials are correct
- Try regenerating your app-specific password

### Can't see calendars
- Verify you're using an iCloud email address
- Check that Calendar is enabled in your iCloud settings

### Email not working
- Email reading uses IMAP - ensure iCloud Mail is set up
- For best results, use your `@icloud.com` address

### Contacts empty
- Contacts must be synced to iCloud (not just on your phone)
- Check Settings → Contacts → Accounts on your iPhone

## Privacy & Security

- Your credentials are stored **only** on your local machine
- The MCP server communicates directly with iCloud's official APIs
- No data is stored on our servers
- All connections use HTTPS/TLS encryption

## Architecture

```
┌─────────────────┐     ┌──────────────────────┐     ┌────────────────┐
│ Claude Desktop  │────►│  Cloudflare Worker   │────►│ iCloud CalDAV  │
│                 │     │  (MCP Gateway)       │     │ (Calendar)     │
└─────────────────┘     │                      │     └────────────────┘
                        │                      │     ┌────────────────┐
                        │                      │────►│ iCloud CardDAV │
                        │                      │     │ (Contacts)     │
                        └──────────┬───────────┘     └────────────────┘
                                   │
                                   ▼
                        ┌──────────────────────┐     ┌────────────────┐
                        │  Email Service       │────►│ iCloud IMAP    │
                        │  (Render)            │     │ (Read Email)   │
                        └──────────────────────┘     └────────────────┘
```

## Uninstall

```bash
# Remove the MCP client
rm /tmp/icloud-mcp-client.py

# Remove from Claude Desktop config
# Edit ~/Library/Application Support/Claude/claude_desktop_config.json
# and remove the "apple-icloud" section
```

## Contributing

Contributions welcome! Please open an issue or PR on GitHub.

## License

MIT License - feel free to use, modify, and distribute.

## Credits

Built with ❤️ for the Claude community.

- [Model Context Protocol](https://modelcontextprotocol.io/)
- [Cloudflare Workers](https://workers.cloudflare.com/)
- [Render](https://render.com/)
