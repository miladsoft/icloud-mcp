#!/bin/bash
#
# iCloud Personal Assistant - Uninstaller
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

CLIENT_PATH="/tmp/icloud-mcp-client.py"
CONFIG_PATH="$HOME/Library/Application Support/Claude/claude_desktop_config.json"

echo ""
echo -e "${YELLOW}Uninstalling iCloud Personal Assistant...${NC}"
echo ""

# Remove MCP client
if [ -f "$CLIENT_PATH" ]; then
    rm "$CLIENT_PATH"
    echo -e "${GREEN}✓${NC} Removed MCP client"
else
    echo -e "${YELLOW}⚠${NC} MCP client not found (already removed?)"
fi

# Remove from Claude Desktop config
if [ -f "$CONFIG_PATH" ]; then
    if grep -q "apple-icloud" "$CONFIG_PATH"; then
        # Use Python to safely remove from JSON
        python3 << 'EOF'
import json
import os

config_path = os.path.expanduser("~/Library/Application Support/Claude/claude_desktop_config.json")

try:
    with open(config_path, 'r') as f:
        config = json.load(f)
    
    if 'mcpServers' in config and 'apple-icloud' in config['mcpServers']:
        del config['mcpServers']['apple-icloud']
        
        with open(config_path, 'w') as f:
            json.dump(config, f, indent=2)
        
        print("Removed from Claude Desktop config")
except Exception as e:
    print(f"Warning: Could not update config: {e}")
EOF
        echo -e "${GREEN}✓${NC} Removed from Claude Desktop configuration"
    else
        echo -e "${YELLOW}⚠${NC} iCloud not found in Claude Desktop config"
    fi
fi

echo ""
echo -e "${GREEN}Uninstall complete!${NC}"
echo ""
echo "Please restart Claude Desktop for changes to take effect."
echo ""
