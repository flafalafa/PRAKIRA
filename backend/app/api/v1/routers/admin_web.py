"""Web Admin Console static UI routes (/admin, /admin/styles.css, /admin/app.js)."""
from pathlib import Path
from fastapi import APIRouter
from fastapi.responses import FileResponse, HTMLResponse

_ADMIN_STATIC_DIR = Path(__file__).resolve().parents[3] / "static" / "admin"

router = APIRouter(tags=["Admin Web UI"], include_in_schema=False)


@router.get("/admin", response_class=HTMLResponse)
async def admin_index() -> FileResponse:
    return FileResponse(_ADMIN_STATIC_DIR / "index.html", media_type="text/html; charset=utf-8")


@router.get("/admin/styles.css")
async def admin_styles() -> FileResponse:
    return FileResponse(_ADMIN_STATIC_DIR / "styles.css", media_type="text/css; charset=utf-8")


@router.get("/admin/app.js")
async def admin_script() -> FileResponse:
    return FileResponse(_ADMIN_STATIC_DIR / "app.js", media_type="application/javascript; charset=utf-8")
