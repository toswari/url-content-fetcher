# URL Content Fetcher

A FastAPI-based service that fetches URL content, cleans it (removing JavaScript, styles, and tracking code), and converts it to markdown format.

## Features

- Fetch single URL via GET or POST
- Fetch multiple URLs in batch via POST
- Direct markdown output endpoints (`text/markdown` and `application/markdown` content-types)
- Convert HTML content to clean markdown
- **Removes all JavaScript, styles, iframes, and tracking code**
- Customizable timeout per request
- Detailed error handling
- Swagger/OpenAPI documentation

## Installation

```bash
pip install -r requirements.txt
```

## Running the Service

### Using Docker (recommended for production)
```bash
# Build and run using the install script
./install-docker.sh
```

### Using the start script (development)
```bash
./start-service.sh
```

### Manual start (development)
```bash
# Using uvicorn directly
uvicorn app.main:app --host 0.0.0.0 --port 8086 --reload

# Or run the main file
python -m app.main
```

### Environment Variables
| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | 8086 | Server port |
| `HOST` | 0.0.0.0 | Server host |

### Docker Environment Variables
| Variable | Default | Description |
|----------|---------|-------------|
| `DOCKER_IMAGE_NAME` | url-content-fetcher | Docker image name |
| `DOCKER_IMAGE_TAG` | latest | Docker image tag |
| `DOCKER_CONTAINER_NAME` | url-content-fetcher | Container name |
| `HOST_PORT` | 8086 | Host port mapping |
| `CONTAINER_PORT` | 8086 | Container port |

## API Endpoints

### GET `/`
Returns API information and available endpoints.

### GET `/fetch?url=<url>&timeout=30`
Fetch a single URL and return its content as markdown (JSON response).

**Parameters:**
- `url` (required): The URL to fetch
- `timeout` (optional): Request timeout in seconds (default: 30)

**Example:**
```bash
curl "http://localhost:8086/fetch?url=https://example.com"
```

### POST `/fetch`
Fetch a single URL and return its content as markdown (JSON response).

**Request Body:**
```json
{
  "url": "https://example.com",
  "timeout": 30
}
```

**Example:**
```bash
curl -X POST "http://localhost:8086/fetch" \
  -H "Content-Type: application/json" \
  -d '{"url": "https://example.com", "timeout": 30}'
```

### POST `/fetch/batch`
Fetch multiple URLs and return their content as markdown.

**Request Body:**
```json
{
  "urls": [
    "https://example.com",
    "https://example.org"
  ],
  "timeout": 30
}
```

**Example:**
```bash
curl -X POST "http://localhost:8086/fetch/batch" \
  -H "Content-Type: application/json" \
  -d '{"urls": ["https://example.com", "https://example.org"], "timeout": 30}'
```

### GET `/fetch/markdown?url=<url>&timeout=30`
Fetch a URL and return the content directly as markdown (`text/markdown` content-type).

**Example:**
```bash
curl "http://localhost:8086/fetch/markdown?url=https://example.com"
```

### POST `/fetch/markdown`
Fetch a URL and return the content directly as markdown (`text/markdown` content-type).

**Request Body:**
```json
{
  "url": "https://example.com",
  "timeout": 30
}
```

### GET `/fetch/content?url=<url>&timeout=30`
Fetch a URL and return the content with `application/markdown` content-type.

**Example:**
```bash
curl "http://localhost:8086/fetch/content?url=https://example.com"
```

### POST `/fetch/content`
Fetch a URL and return the content with `application/markdown` content-type.

**Request Body:**
```json
{
  "url": "https://example.com",
  "timeout": 30
}
```

## Response Format

### JSON Response (Single URL)
```json
{
  "url": "https://example.com",
  "markdown": "# Example Domain\n\nThis domain is for use in...",
  "status_code": 200,
  "success": true,
  "error": null
}
```

### JSON Response (Batch)
```json
{
  "results": [
    {
      "url": "https://example.com",
      "markdown": "# Example Domain\n\n...",
      "status_code": 200,
      "success": true,
      "error": null
    },
    {
      "url": "https://invalid-url.invalid",
      "markdown": "",
      "status_code": 0,
      "success": false,
      "error": "Request Error: ..."
    }
  ]
}
```

### Markdown Response
Plain text markdown content with `text/markdown` or `application/markdown` content-type.

## HTML Cleaning

The service uses BeautifulSoup to clean HTML before converting to markdown. The following elements are **removed**:

| Element Type | Tags Removed |
|--------------|--------------|
| JavaScript | `<script>`, `<noscript>` |
| Styles | `<style>` |
| Embedded Content | `<iframe>`, `<object>`, `<embed>` |
| Forms | `<form>` |
| Metadata | `<link>`, `<meta>` |
| Graphics | `<svg>`, `<canvas>` |
| Media | `<video>`, `<audio>` |

Additionally, the following **attributes are removed**:
- All event handlers (`onclick`, `onmouseover`, `onload`, etc.)
- All `data-*` attributes on images (potential tracking)

## Docker Deployment

### Building and Running with Docker

```bash
# Build and run using the install script (recommended)
./install-docker.sh

# Or manually build and run
docker build -t url-content-fetcher:latest .
docker run -d --name url-content-fetcher -p 8086:8086 url-content-fetcher:latest
```

### Custom Docker Configuration

```bash
# Custom image name and port
DOCKER_IMAGE_NAME=my-fetcher HOST_PORT=9000 ./install-docker.sh
```

### Docker Commands

```bash
# View logs
docker logs -f url-content-fetcher

# Stop container
docker stop url-content-fetcher

# Start container
docker start url-content-fetcher

# Restart container
docker restart url-content-fetcher

# Remove container
docker rm -f url-content-fetcher

# Remove image
docker rmi url-content-fetcher:latest
```

## OpenClaw Skill

For token-efficient URL fetching optimized for LLM workflows, use the OpenClaw Skill:

```bash
cd openclaw-skill

# Fetch single URL to stdout
./openclaw-skill.sh -u https://example.com

# Fetch and save to file
./openclaw-skill.sh -u https://example.com -o output.md

# Batch fetch from URLs file
./openclaw-skill.sh -b urls-example.txt -d ./results
```

**Features:**
- **90% Token Savings**: Removes JavaScript, CSS, iframes, forms, and tracking code
- **Batch Processing**: Fetch multiple URLs from a file
- **Multiple Formats**: JSON, markdown, or content-only output

See [openclaw-skill/README.md](openclaw-skill/README.md) for complete documentation.

## Scripts

### start-service.sh
Start the service with automatic port management.

```bash
# Start with default port (8086)
./start-service.sh

# Custom port
PORT=9000 ./start-service.sh

# Custom host and port
HOST=127.0.0.1 PORT=9000 ./start-service.sh
```

### test-fetch.sh
Fetch a URL and save it as a markdown file.

```bash
# Basic usage
./test-fetch.sh https://example.com

# Specify output file
./test-fetch.sh -u https://example.com -o output.md

# Custom timeout
./test-fetch.sh -u https://example.com -t 60

# Get JSON response
./test-fetch.sh -u https://example.com -f json

# Show help
./test-fetch.sh --help
```

**Options:**
| Option | Description | Default |
|--------|-------------|---------|
| `-u, --url` | The URL to fetch | (required) |
| `-o, --output` | Output markdown file | `fetched_<timestamp>.md` |
| `-t, --timeout` | Request timeout in seconds | 30 |
| `-f, --format` | Response format: json, markdown, content | markdown |

## API Documentation

Once the service is running, visit:

| Documentation | URL |
|---------------|-----|
| Swagger UI | http://localhost:8086/docs |
| ReDoc | http://localhost:8086/redoc |
| OpenAPI JSON (auto-generated) | http://localhost:8086/openapi.json |
| OpenAPI JSON (static) | http://localhost:8086/swagger/openapi.json |

## Dependencies

| Package | Version | Description |
|---------|---------|-------------|
| fastapi | 0.109.0 | Web framework |
| uvicorn | 0.27.0 | ASGI server |
| httpx | 0.26.0 | HTTP client |
| beautifulsoup4 | 4.12.3 | HTML parsing and cleaning |
| markdownify | 0.11.6 | HTML to markdown conversion |
| pydantic | 2.5.3 | Data validation |
| requests | 2.31.0 | HTTP library |