#!/bin/bash

# URL Content Fetcher - Test Script
# Fetch a URL and save it as a markdown file

API_HOST="${API_HOST:-localhost}"
API_PORT="${API_PORT:-8086}"
BASE_URL="http://${API_HOST}:${API_PORT}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Usage function
usage() {
    echo "Usage: $0 [OPTIONS] <URL>"
    echo ""
    echo "Fetch a URL and save it as a markdown file."
    echo ""
    echo "Options:"
    echo "  -u, --url <URL>       The URL to fetch (required)"
    echo "  -o, --output <FILE>   Output markdown file (default: fetched_<timestamp>.md)"
    echo "  -t, --timeout <SEC>   Request timeout in seconds (default: 30)"
    echo "  -f, --format <FMT>    Response format: json, markdown, content (default: markdown)"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 -u https://example.com"
    echo "  $0 -u https://example.com -o output.md"
    echo "  $0 -u https://example.com -f json"
    echo "  $0 https://example.com"
    echo ""
    exit 1
}

# Default values
URL=""
OUTPUT_FILE="fetched_$(date +%Y%m%d_%H%M%S).md"
TIMEOUT=30
FORMAT="markdown"

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--url)
            URL="$2"
            shift 2
            ;;
        -o|--output)
            OUTPUT_FILE="$2"
            shift 2
            ;;
        -t|--timeout)
            TIMEOUT="$2"
            shift 2
            ;;
        -f|--format)
            FORMAT="$2"
            shift 2
            ;;
        -h|--help)
            usage
            ;;
        *)
            # If no flag, assume it's the URL
            if [ -z "$URL" ]; then
                URL="$1"
            else
                echo -e "${RED}Unknown option: $1${NC}"
                usage
            fi
            shift
            ;;
    esac
done

# Check if URL is provided
if [ -z "$URL" ]; then
    echo -e "${RED}Error: URL is required${NC}"
    usage
fi

# Determine endpoint based on format
case $FORMAT in
    json)
        ENDPOINT="/fetch"
        CONTENT_TYPE="application/json"
        ;;
    markdown|md)
        ENDPOINT="/fetch/markdown"
        CONTENT_TYPE="text/markdown"
        ;;
    content)
        ENDPOINT="/fetch/content"
        CONTENT_TYPE="application/markdown"
        ;;
    *)
        echo -e "${RED}Error: Unknown format '$FORMAT'. Use: json, markdown, or content${NC}"
        exit 1
        ;;
esac

echo "========================================"
echo "URL Content Fetcher - Test"
echo "========================================"
echo "URL:      $URL"
echo "Output:   $OUTPUT_FILE"
echo "Format:   $FORMAT"
echo "Timeout:  ${TIMEOUT}s"
echo "Endpoint: $ENDPOINT"
echo "========================================"

# Build the request
if [ "$FORMAT" = "json" ]; then
    # POST request with JSON body for JSON format
    RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "${BASE_URL}${ENDPOINT}" \
        -H "Content-Type: application/json" \
        -d "{\"url\": \"$URL\", \"timeout\": $TIMEOUT}")
else
    # GET request for markdown formats
    RESPONSE=$(curl -s -w "\n%{http_code}" "${BASE_URL}${ENDPOINT}?url=$(echo $URL | sed 's/&/%26/g')&timeout=$TIMEOUT")
fi

# Extract HTTP code and body
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | sed '$d')

echo ""

# Check response
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}Success! HTTP $HTTP_CODE${NC}"
    
    if [ "$FORMAT" = "json" ]; then
        # Save JSON response
        echo "$BODY" | jq '.' > "$OUTPUT_FILE"
        echo "Saved JSON response to: $OUTPUT_FILE"
        
        # Display summary
        echo ""
        echo "Response summary:"
        echo "  URL: $(echo "$BODY" | jq -r '.url')"
        echo "  Status: $(echo "$BODY" | jq -r '.status_code')"
        echo "  Success: $(echo "$BODY" | jq -r '.success')"
        echo "  Markdown length: $(echo "$BODY" | jq -r '.markdown | length') characters"
    else
        # Save markdown response
        echo "$BODY" > "$OUTPUT_FILE"
        echo "Saved markdown to: $OUTPUT_FILE"
        
        # Display preview (first 20 lines)
        echo ""
        echo "Preview (first 20 lines):"
        echo "----------------------------------------"
        echo "$BODY" | head -n 20
        echo "----------------------------------------"
        
        # Count lines
        LINES=$(echo "$BODY" | wc -l)
        echo "Total lines: $LINES"
    fi
else
    echo -e "${RED}Failed! HTTP $HTTP_CODE${NC}"
    echo "Error response:"
    echo "$BODY" | jq '.' 2>/dev/null || echo "$BODY"
    exit 1
fi

echo "========================================"