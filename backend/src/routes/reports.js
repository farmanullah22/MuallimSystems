import express from 'express';

import { asyncHandler } from '../lib/async-handler.js';
import { buildDashboard, buildFinancialReport } from '../services/reports.js';

export function createReportsRouter({ store }) {
  const router = express.Router();

  router.get('/dashboard', asyncHandler(async (_req, res) => {
    res.json(buildDashboard(store.snapshot()));
  }));

  router.get('/financial', asyncHandler(async (req, res) => {
    res.json(
      buildFinancialReport(store.snapshot(), {
        from: req.query.from,
        to: req.query.to,
        scope: req.query.scope || 'all',
        groupBy: req.query.groupBy || 'month',
      }),
    );
  }));

  return router;
}
