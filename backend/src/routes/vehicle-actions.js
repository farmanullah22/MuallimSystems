import express from 'express';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { conflict, notFound } from '../lib/errors.js';
import { nowIso } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';

const sellSchema = z.object({
  sellingPrice: z.coerce.number().finite().positive(),
  sellingDate: z.union([z.string(), z.date()]).optional(),
  buyerName: z.string().trim().optional(),
  buyerContact: z.string().trim().optional(),
  paymentStatus: z.string().trim().optional(),
  salePaymentMethod: z.string().trim().optional(),
  saleNotes: z.string().trim().optional(),
});

export function createVehicleActionsRouter({ store }) {
  const router = express.Router();

  router.post('/:id/sell', asyncHandler(async (req, res) => {
    const body = sellSchema.parse(req.body ?? {});
    let vehicle;

    await store.mutate((data) => {
      const index = data.vehicles.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Vehicle not found.');
      const existing = data.vehicles[index];
      if (existing.status === 'Sold') throw conflict('This vehicle has already been sold.');

      vehicle = {
        ...existing,
        sellingPrice: body.sellingPrice,
        sellingDate: body.sellingDate
          ? new Date(body.sellingDate).toISOString()
          : nowIso(),
        buyerName: body.buyerName || existing.buyerName || '',
        buyerContact: body.buyerContact || existing.buyerContact || '',
        paymentStatus: body.paymentStatus || existing.paymentStatus || 'Pending',
        salePaymentMethod: body.salePaymentMethod || existing.salePaymentMethod || '',
        saleNotes: body.saleNotes || existing.saleNotes || '',
        status: 'Sold',
        updatedAt: nowIso(),
      };
      data.vehicles[index] = vehicle;

      appendAuditLog(data, {
        action: 'Sold',
        entityType: 'vehicles',
        entityId: vehicle.id,
        description: `Sold ${vehicle.make} ${vehicle.model} ${vehicle.year}`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ item: vehicle });
  }));

  return router;
}
