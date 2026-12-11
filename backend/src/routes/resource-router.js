import express from 'express';

import { asyncHandler } from '../lib/async-handler.js';
import { badRequest, notFound } from '../lib/errors.js';
import { newId, nowIso, toBoolean } from '../lib/utils.js';
import { appendAuditLog, auditDescription } from '../services/audit.js';

const MAX_LIMIT = 500;
const DEFAULT_LIMIT = 100;

function parsePagination(query) {
  const rawLimit = Number(query.limit ?? DEFAULT_LIMIT);
  const rawOffset = Number(query.offset ?? 0);
  const limit = Number.isFinite(rawLimit) ? Math.min(Math.max(Math.trunc(rawLimit), 1), MAX_LIMIT) : DEFAULT_LIMIT;
  const offset = Number.isFinite(rawOffset) ? Math.max(Math.trunc(rawOffset), 0) : 0;
  return { limit, offset };
}

function searchMatches(item, query, fields) {
  if (!query.search || !fields?.length) return true;
  const needle = String(query.search).trim().toLowerCase();
  if (!needle) return true;
  return fields.some((field) => String(item[field] ?? '').toLowerCase().includes(needle));
}

function compareValues(left, right, order) {
  const direction = order === 'asc' ? 1 : -1;
  if (left === right) return 0;
  if (left === undefined || left === null) return 1;
  if (right === undefined || right === null) return -1;

  if (typeof left === 'number' && typeof right === 'number') {
    return (left - right) * direction;
  }

  const leftDate = typeof left === 'string' ? Date.parse(left) : Number.NaN;
  const rightDate = typeof right === 'string' ? Date.parse(right) : Number.NaN;
  if (Number.isFinite(leftDate) && Number.isFinite(rightDate)) {
    return (leftDate - rightDate) * direction;
  }

  return String(left).localeCompare(String(right)) * direction;
}

function sortItems(items, definition, query) {
  const field = definition.sortFields?.includes(query.sort)
    ? query.sort
    : definition.defaultSort?.field;
  const order = String(query.order || definition.defaultSort?.order || 'desc').toLowerCase() === 'asc'
    ? 'asc'
    : 'desc';

  if (!field) return items;
  return [...items].sort((left, right) => compareValues(left[field], right[field], order));
}

/**
 * Generic CRUD router for a collection described in resources/definitions.js.
 * Every mutation is audited and committed atomically by the store.
 */
export function createResourceRouter(definition, store) {
  const router = express.Router();
  const { collection } = definition;

  router.get('/', asyncHandler(async (req, res) => {
    const data = await store.read();
    const query = req.query || {};
    const includeDeleted = toBoolean(query.includeDeleted, false);
    const { limit, offset } = parsePagination(query);

    let items = (data[collection] || []).filter((item) => {
      if (!includeDeleted && item.deletedAt) return false;
      if (definition.filter && !definition.filter(item, query)) return false;
      if (!searchMatches(item, query, definition.searchFields)) return false;
      return true;
    });

    items = sortItems(items, definition, query);
    const total = items.length;
    const page = items.slice(offset, offset + limit);

    res.json({
      items: page.map((item) =>
        definition.serialize ? definition.serialize(item, { query }) : item,
      ),
      total,
      limit,
      offset,
    });
  }));

  router.get('/:id', asyncHandler(async (req, res) => {
    const data = await store.read();
    const item = (data[collection] || []).find((entry) => entry.id === req.params.id);
    if (!item || (item.deletedAt && !toBoolean(req.query.includeDeleted, false))) {
      throw notFound(`${definition.label} not found.`);
    }
    res.json({
      item: definition.serialize
        ? definition.serialize(item, { query: req.query })
        : item,
    });
  }));

  if (definition.readOnly) {
    return router;
  }

  router.post('/', asyncHandler(async (req, res) => {
    let created;
    await store.mutate((data) => {
      const parsed = definition.schema.parse(req.body ?? {});
      let item = {
        ...parsed,
        id: newId(definition.idPrefix),
        createdAt: nowIso(),
        updatedAt: nowIso(),
      };

      if (definition.beforeCreate) {
        item = definition.beforeCreate(item, { data, req });
      }
      item.id = item.id || newId(definition.idPrefix);
      item.createdAt = item.createdAt || nowIso();
      item.updatedAt = nowIso();
      data[collection].push(item);

      if (definition.afterCreate) {
        definition.afterCreate(item, { data, req });
      }

      const label = definition.auditLabel || definition.label;
      appendAuditLog(data, {
        action: 'Created',
        entityType: definition.collection,
        entityId: item.id,
        description: auditDescription('Created', label, item),
        actor: data.account?.email || 'Owner',
      });

      created = definition.serialize ? definition.serialize(item, { query: req.query }) : item;
    });

    res.status(201).json({ item: created });
  }));

  const update = asyncHandler(async (req, res) => {
    let updated;
    await store.mutate((data) => {
      const index = (data[collection] || []).findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound(`${definition.label} not found.`);

      const existing = data[collection][index];
      const patch = definition.schema.partial().parse(req.body ?? {});
      let merged = { ...existing, ...patch, id: existing.id, createdAt: existing.createdAt };

      if (definition.beforeUpdate) {
        merged = definition.beforeUpdate(merged, { data, req, existing });
      }

      merged.id = existing.id;
      merged.createdAt = existing.createdAt;
      merged.updatedAt = nowIso();
      data[collection][index] = merged;

      if (definition.afterUpdate) {
        definition.afterUpdate(merged, { data, req, existing });
      }

      const label = definition.auditLabel || definition.label;
      appendAuditLog(data, {
        action: 'Updated',
        entityType: definition.collection,
        entityId: merged.id,
        description: auditDescription('Updated', label, merged),
        actor: data.account?.email || 'Owner',
      });

      updated = definition.serialize ? definition.serialize(merged, { query: req.query }) : merged;
    });

    res.json({ item: updated });
  });

  router.patch('/:id', update);
  router.put('/:id', update);

  router.delete('/:id', asyncHandler(async (req, res) => {
    let removed = null;
    await store.mutate((data) => {
      const index = (data[collection] || []).findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound(`${definition.label} not found.`);

      const existing = data[collection][index];
      const label = definition.auditLabel || definition.label;

      if (definition.softDelete && !toBoolean(req.query.hard, false)) {
        const softDeleted = { ...existing, deletedAt: nowIso(), updatedAt: nowIso() };
        data[collection][index] = softDeleted;
        removed = softDeleted;
      } else {
        if (definition.beforeDelete) {
          definition.beforeDelete(existing, { data, req, query: req.query });
        }
        data[collection].splice(index, 1);
        removed = existing;
      }

      appendAuditLog(data, {
        action: 'Deleted',
        entityType: definition.collection,
        entityId: existing.id,
        description: auditDescription('Deleted', label, existing),
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({
      item: definition.serialize ? definition.serialize(removed, { query: req.query }) : removed,
    });
  }));

  return router;
}

export function assertNonEmptyPatch(body) {
  if (!body || typeof body !== 'object' || Array.isArray(body) || Object.keys(body).length === 0) {
    throw badRequest('A non-empty JSON object is required.');
  }
}
