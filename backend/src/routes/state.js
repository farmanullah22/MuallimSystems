import express from 'express';

import { asyncHandler } from '../lib/async-handler.js';
import { badRequest } from '../lib/errors.js';
import { nowIso } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';
import { applyAppState, createBackup, toAppState } from '../services/app-state.js';

export function createStateRouter({ store }) {
  const router = express.Router();

  router.get('/', asyncHandler(async (_req, res) => {
    const data = store.snapshot();
    res.json({ appState: toAppState(data) });
  }));

  router.put('/', asyncHandler(async (req, res) => {
    const snapshot = req.body?.appState ?? req.body;
    if (!snapshot || typeof snapshot !== 'object') {
      throw badRequest('A JSON app-state snapshot is required.');
    }

    await store.mutate((data) => {
      applyAppState(snapshot, data);
      appendAuditLog(data, {
        action: 'Imported',
        entityType: 'workspace',
        entityId: 'workspace',
        description: 'Replaced workspace data from a state snapshot',
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ appState: toAppState(store.snapshot()), importedAt: nowIso() });
  }));

  return router;
}

export function createBackupRouter({ store }) {
  const router = express.Router();

  router.get('/', asyncHandler(async (req, res) => {
    const backup = createBackup(store.snapshot());
    if (String(req.query.download) === 'true') {
      const stamp = new Date().toISOString().replace(/[:.]/g, '-');
      res.setHeader('Content-Type', 'application/json; charset=utf-8');
      res.setHeader('Content-Disposition', `attachment; filename="muallim-backup-${stamp}.json"`);
    }
    res.json(backup);
  }));

  router.post('/restore', asyncHandler(async (req, res) => {
    const payload = req.body?.appState
      ? req.body.appState
      : req.body?.format === 'muallim-backup'
        ? req.body.appState
        : req.body;

    if (!payload || typeof payload !== 'object') {
      throw badRequest('A backup file or app-state snapshot is required.');
    }

    await store.mutate((data) => {
      applyAppState(payload, data);
      appendAuditLog(data, {
        action: 'Restored',
        entityType: 'workspace',
        entityId: 'workspace',
        description: 'Restored workspace data from a backup',
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ ok: true, restoredAt: nowIso(), appState: toAppState(store.snapshot()) });
  }));

  return router;
}
