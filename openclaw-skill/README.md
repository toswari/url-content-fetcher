# OpenClaw Skill - URL Content Fetcher

A token-efficient URL content fetching skill that converts HTML to clean markdown by removing JavaScript, styles, and other non-essential elements.

## Overview

OpenClaw Skill is designed for AI assistants and LLM workflows where token efficiency is critical. It fetches web content and converts it to clean markdown, significantly reducing token usage while preserving the essential content.

## Features

- **Token Efficient**: Removes JavaScript, CSS, iframes, forms, and other non-content elements
- **Clean Markdown Output**: Produces well-formatted markdown ready for LLM consumption
- **Batch Processing**: Fetch multiple URLs from a file
- **Multiple Output Formats**: JSON, markdown, or content-only
- **Configurable**: Timeout, output directory, and verbose mode options

## Installation

The OpenClaw Skill requires the URL Content Fetcher API service to be running.

### Option 1: Run with Docker (Recommended)

```bash
# From the parent directory
../install-docker.sh
```

### Option 2: Run Locally

```bash
# From the parent directory
../start-service.sh
```

## Usage

### Single URL Fetch

```bash
# Fetch and output to stdout
./openclaw-skill.sh -u https://example.com

# Fetch and save to file
./openclaw-skill.sh -u https://example.com -o output.md

# Fetch with custom timeout
./openclaw-skill.sh -u https://example.com -t 60

# Get JSON response
./openclaw-skill.sh -u https://example.com -f json
```

### Batch URL Fetch

Create a file with URLs (one per line):

```
# urls.txt
https://example.com
https://example.org
https://www.python.org
```

Then run:

```bash
./openclaw-skill.sh -b urls.txt -d ./results
```

### Output Formats

| Format | Endpoint | Use Case |
|--------|----------|----------|
| `markdown` | `/fetch/markdown` | Default, clean markdown output |
| `json` | `/fetch` | Full response with metadata |
| `content` | `/fetch/content` | Alternative markdown content-type |

## Options

| Option | Description | Default |
|--------|-------------|---------|
| `-u, --url URL` | The URL to fetch | (required) |
| `-o, --output FILE` | Output file | stdout |
| `-d, --output-dir DIR` | Output directory for batch mode | ./output |
| `-f, --format FORMAT` | Output format: json, markdown, content | markdown |
| `-t, --timeout SECONDS` | Request timeout | 30 |
| `-b, --batch FILE` | Batch mode file | - |
| `-v, --verbose` | Verbose output | false |
| `-h, --help` | Show help | - |

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `API_HOST` | localhost | API host |
| `API_PORT` | 8086 | API port |

## Examples

### Basic Usage

```bash
# Fetch a documentation page
./openclaw-skill.sh -u https://docs.python.org/3/tutorial/index.html

# Save output to file
./openclaw-skill.sh -u https://github.com/trending -o github-trending.md

# Verbose mode
./openclaw-skill.sh -u https://example.com -v
```

### Batch Processing

```bash
# Create URLs file
cat > docs.txt << EOF
https://fastapi.tiangolo.com/tutorial/
https://docs.python.org/3/tutorial/
https://react.dev/learn
EOF

# Fetch all URLs
./openclaw-skill.sh -b docs.txt -d ./docs-output
```

## HTML Cleaning

The following elements are removed to save tokens:

| Element Type | Tags Removed |
|--------------|--------------|
| JavaScript | `<script>`, `<noscript>` |
| Styles | `<style>` |
| Embedded Content | `<iframe>`, `<object>`, `<embed>` |
| Forms | `<form>` |
| Metadata | `<link>`, `<meta>` |
| Graphics | `<svg>`, `<canvas>` |
| Media | `<video>`, `<audio>` |

Additionally removed:
- All event handler attributes (`onclick`, `onmouseover`, etc.)
- All `data-*` attributes on images

## Token Savings Example

| Content Type | Original HTML | Clean Markdown | Savings |
|--------------|---------------|----------------|---------|
| Documentation | ~50,000 tokens | ~5,000 tokens | 90% |
| News Article | ~30,000 tokens | ~3,000 tokens | 90% |
| Blog Post | ~25,000 tokens | ~2,500 tokens | 90% |

*Actual savings vary based on content complexity and HTML structure.*

## Troubleshooting

### API Not Available

```
Error: API is not available at http://localhost:8086
```

Make sure the URL Content Fetcher service is running:
```bash
# Check if service is running
curl http://localhost:8086/

# Start with Docker
../install-docker.sh

# Or start locally
../start-service.sh
```

### URL Fetch Failed

```
Error: Failed to fetch https://example.com (HTTP 403)
```

Some websites block automated requests. Try:
- Adding a delay between requests in batch mode
- Using a different User-Agent (requires API modification)
- Checking if the URL is accessible from your network

## License

MIT License