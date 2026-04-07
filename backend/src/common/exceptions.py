from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse


class BaseAppException(Exception):
    def __init__(self, message: str, status_code: int = 500) -> None:
        self.message = message
        self.status_code = status_code
        super().__init__(message)


class NotFoundError(BaseAppException):
    def __init__(self, message: str = "리소스를 찾을 수 없습니다") -> None:
        super().__init__(message=message, status_code=404)


class UnauthorizedError(BaseAppException):
    def __init__(self, message: str = "인증이 필요합니다") -> None:
        super().__init__(message=message, status_code=401)


class ValidationError(BaseAppException):
    def __init__(self, message: str = "유효하지 않은 요청입니다") -> None:
        super().__init__(message=message, status_code=422)


def register_exception_handlers(app: FastAPI) -> None:
    @app.exception_handler(BaseAppException)
    async def base_exception_handler(
        _request: Request, exc: BaseAppException
    ) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content={"detail": exc.message},
        )
