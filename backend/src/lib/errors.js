export class HttpError extends Error {
  constructor(status, message, code = 'request_failed', details) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (message, details) => new HttpError(400, message, 'bad_request', details);
export const unauthorized = (message = 'Authentication required.') =>
  new HttpError(401, message, 'unauthorized');
export const forbidden = (message = 'You do not have permission to do that.') =>
  new HttpError(403, message, 'forbidden');
export const notFound = (message = 'The requested resource was not found.') =>
  new HttpError(404, message, 'not_found');
export const conflict = (message, details) => new HttpError(409, message, 'conflict', details);
export const tooLarge = (message) => new HttpError(413, message, 'payload_too_large');
export const unprocessable = (message, details) =>
  new HttpError(422, message, 'validation_failed', details);
