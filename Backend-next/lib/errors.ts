export class HttpError extends Error {
  status: number;
  body: string | string[];

  constructor(status: number, body: string | string[]) {
    super(Array.isArray(body) ? body.join(', ') : body);
    this.status = status;
    this.body = body;
  }
}

export function notFound(message: string): never {
  throw new HttpError(404, message);
}

export function badRequest(message: string | string[]): never {
  throw new HttpError(400, message);
}
