import express from 'express';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { conflict, notFound } from '../lib/errors.js';
import { nowIso } from '../lib/utils.js';
import { syncContainerVehicles, validateContainerAssignments } from '../resources/definitions.js';
import { appendAuditLog } from '../services/audit.js';

const assignSchema = z.object({
  vehicleIds: z.array(z.string().trim().min(1)),
});

const arrivalSchema = z.object({
  actualArrival: z.union([z.string(), z.date()]).optional(),
});

export function createContainerActionsRouter({ store }) {
  const router = express.Router();

  router.post('/:id/assign', asyncHandler(async (req, res) => {
    const body = assignSchema.parse(req.body ?? {});
    const vehicleIds = [...new Set(body.vehicleIds)];
    let container;

    await store.mutate((data) => {
      const index = data.containers.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Container not found.');
      const existing = data.containers[index];

      for (const vehicleId of vehicleIds) {
        if (!data.vehicles.some((vehicle) => vehicle.id === vehicleId)) {
          throw notFound('One of the selected vehicles no longer exists.');
        }
        const other = data.containers.find(
          (entry) =>
            entry.id !== existing.id && (entry.vehicleIds || []).includes(vehicleId),
        );
        if (other) {
          throw conflict(`A selected vehicle is already assigned to container ${other.containerNumber}.`);
        }
      }

      container = { ...existing, vehicleIds, updatedAt: nowIso() };
      validateContainerAssignments(data, container);
      data.containers[index] = container;

      syncContainerVehicles(
        data,
        container,
        existing.vehicleIds || [],
        existing.containerNumber || null,
      );

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'containers',
        entityId: container.id,
        description: `Assigned ${vehicleIds.length} vehicle(s) to container ${container.containerNumber}`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ item: container });
  }));

  router.post('/:id/arrive', asyncHandler(async (req, res) => {
    const body = arrivalSchema.parse(req.body ?? {});
    let container;

    await store.mutate((data) => {
      const index = data.containers.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Container not found.');
      const existing = data.containers[index];

      container = {
        ...existing,
        actualArrival: body.actualArrival
          ? new Date(body.actualArrival).toISOString()
          : nowIso(),
        status: 'Delivered',
        updatedAt: nowIso(),
      };
      data.containers[index] = container;

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'containers',
        entityId: container.id,
        description: `Marked container ${container.containerNumber} as delivered`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ item: container });
  }));

  return router;
}
