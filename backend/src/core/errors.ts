export class HttpError extends Error {
  constructor(public statusCode: number, message: string, public code: string) {
    super(message);
  }
}

export class UnauthorizedError extends HttpError {
  constructor(message = "Not authenticated") {
    super(401, message, "unauthorized");
  }
}

export class ForbiddenError extends HttpError {
  constructor(message = "Not permitted") {
    super(403, message, "forbidden");
  }
}

export class NotFoundError extends HttpError {
  constructor(message = "Not found") {
    super(404, message, "not_found");
  }
}

export class ValidationError extends HttpError {
  constructor(message: string) {
    super(422, message, "validation_error");
  }
}
