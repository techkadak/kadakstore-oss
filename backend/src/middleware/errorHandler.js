export function errorHandler(err, _req, res, _next) {
  if (err?.name === 'ZodError') {
    return res.status(400).json({
      error: 'Validation error',
      details: err.issues?.map((i) => ({ path: i.path.join('.'), message: i.message })),
    });
  }
  const status = err.statusCode || err.status || 500;
  const message = status >= 500 ? 'Internal server error' : err.message;
  if (status >= 500) {
    console.error('[Backend Error]', err);
  }
  return res.status(status).json({ error: message });
}
