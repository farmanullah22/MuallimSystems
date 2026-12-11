import express from 'express';
import multer from 'multer';
import path from 'node:path';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { badRequest, notFound, tooLarge } from '../lib/errors.js';
import { newId, nowIso, toBoolean } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';

const MAX_LIMIT = 500;
const DEFAULT_LIMIT = 100;

const documentSchema = z.object({
  name: z.string().trim().min(1).optional(),
  extension: z.string().trim().optional(),
  mimeType: z.string().trim().optional(),
  sizeBytes: z.coerce.number().int().nonnegative().optional(),
  category: z.string().trim().optional(),
  date: z
    .union([z.string(), z.date()])
    .refine((value) => !Number.isNaN(new Date(value).getTime()), { message: 'Invalid date.' })
    .transform((value) => new Date(value).toISOString())
    .optional(),
  linkedEntityType: z.string().trim().nullable().optional(),
  linkedEntityId: z.string().trim().nullable().optional(),
  bytesBase64: z.string().optional(),
  notes: z.string().trim().optional(),
});

function extensionFromName(name) {
  return path.extname(String(name || '')).replace('.', '').toLowerCase() || 'bin';
}

function serializeDocument(document, includeBytes) {
  if (includeBytes) return document;
  const { bytesBase64, ...metadata } = document;
  return { ...metadata, hasBytes: Boolean(bytesBase64) };
}

export function createDocumentsRouter({ store, config }) {
  const router = express.Router();
  const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: config.maxUploadBytes, files: 1 },
  });

  const checkBase64Size = (value) => {
    const bytes = Buffer.byteLength(value, 'base64');
    if (bytes > config.maxUploadBytes) {
      throw tooLarge(`Documents cannot be larger than ${Math.round(config.maxUploadBytes / (1024 * 1024))} MB.`);
    }
    return bytes;
  };

  router.get('/', asyncHandler(async (req, res) => {
    const data = store.snapshot();
    const includeBytes = toBoolean(req.query.includeBytes, false);
    const limit = Math.min(Math.max(Number(req.query.limit) || DEFAULT_LIMIT, 1), MAX_LIMIT);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const search = String(req.query.search || '').trim().toLowerCase();

    let items = data.documents.filter((document) => {
      if (req.query.category && document.category !== req.query.category) return false;
      if (req.query.extension && document.extension !== String(req.query.extension).toLowerCase()) return false;
      if (req.query.linkedEntityType && document.linkedEntityType !== req.query.linkedEntityType) return false;
      if (req.query.linkedEntityId && document.linkedEntityId !== req.query.linkedEntityId) return false;
      if (
        search &&
        !['name', 'notes', 'category'].some((field) =>
          String(document[field] || '').toLowerCase().includes(search),
        )
      ) {
        return false;
      }
      return true;
    });

    items = items.sort((left, right) => new Date(right.date) - new Date(left.date));
    const total = items.length;

    res.json({
      items: items.slice(offset, offset + limit).map((document) => serializeDocument(document, includeBytes)),
      total,
      limit,
      offset,
    });
  }));

  router.get('/:id', asyncHandler(async (req, res) => {
    const document = store.snapshot().documents.find((entry) => entry.id === req.params.id);
    if (!document) throw notFound('Document not found.');
    res.json({ item: serializeDocument(document, toBoolean(req.query.includeBytes, false)) });
  }));

  router.get('/:id/download', asyncHandler(async (req, res) => {
    const document = store.snapshot().documents.find((entry) => entry.id === req.params.id);
    if (!document) throw notFound('Document not found.');
    if (!document.bytesBase64) throw notFound('This document has no stored file contents.');

    const buffer = Buffer.from(document.bytesBase64, 'base64');
    const disposition = toBoolean(req.query.inline, false) ? 'inline' : 'attachment';
    const safeName = String(document.name || `document.${document.extension || 'bin'}`).replace(/["\\\r\n]/g, '');
    res.setHeader('Content-Type', document.mimeType || 'application/octet-stream');
    res.setHeader('Content-Length', buffer.length);
    res.setHeader('Content-Disposition', `${disposition}; filename="${safeName}"`);
    res.send(buffer);
  }));

  router.post(
    '/',
    upload.single('file'),
    asyncHandler(async (req, res) => {
      const parsed = documentSchema.parse(req.body ?? {});
      const file = req.file;

      if (!file && !parsed.name) throw badRequest('A document name is required.');
      if (parsed.bytesBase64) checkBase64Size(parsed.bytesBase64);

      const bytesBase64 = file ? file.buffer.toString('base64') : parsed.bytesBase64;
      const name = file ? file.originalname : parsed.name;
      const sizeBytes = file
        ? file.size
        : parsed.sizeBytes ?? (bytesBase64 ? Buffer.byteLength(bytesBase64, 'base64') : 0);
      const date = parsed.date ? new Date(parsed.date).toISOString() : nowIso();

      let document;
      await store.mutate((data) => {
        document = {
          id: newId('doc'),
          name,
          extension: (parsed.extension || extensionFromName(name)).toLowerCase(),
          mimeType: file?.mimetype || parsed.mimeType || 'application/octet-stream',
          sizeBytes,
          category: parsed.category || 'Company Documents',
          date,
          linkedEntityType: parsed.linkedEntityType || null,
          linkedEntityId: parsed.linkedEntityId || null,
          bytesBase64: bytesBase64 || null,
          notes: parsed.notes || '',
          createdAt: nowIso(),
          updatedAt: nowIso(),
        };
        data.documents.push(document);

        appendAuditLog(data, {
          action: 'Created',
          entityType: 'documents',
          entityId: document.id,
          description: `Uploaded document "${document.name}"`,
          actor: data.account?.email || 'Owner',
        });
      });

      res.status(201).json({ item: serializeDocument(document, false) });
    }),
  );

  const update = asyncHandler(async (req, res) => {
    const patch = documentSchema.partial().parse(req.body ?? {});
    if (patch.bytesBase64) checkBase64Size(patch.bytesBase64);

    let document;
    await store.mutate((data) => {
      const index = data.documents.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Document not found.');
      const existing = data.documents[index];

      document = {
        ...existing,
        ...patch,
        id: existing.id,
        createdAt: existing.createdAt,
        updatedAt: nowIso(),
      };

      if (patch.name) document.extension = patch.extension || extensionFromName(patch.name);
      if (patch.bytesBase64) document.sizeBytes = patch.sizeBytes ?? Buffer.byteLength(patch.bytesBase64, 'base64');

      data.documents[index] = document;

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'documents',
        entityId: document.id,
        description: `Updated document "${document.name}"`,
        actor: data.account?.email || 'Owner',
      });
    });

    res.json({ item: serializeDocument(document, false) });
  });

  router.patch('/:id', update);
  router.put('/:id', update);

  router.delete('/:id', asyncHandler(async (req, res) => {
    let document;
    await store.mutate((data) => {
      const index = data.documents.findIndex((entry) => entry.id === req.params.id);
      if (index < 0) throw notFound('Document not found.');
      [document] = data.documents.splice(index, 1);

      appendAuditLog(data, {
        action: 'Deleted',
        entityType: 'documents',
        entityId: document.id,
        description: `Deleted document "${document.name}"`,
        actor: data.account?.email || 'Owner',
      });
    });
    res.json({ item: serializeDocument(document, false) });
  }));

  return router;
}
