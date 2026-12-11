import express from 'express';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { nowIso } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';
import { rateBetween } from '../services/currency.js';

const settingsSchema = z.object({
  businessName: z.string().trim().min(1).max(160).optional(),
  tagline: z.string().trim().max(160).optional(),
  businessType: z.string().trim().max(160).optional(),
  ownerName: z.string().trim().max(120).optional(),
  ownerEmail: z.string().trim().email().optional(),
  ownerPhone: z.string().trim().max(60).optional(),
  address: z.string().trim().max(400).optional(),
  city: z.string().trim().max(120).optional(),
  country: z.string().trim().max(120).optional(),
  baseCurrency: z.string().trim().length(3).transform((value) => value.toUpperCase()).optional(),
  showOriginalCurrency: z.boolean().optional(),
  payrollReminders: z.boolean().optional(),
  shipmentUpdates: z.boolean().optional(),
  expenseAlerts: z.boolean().optional(),
  weeklyReports: z.boolean().optional(),
  biometricEnabled: z.boolean().optional(),
  setupCompleted: z.boolean().optional(),
});

export function createSettingsRouter({ store }) {
  const router = express.Router();

  router.get('/', asyncHandler(async (_req, res) => {
    res.json({ settings: store.snapshot().settings });
  }));

  const update = asyncHandler(async (req, res) => {
    const patch = settingsSchema.parse(req.body ?? {});
    let settings;

    await store.mutate((data) => {
      const next = { ...data.settings, ...patch, updatedAt: nowIso() };
      data.settings = next;

      if (patch.ownerName || patch.ownerEmail) {
        if (data.account) {
          if (patch.ownerName) data.account.name = patch.ownerName;
          if (patch.ownerEmail) data.account.email = patch.ownerEmail;
          data.account.updatedAt = nowIso();
        }
      }

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'settings',
        entityId: 'settings',
        description: 'Updated business settings',
        actor: data.account?.email || 'Owner',
      });

      settings = next;
    });

    res.json({ settings });
  });

  router.patch('/', update);
  router.put('/', update);

  return router;
}
