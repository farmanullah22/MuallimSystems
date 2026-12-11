import compression from 'compression';
import cors from 'cors';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import morgan from 'morgan';

import { asyncHandler } from './lib/async-handler.js';
import { HttpError } from './lib/errors.js';
import { createRequireAuth } from './middleware/auth.js';
import { createAuthRouter, createPasswordResetRouter } from './routes/auth.js';
import { createBackupRouter, createStateRouter } from './routes/state.js';
import { createContainerActionsRouter } from './routes/container-actions.js';
import { createDocumentsRouter } from './routes/documents.js';
import { createNotificationActionsRouter } from './routes/notification-actions.js';
import { createPayrollActionsRouter } from './routes/payroll-actions.js';
import { createReportsRouter } from './routes/reports.js';
import { createResourceRouter } from './routes/resource-router.js';
import { createSettingsRouter } from './routes/settings.js';
import { createVehicleActionsRouter } from './routes/vehicle-actions.js';
import { definitionsByName } from './resources/definitions.js';

function errorHandler(logger) {
  return (error, _req, res, _next) => {
    if (error?.name === 'ZodError') {
      res.status(422).json({
        error: {
          code: 'validation_failed',
          message: 'Please check the submitted fields.',
          details: error.issues.map((issue) => ({
            path: issue.path.join('.'),
            message: issue.message,
          })),
        },
      });
      return;
    }

    if (error?.code === 'LIMIT_FILE_SIZE') {
      res.status(413).json({
        error: { code: 'payload_too_large', message: 'The uploaded file is too large.' },
      });
      return;
    }

    if (error instanceof SyntaxError && error.status === 400 && 'body' in error) {
      res.status(400).json({
        error: { code: 'invalid_json', message: 'The request body is not valid JSON.' },
      });
      return;
    }

    const status = Number(error?.status) || 500;
    if (status >= 500) logger.error(error);

    res.status(status).json({
      error: {
        code: error?.code || (status >= 500 ? 'internal_error' : 'request_failed'),
        message:
          status >= 500 && process.env.NODE_ENV === 'production'
            ? 'An unexpected server error occurred.'
            : error?.message || 'An unexpected server error occurred.',
        ...(error?.details ? { details: error.details } : {}),
      },
    });
  };
}

export function createApp({ store, config }) {
  const app = express();
  const requireAuth = createRequireAuth({ store, config });

  app.disable('x-powered-by');
  app.set('trust proxy', 1);

  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(cors({ origin: config.corsOrigin }));
  app.use(compression());
  if (config.logFormat !== 'off') app.use(morgan(config.logFormat));

  const bodyLimit = Math.ceil(config.maxUploadBytes * 1.6) + 1024 * 1024;
  app.use(express.json({ limit: bodyLimit }));
  app.use(express.urlencoded({ extended: true, limit: bodyLimit }));

  app.use(
    '/api',
    rateLimit({
      windowMs: 15 * 60 * 1000,
      limit: 1000,
      standardHeaders: 'draft-7',
      legacyHeaders: false,
      message: { error: { code: 'rate_limited', message: 'Too many requests. Try again later.' } },
    }),
  );

  app.get('/api/health', (req, res) => {
    res.json({
      status: 'ok',
      service: 'muallim-group-backend',
      version: '1.0.0',
      uptimeSeconds: Math.round(process.uptime()),
      timestamp: new Date().toISOString(),
    });
  });

  app.get('/api', (req, res) => {
    res.json({
      name: 'Muallim Group API',
      version: '1.0.0',
      documentation: 'See backend/README.md',
      endpoints: [
        'GET /api/health',
        'GET /api/auth/status',
        'POST /api/auth/setup',
        'POST /api/auth/login',
        'POST /api/auth/reset-password',
        'GET /api/state',
        'GET /api/reports/dashboard',
        'GET /api/backup',
        'GET/POST/PATCH/DELETE /api/transactions',
        'GET/POST/PATCH/DELETE /api/categories',
        'GET/POST/PATCH/DELETE /api/budgets',
        'GET/POST/PATCH/DELETE /api/employees',
        'GET/POST/PATCH/DELETE /api/attendance',
        'GET/POST/PATCH/DELETE /api/leave-requests',
        'GET/POST/PATCH/DELETE /api/payroll',
        'POST /api/payroll/generate',
        'POST /api/payroll/:id/approve',
        'POST /api/payroll/:id/pay',
        'POST /api/payroll/:id/cancel',
        'PATCH /api/payroll/:id/items/:itemId',
        'GET/POST/PATCH/DELETE /api/vehicles',
        'POST /api/vehicles/:id/sell',
        'GET/POST/PATCH/DELETE /api/vehicle-expenses',
        'GET/POST/PATCH/DELETE /api/containers',
        'POST /api/containers/:id/assign',
        'POST /api/containers/:id/arrive',
        'GET/POST/PATCH/DELETE /api/documents',
        'GET/POST/PATCH/DELETE /api/notifications',
        'PATCH /api/notifications/:id/read',
        'POST /api/notifications/read-all',
        'GET/POST/PATCH/DELETE /api/exchange-rates',
        'GET /api/audit-logs',
        'GET/PATCH /api/settings',
      ],
    });
  });

  // Public auth endpoints. Reset is mounted first because otherwise the
  // authenticated router would guard it.
  app.use('/api/auth', createPasswordResetRouter({ store, config }));
  app.use('/api/auth', createAuthRouter({ store, config, requireAuth }));

  const api = express.Router();
  api.use(requireAuth);

  api.use('/state', createStateRouter({ store }));
  api.use('/backup', createBackupRouter({ store }));
  api.use('/settings', createSettingsRouter({ store }));
  api.use('/reports', createReportsRouter({ store }));

  api.use('/payroll', createPayrollActionsRouter({ store }));
  api.use('/payroll', createResourceRouter(definitionsByName.get('payroll'), store));

  api.use('/vehicles', createVehicleActionsRouter({ store }));
  api.use('/vehicles', createResourceRouter(definitionsByName.get('vehicles'), store));

  api.use('/notifications', createNotificationActionsRouter({ store }));
  api.use('/notifications', createResourceRouter(definitionsByName.get('notifications'), store));

  api.use('/containers', createContainerActionsRouter({ store }));
  api.use('/containers', createResourceRouter(definitionsByName.get('containers'), store));

  api.use('/documents', createDocumentsRouter({ store, config }));

  for (const name of [
    'transactions',
    'categories',
    'budgets',
    'employees',
    'attendance',
    'leave-requests',
    'vehicle-expenses',
    'exchange-rates',
    'audit-logs',
  ]) {
    api.use(`/${name}`, createResourceRouter(definitionsByName.get(name), store));
  }

  api.use((req, res) => {
    res.status(404).json({
      error: { code: 'not_found', message: `No API route matches ${req.method} ${req.originalUrl}.` },
    });
  });

  app.use('/api', api);

  app.use((req, res) => {
    res.status(404).json({
      error: { code: 'not_found', message: `No route matches ${req.method} ${req.originalUrl}.` },
    });
  });

  app.use(errorHandler(console));

  return app;
}

export { asyncHandler, HttpError };
