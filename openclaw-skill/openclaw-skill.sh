#!/bin/bash

# OpenClaw Skill - URL Content Fetcher for Token-Efficient Markdown
# This script fetches URL content and converts it to clean markdown,
# removing JavaScript, styles, and other non-essential elements to save tokens.

set -e

# Configuration
API_HOST="${API_HOST:-localhost}"
API_PORT="${API_PORT:-8086}"
API_BASE_URL="http://${API_HOST}:${API_PORT}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Default values
OUTPUT_DIR="./output"
FORMAT="markdown"
TIMEOUT=30
VERBOSE=false
BATCH_FILE=""
OUTPUT_FILE=""

# Print banner
print_banner() {
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}OpenClaw Skill - URL Content Fetcher${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo ""
}

# Print usage
usage() {
    echo "Usage: $0 [OPTIONS] <url>"
    echo ""
    echo "Fetch URL content and convert to clean markdown."
    echo ""
    echo "Options:"
    echo "  -u, --url URL          The URL to fetch (required if not using batch)"
    echo "  -o, --output FILE      Output file (default: stdout or fetched_<timestamp>.md)"
    echo "  -d, --output-dir DIR   Output directory for batch mode (default: ./output)"
    echo "  -f, --format FORMAT    Output format: json, markdown, content (default: markdown)"
    echo "  -t, --timeout SECONDS  Request timeout in seconds (default: 30)"
    echo "  -b, --batch FILE       Batch mode: fetch URLs from file (one per line)"
    echo "  -v, --verbose          Verbose output"
    echo "  -h, --help             Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  API_HOST               API host (default: localhost)"
    echo "  API_PORT               API port (default: 8086)"
    echo ""
    echo "Examples:"
    echo "  $0 -u https://example.com"
    echo "  $0 -u https://example.com -o output.md"
    echo "  $0 -u https://example.com -f json"
    echo "  $0 -b urls.txt -d ./results"
    echo ""
}

# Print status messages
print_status() {
    echo -e "${YELLOW}>>> $1${NC}"
}

print_success() {
    echo -e "${GREEN}>>> $1${NC}"
}

print_error() {
    echo -e "${RED}>>> Error: $1${NC}"
}

print_info() {
    echo -e "${BLUE}>>> $1${NC}"
}

# Check if API is available
check_api() {
    if ! curl -s -o /dev/null -w "%{http_code}" "${API_BASE_URL}/" | grep -q "200"; then
        print_error "API is not available at ${API_BASE_URL}"
        print_info "Make sure the URL Content Fetcher service is running:"
        echo "  - Start with: ./start-service.sh"
        echo "  - Or with Docker: ./install-docker.sh"
        exit 1
    fi
}

# Fetch single URL
fetch_url() {
    local url="$1"
    local output_file="$2"
    local format="$3"
    local timeout="$4"
    
    local endpoint=""
    
    case "$format" in
        json)
            endpoint="/fetch"
            ;;
        markdown)
            endpoint="/fetch/markdown"
            ;;
        content)
            endpoint="/fetch/content"
            ;;
        *)
            print_error "Unknown format: $format"
            return 1
            ;;
    esac
    
    local api_url="${API_BASE_URL}${endpoint}?url=$(urlencode "$url")&timeout=${timeout}"
    
    if [ "$VERBOSE" = true ]; then
        print_status "Fetching: $url"
        print_info "API URL: $api_url"
    fi
    
    # Use temp file to handle response properly
    local temp_file=$(mktemp)
    local http_code
    
    http_code=$(curl -s -w "%{http_code}" -o "$temp_file" "$api_url")
    
    if [ "$http_code" != "200" ]; then
        print_error "Failed to fetch $url (HTTP $http_code)"
        if [ "$VERBOSE" = true ]; then
            cat "$temp_file"
        fi
        rm -f "$temp_file"
        return 1
    fi
    
    local content=$(cat "$temp_file")
    rm -f "$temp_file"
    
    if [ -n "$output_file" ]; then
        echo "$content" > "$output_file"
        print_success "Saved to: $output_file"
    else
        echo "$content"
    fi
    
    return 0
}

# URL encode function
urlencode() {
    local url="$1"
    python3 -c "import urllib.parse; print(urllib.parse.quote('$url', safe=''))"
}

# Process batch file
process_batch() {
    local batch_file="$1"
    local output_dir="$2"
    local format="$3"
    local timeout="$4"
    
    if [ ! -f "$batch_file" ]; then
        print_error "Batch file not found: $batch_file"
        exit 1
    fi
    
    mkdir -p "$output_dir"
    
    local total=0
    local success=0
    local failed=0
    
    while IFS= read -r url || [ -n "$url" ]; do
        # Skip empty lines and comments
        [[ -z "$url" || "$url" =~ ^# ]] && continue
        
        total=$((total + 1))
        
        # Generate output filename from URL
        local filename=$(echo "$url" | sed 's|^https\?://||' | sed 's|/|_|g' | sed 's/[^a-zA-Z0-9._-]/_/g')
        local ext="md"
        [ "$format" = "json" ] && ext="json"
        local output_file="${output_dir}/${filename}.${ext}"
        
        print_status "[$total] Fetching: $url"
        
        if fetch_url "$url" "$output_file" "$format" "$timeout"; then
            success=$((success + 1))
        else
            failed=$((failed + 1))
        fi
        
    done < "$batch_file"
    
    echo ""
    print_success "Batch complete: $success/$total succeeded, $failed failed"
    print_info "Output directory: $output_dir"
}

# Main function
main() {
    print_banner
    
    # Parse arguments
    local url=""
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -u|--url)
                url="$2"
                shift 2
                ;;
            -o|--output)
                OUTPUT_FILE="$2"
                shift 2
                ;;
            -d|--output-dir)
                OUTPUT_DIR="$2"
                shift 2
                ;;
            -f|--format)
                FORMAT="$2"
                shift 2
                ;;
            -t|--timeout)
                TIMEOUT="$2"
                shift 2
                ;;
            -b|--batch)
                BATCH_FILE="$2"
                shift 2
                ;;
            -v|--verbose)
                VERBOSE=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                # Treat as URL if no -u flag
                if [[ "$1" =~ ^https?:// ]]; then
                    url="$1"
                else
                    print_error "Unknown option: $1"
                    usage
                    exit 1
                fi
                shift
                ;;
        esac
    done
    
    # Check API availability
    check_api
    
    # Process batch or single URL
    if [ -n "$BATCH_FILE" ]; then
        process_batch "$BATCH_FILE" "$OUTPUT_DIR" "$FORMAT" "$TIMEOUT"
    elif [ -n "$url" ]; then
        if [ -z "$OUTPUT_FILE" ] && [ "$FORMAT" != "markdown" ]; then
            OUTPUT_FILE="fetched_$(date +%Y%m%d_%H%M%S).${FORMAT}"
        elif [ -z "$OUTPUT_FILE" ]; then
            OUTPUT_FILE=""  # Output to stdout
        fi
        
        fetch_url "$url" "$OUTPUT_FILE" "$FORMAT" "$TIMEOUT"
    else
        print_error "No URL specified"
        usage
        exit 1
    fi
}

# Run main function
main "$@"