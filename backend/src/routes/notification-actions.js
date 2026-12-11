import express from 'express';

import { asyncHandler } from '../lib/async-handler.js';
import { notFound } from '../lib/errors.js';
import { nowIso } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';

export function createNotificationActionsRouter({ store }) {
  const router = express.Router();

  router.post('/read-all', asyncHandler(async (req, res) => {
    let updated = 0;
    await store.mutate((data) => {
      data.notifications = data.notifications.map((notification) => {
        if (notification.read) return notification;
        updated += 1;
        return { ...notification, read: true, updatedAt: nowIso() };
      });

      if (updated > 0) {
        appendAuditLog(data, {
          action: 'Updated',
          entityType: 'notifications',
          entityId: 'all',
          description: `Marked ${updated} notification(s) as read`,
          actor: data.account?.email || 'Owner',
        });
      }
    });
    res.json({ ok: true, updated });
  }));

  router.patch('/:id/read', asyncHandler(async (req, res) => {
    let notification;
    await store.mutate((data) => {
      const index = data.notifications.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Notification not found.');
      notification = { ...data.notifications[index], read: true, updatedAt: nowIso() };
      data.notifications[index] = notification;
    });
    res.json({ item: notification });
  }));

  return router;
}
