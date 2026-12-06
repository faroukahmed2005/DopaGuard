"""Error format of file 03: { "error": { "code", "message", "fields" } }."""
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException


class ApiError(Exception):
    def __init__(self, status: int, code: str, message: str, fields: dict | None = None):
        self.status, self.code, self.message, self.fields = status, code, message, fields or {}


def _body(code: str, message: str, fields: dict | None = None) -> dict:
    return {"error": {"code": code, "message": message, "fields": fields or {}}}


def install(app: FastAPI) -> None:
    @app.exception_handler(ApiError)
    async def _api(_: Request, e: ApiError):
        return JSONResponse(_body(e.code, e.message, e.fields), status_code=e.status)

    @app.exception_handler(RequestValidationError)
    async def _validation(_: Request, e: RequestValidationError):
        fields: dict[str, list[str]] = {}
        for err in e.errors():
            key = ".".join(str(p) for p in err["loc"] if p not in ("body", "query"))
            fields.setdefault(key or "body", []).append(err["msg"])
        return JSONResponse(_body("validation_error", "Some fields are invalid", fields), status_code=422)

    @app.exception_handler(StarletteHTTPException)
    async def _http(_: Request, e: StarletteHTTPException):
        code = {404: "not_found", 401: "unknown_device", 405: "method_not_allowed"}.get(e.status_code, "error")
        return JSONResponse(_body(code, str(e.detail)), status_code=e.status_code)
