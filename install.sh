#!/bin/bash
#
# iCloud Personal Assistant for Claude Desktop
# One-click installer script
# v1.0.1 - Fixed curl | bash compatibility

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
WORKER_URL="https://apple-calendar-mcp.jeremy-caf.workers.dev"
CLIENT_PATH="/tmp/icloud-mcp-client.py"
CONFIG_PATH="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
REPO_URL="https://raw.githubusercontent.com/jersilb1400/icloud-mcp/main"

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║                                                              ║${NC}"
echo -e "${BLUE}║     ${GREEN}iCloud Personal Assistant for Claude Desktop${BLUE}          ║${NC}"
echo -e "${BLUE}║                                                              ║${NC}"
echo -e "${BLUE}║     📅 Calendar  👥 Contacts  📧 Email                       ║${NC}"
echo -e "${BLUE}║                                                              ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Check for macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo -e "${RED}Error: This installer only works on macOS${NC}"
    exit 1
fi

# Check for Claude Desktop
if [ ! -d "$HOME/Library/Application Support/Claude" ]; then
    echo -e "${RED}Error: Claude Desktop doesn't appear to be installed${NC}"
    echo "Please install Claude Desktop first from: https://claude.ai/download"
    exit 1
fi

echo -e "${GREEN}✓${NC} Claude Desktop detected"

# Download the MCP client
echo ""
echo -e "${YELLOW}Downloading MCP client...${NC}"

if [ -f "icloud-mcp-client.py" ]; then
    # Running from cloned repo
    cp icloud-mcp-client.py "$CLIENT_PATH"
else
    # Download from GitHub
    curl -sSL "$REPO_URL/icloud-mcp-client.py" -o "$CLIENT_PATH"
fi

chmod +x "$CLIENT_PATH"
echo -e "${GREEN}✓${NC} MCP client installed to $CLIENT_PATH"

# Get iCloud credentials
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}iCloud Configuration${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo "You'll need:"
echo "  1. Your iCloud email address (@icloud.com, @me.com, or @mac.com)"
echo "  2. An app-specific password from https://appleid.apple.com"
echo ""
echo -e "${YELLOW}To create an app-specific password:${NC}"
echo "  1. Go to https://appleid.apple.com"
echo "  2. Sign in → Security → App-Specific Passwords"
echo "  3. Generate a new password named 'Claude iCloud'"
echo ""

# Read from /dev/tty to work with curl | bash
exec 3</dev/tty
printf "Enter your iCloud email address: "
read ICLOUD_USERNAME <&3
printf "Enter your app-specific password: "
stty -echo
read ICLOUD_PASSWORD <&3
stty echo
exec 3<&-
echo ""

# Validate inputs
if [ -z "$ICLOUD_USERNAME" ] || [ -z "$ICLOUD_PASSWORD" ]; then
    echo -e "${RED}Error: Both email and password are required${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} Credentials received"

# Create or update Claude Desktop config
echo ""
echo -e "${YELLOW}Configuring Claude Desktop...${NC}"

# Create config directory if it doesn't exist
mkdir -p "$(dirname "$CONFIG_PATH")"

# Check if config exists and has content
if [ -f "$CONFIG_PATH" ] && [ -s "$CONFIG_PATH" ]; then
    # Backup existing config
    cp "$CONFIG_PATH" "${CONFIG_PATH}.backup"
    echo -e "${GREEN}✓${NC} Backed up existing config to ${CONFIG_PATH}.backup"
    
    # Check if apple-icloud already exists
    if grep -q "apple-icloud" "$CONFIG_PATH"; then
        echo -e "${YELLOW}Updating existing iCloud configuration...${NC}"
        # Use Python to update the JSON properly
        python3 << EOF
import json

config_path = "$CONFIG_PATH"
with open(config_path, 'r') as f:
    config = json.load(f)

config['mcpServers'] = config.get('mcpServers', {})
config['mcpServers']['apple-icloud'] = {
    "command": "/usr/bin/python3",
    "args": ["$CLIENT_PATH"],
    "env": {
        "WORKER_URL": "$WORKER_URL",
        "ICLOUD_USERNAME": "$ICLOUD_USERNAME",
        "ICLOUD_PASSWORD": "$ICLOUD_PASSWORD"
    }
}

with open(config_path, 'w') as f:
    json.dump(config, f, indent=2)
EOF
    else
        echo -e "${YELLOW}Adding iCloud to existing configuration...${NC}"
        # Use Python to add to existing config
        python3 << EOF
import json

config_path = "$CONFIG_PATH"
with open(config_path, 'r') as f:
    config = json.load(f)

config['mcpServers'] = config.get('mcpServers', {})
config['mcpServers']['apple-icloud'] = {
    "command": "/usr/bin/python3",
    "args": ["$CLIENT_PATH"],
    "env": {
        "WORKER_URL": "$WORKER_URL",
        "ICLOUD_USERNAME": "$ICLOUD_USERNAME",
        "ICLOUD_PASSWORD": "$ICLOUD_PASSWORD"
    }
}

with open(config_path, 'w') as f:
    json.dump(config, f, indent=2)
EOF
    fi
else
    # Create new config
    echo -e "${YELLOW}Creating new configuration...${NC}"
    cat > "$CONFIG_PATH" << EOF
{
  "mcpServers": {
    "apple-icloud": {
      "command": "/usr/bin/python3",
      "args": ["$CLIENT_PATH"],
      "env": {
        "WORKER_URL": "$WORKER_URL",
        "ICLOUD_USERNAME": "$ICLOUD_USERNAME",
        "ICLOUD_PASSWORD": "$ICLOUD_PASSWORD"
      }
    }
  }
}
EOF
fi

echo -e "${GREEN}✓${NC} Claude Desktop configured"

# Test the connection
echo ""
echo -e "${YELLOW}Testing connection to iCloud...${NC}"

TEST_RESULT=$(curl -s -X POST "$WORKER_URL/mcp" \
    -H "Content-Type: application/json" \
    -d "{\"method\":\"call_tool\",\"params\":{\"name\":\"get_calendars\",\"arguments\":{\"username\":\"$ICLOUD_USERNAME\",\"password\":\"$ICLOUD_PASSWORD\"}}}" \
    --max-time 30 2>/dev/null || echo '{"error":"Connection failed"}')

if echo "$TEST_RESULT" | grep -q "error"; then
    if echo "$TEST_RESULT" | grep -q "401\|Authentication"; then
        echo -e "${RED}✗${NC} Authentication failed"
        echo ""
        echo "Please verify:"
        echo "  1. Your iCloud email is correct"
        echo "  2. You're using an app-specific password (not your Apple ID password)"
        echo "  3. Two-factor authentication is enabled on your Apple account"
        echo ""
        echo "You can re-run this installer to try again."
    else
        echo -e "${YELLOW}⚠${NC} Could not verify connection (this may be okay)"
    fi
else
    echo -e "${GREEN}✓${NC} Successfully connected to iCloud!"
fi

# Done!
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}Installation Complete!${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Quit Claude Desktop completely (Cmd+Q)"
echo "  2. Reopen Claude Desktop"
echo "  3. Try asking: \"Show my calendars\" or \"Check my inbox\""
echo ""
echo -e "${BLUE}Available commands:${NC}"
echo "  📅 Calendar: \"Show my calendars\", \"What's on my schedule today?\""
echo "  👥 Contacts: \"Show my contacts\", \"Search for John\""
echo "  📧 Email:    \"Show my last 10 emails\", \"Check my inbox\""
echo ""
echo -e "${YELLOW}Need help?${NC} Visit: https://github.com/jersilb1400/icloud-mcp"
echo ""
