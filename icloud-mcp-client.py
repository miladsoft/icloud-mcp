#!/usr/bin/env python3
"""
iCloud Personal Assistant - MCP Client for Claude Desktop
Connects Claude to your iCloud Calendar, Contacts, and Email

Version: 1.0.0
License: MIT
"""

import sys
import json
import os
import urllib.request
import urllib.error

def log(msg):
    """Log to stderr for debugging"""
    print(f"[iCloud-MCP] {msg}", file=sys.stderr)

class iCloudMCPClient:
    """MCP Client that bridges Claude Desktop to iCloud services"""
    
    def __init__(self, worker_url: str, username: str, password: str):
        self.worker_url = worker_url.rstrip('/')
        self.username = username
        self.password = password

    def _post(self, endpoint: str, data: dict) -> dict:
        """Make HTTP POST request to the worker"""
        url = f"{self.worker_url}{endpoint}"
        json_data = json.dumps(data).encode('utf-8')
        
        req = urllib.request.Request(
            url,
            data=json_data,
            headers={'Content-Type': 'application/json'},
            method='POST'
        )
        
        try:
            with urllib.request.urlopen(req, timeout=120) as response:
                return json.loads(response.read().decode('utf-8'))
        except urllib.error.HTTPError as e:
            error_body = e.read().decode('utf-8') if e.fp else str(e)
            log(f"HTTP error: {e.code} - {error_body}")
            return {"error": f"HTTP {e.code}: {error_body}"}
        except urllib.error.URLError as e:
            log(f"URL error: {e.reason}")
            return {"error": str(e.reason)}
        except Exception as e:
            log(f"Request error: {e}")
            return {"error": str(e)}

    def call_tool(self, tool_name: str, arguments: dict) -> dict:
        """Call a tool on the MCP server"""
        # Inject credentials
        arguments['username'] = self.username
        arguments['password'] = self.password

        payload = {
            "method": "call_tool",
            "params": {"name": tool_name, "arguments": arguments},
            "jsonrpc": "2.0",
            "id": 1
        }
        return self._post("/mcp", payload)

    def list_tools(self) -> dict:
        """Get available tools from the server"""
        payload = {
            "method": "list_tools",
            "params": {},
            "jsonrpc": "2.0",
            "id": 0
        }
        return self._post("/mcp", payload)


def handle_request(client: iCloudMCPClient, request: dict) -> dict:
    """Handle incoming MCP requests from Claude Desktop"""
    method = request.get("method")
    params = request.get("params", {})
    request_id = request.get("id")

    response = {"jsonrpc": "2.0", "id": request_id}

    try:
        if method == "initialize":
            log("Initializing iCloud MCP connection...")
            response["result"] = {
                "protocolVersion": "2024-11-05",
                "capabilities": {"tools": {}},
                "serverInfo": {
                    "name": "icloud-personal-assistant",
                    "version": "1.0.0"
                }
            }
            
        elif method == "notifications/initialized":
            log("Claude Desktop connected successfully")
            return None  # No response for notifications
            
        elif method == "tools/list":
            log("Fetching available tools...")
            result = client.list_tools()
            response["result"] = {"tools": result.get("tools", [])}
            
        elif method == "tools/call":
            tool_name = params.get("name")
            arguments = params.get("arguments", {})
            log(f"Calling tool: {tool_name}")
            result = client.call_tool(tool_name, arguments)
            
            # Format response for Claude
            if "error" in result:
                response["result"] = {
                    "content": [{"type": "text", "text": f"Error: {result['error']}"}]
                }
            else:
                response["result"] = {
                    "content": [{"type": "text", "text": json.dumps(result, indent=2)}]
                }
        else:
            log(f"Unknown method: {method}")
            response["error"] = {"code": -32601, "message": f"Method not found: {method}"}
            
    except Exception as e:
        log(f"Error handling {method}: {e}")
        response["error"] = {"code": -32000, "message": str(e)}

    return response


def main():
    """Main entry point - reads from stdin, writes to stdout"""
    
    # Get configuration from environment
    worker_url = os.environ.get('WORKER_URL')
    username = os.environ.get('ICLOUD_USERNAME')
    password = os.environ.get('ICLOUD_PASSWORD')

    # Validate configuration
    if not worker_url:
        log("ERROR: WORKER_URL environment variable not set")
        sys.exit(1)
    if not username:
        log("ERROR: ICLOUD_USERNAME environment variable not set")
        sys.exit(1)
    if not password:
        log("ERROR: ICLOUD_PASSWORD environment variable not set")
        sys.exit(1)

    # Initialize client
    client = iCloudMCPClient(worker_url, username, password)
    log(f"iCloud MCP Client started")
    log(f"Connected to: {worker_url}")

    # Main loop - process JSON-RPC messages from stdin
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue

        try:
            request = json.loads(line)
            log(f"← Received: {request.get('method')}")
            
            response = handle_request(client, request)
            
            if response:  # Notifications don't need responses
                sys.stdout.write(json.dumps(response) + "\n")
                sys.stdout.flush()
                log(f"→ Sent response for: {request.get('method')}")
                
        except json.JSONDecodeError as e:
            log(f"JSON parse error: {e}")
            error_response = {
                "jsonrpc": "2.0",
                "id": None,
                "error": {"code": -32700, "message": "Parse error"}
            }
            sys.stdout.write(json.dumps(error_response) + "\n")
            sys.stdout.flush()
        except Exception as e:
            log(f"Unexpected error: {e}")

    log("Connection closed")


if __name__ == "__main__":
    main()
