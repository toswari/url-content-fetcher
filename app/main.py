from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse, PlainTextResponse
from pydantic import BaseModel, HttpUrl
from typing import Optional
import httpx
from markdownify import markdownify as md
from bs4 import BeautifulSoup
import os

app = FastAPI(
    title="URL Content Fetcher",
    description="Fetch URL content and convert to markdown",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    openapi_url="/openapi.json"
)


class UrlRequest(BaseModel):
    url: str
    timeout: int = 30


class UrlResponse(BaseModel):
    url: str
    markdown: str
    status_code: int
    success: bool
    error: Optional[str] = None


class MultiUrlRequest(BaseModel):
    urls: list[str]
    timeout: int = 30


class MultiUrlResponse(BaseModel):
    results: list[UrlResponse]


def fetch_url_content(url: str, timeout: int = 30) -> dict:
    """Fetch URL content and convert to markdown.
    
    Uses BeautifulSoup to clean HTML and remove all JavaScript, styles,
    and other non-content elements before converting to markdown.
    """
    try:
        headers = {
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36"
        }
        
        with httpx.Client(headers=headers, follow_redirects=True, timeout=timeout) as client:
            response = client.get(url)
            response.raise_for_status()
            
            # Parse HTML with BeautifulSoup
            soup = BeautifulSoup(response.text, 'html.parser')
            
            # Remove all script tags and their content
            for script in soup(['script', 'noscript']):
                script.decompose()
            
            # Remove all style tags and their content
            for style in soup(['style']):
                style.decompose()
            
            # Remove all iframe tags
            for iframe in soup(['iframe']):
                iframe.decompose()
            
            # Remove all object tags
            for obj in soup(['object']):
                obj.decompose()
            
            # Remove all embed tags
            for embed in soup(['embed']):
                embed.decompose()
            
            # Remove all form tags
            for form in soup(['form']):
                form.decompose()
            
            # Remove all link tags (stylesheets, etc.)
            for link in soup(['link']):
                link.decompose()
            
            # Remove all meta tags
            for meta in soup(['meta']):
                meta.decompose()
            
            # Remove all SVG elements
            for svg in soup(['svg']):
                svg.decompose()
            
            # Remove all canvas elements
            for canvas in soup(['canvas']):
                canvas.decompose()
            
            # Remove all video and audio elements
            for media in soup(['video', 'audio']):
                media.decompose()
            
            # Remove all img data attributes (potential tracking)
            for img in soup.find_all('img'):
                # Remove data attributes that might contain tracking
                attrs_to_remove = [attr for attr in img.attrs if attr.startswith('data-')]
                for attr in attrs_to_remove:
                    del img[attr]
            
            # Remove all event handler attributes (onclick, onmouseover, etc.)
            for tag in soup.find_all(True):
                attrs_to_remove = [attr for attr in tag.attrs if attr.startswith('on')]
                for attr in attrs_to_remove:
                    del tag[attr]
            
            # Convert cleaned HTML to markdown
            markdown_content = md(str(soup))
            
            return {
                "url": url,
                "markdown": markdown_content,
                "status_code": response.status_code,
                "success": True,
                "error": None
            }
    except httpx.HTTPStatusError as e:
        return {
            "url": url,
            "markdown": "",
            "status_code": e.response.status_code if e.response else 0,
            "success": False,
            "error": f"HTTP Error: {str(e)}"
        }
    except httpx.RequestError as e:
        return {
            "url": url,
            "markdown": "",
            "status_code": 0,
            "success": False,
            "error": f"Request Error: {str(e)}"
        }
    except Exception as e:
        return {
            "url": url,
            "markdown": "",
            "status_code": 0,
            "success": False,
            "error": f"Error: {str(e)}"
        }


@app.get("/")
async def root():
    """Root endpoint with API information."""
    return {
        "message": "URL Content Fetcher API",
        "endpoints": {
            "GET /fetch": "Fetch single URL (query param: url)",
            "POST /fetch": "Fetch single URL (body: {url: string})",
            "POST /fetch/batch": "Fetch multiple URLs (body: {urls: [string]})"
        },
        "documentation": {
            "swagger_ui": "/docs",
            "redoc": "/redoc",
            "openapi_json": "/openapi.json",
            "static_openapi": "/swagger/openapi.json"
        }
    }


@app.get("/swagger/openapi.json")
async def get_openapi_spec():
    """Serve the static OpenAPI/Swagger specification file."""
    spec_path = os.path.join(os.path.dirname(__file__), "openapi.json")
    return FileResponse(
        path=spec_path,
        media_type="application/json",
        filename="openapi.json"
    )


@app.get("/fetch/markdown")
async def fetch_url_markdown(url: str, timeout: int = 30):
    """Fetch a URL and return the content directly as markdown."""
    result = fetch_url_content(url, timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return PlainTextResponse(
        content=result["markdown"],
        media_type="text/markdown",
        headers={"Content-Type": "text/markdown; charset=utf-8"}
    )


@app.post("/fetch/markdown")
async def fetch_url_markdown_post(request: UrlRequest):
    """Fetch a URL and return the content directly as markdown."""
    result = fetch_url_content(request.url, request.timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return PlainTextResponse(
        content=result["markdown"],
        media_type="text/markdown",
        headers={"Content-Type": "text/markdown; charset=utf-8"}
    )


@app.get("/fetch/content")
async def fetch_url_content_type(url: str, timeout: int = 30):
    """Fetch a URL and return the content with application/markdown content type."""
    result = fetch_url_content(url, timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return PlainTextResponse(
        content=result["markdown"],
        media_type="application/markdown",
        headers={"Content-Type": "application/markdown; charset=utf-8"}
    )


@app.post("/fetch/content")
async def fetch_url_content_type_post(request: UrlRequest):
    """Fetch a URL and return the content with application/markdown content type."""
    result = fetch_url_content(request.url, request.timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return PlainTextResponse(
        content=result["markdown"],
        media_type="application/markdown",
        headers={"Content-Type": "application/markdown; charset=utf-8"}
    )


@app.get("/fetch", response_model=UrlResponse)
async def fetch_single_url(url: str, timeout: int = 30):
    """Fetch a single URL and return its content as markdown."""
    result = fetch_url_content(url, timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return result


@app.post("/fetch", response_model=UrlResponse)
async def fetch_single_url_post(request: UrlRequest):
    """Fetch a single URL and return its content as markdown."""
    result = fetch_url_content(request.url, request.timeout)
    if not result["success"]:
        raise HTTPException(status_code=400, detail=result["error"])
    return result


@app.post("/fetch/batch", response_model=MultiUrlResponse)
async def fetch_multiple_urls(request: MultiUrlRequest):
    """Fetch multiple URLs and return their content as markdown."""
    results = []
    for url in request.urls:
        result = fetch_url_content(url, request.timeout)
        results.append(result)
    return {"results": results}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8086)
