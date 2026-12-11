import express from 'express';
import rateLimit from 'express-rate-limit';
import { z } from 'zod';

import { asyncHandler } from '../lib/async-handler.js';
import { badRequest, conflict, unauthorized } from '../lib/errors.js';
import {
  generateRecoveryCode,
  hashPassword,
  isValidEmail,
  normalizeEmail,
  normalizeRecoveryCode,
  validatePassword,
  verifyPassword,
} from '../lib/password.js';
import { signAccessToken } from '../lib/tokens.js';
import { newId, nowIso } from '../lib/utils.js';
import { appendAuditLog } from '../services/audit.js';
import { defaultCategories, defaultSettings } from '../data/store.js';
import { publicUser } from '../middleware/auth.js';

const createLimiters = () => ({
  login: rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 30,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: { error: { code: 'rate_limited', message: 'Too many sign-in attempts. Try again later.' } },
  }),
  recovery: rateLimit({
    windowMs: 60 * 60 * 1000,
    limit: 10,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: { error: { code: 'rate_limited', message: 'Too many recovery attempts. Try again later.' } },
  }),
});

const setupSchema = z.object({
  businessName: z.string().trim().max(120).optional(),
  ownerName: z.string().trim().min(1, 'Owner name is required.').max(120),
  email: z.string().trim().email('Please enter a valid email address.'),
  password: z.string().min(1),
  baseCurrency: z.string().trim().length(3).transform((value) => value.toUpperCase()).optional(),
});

const loginSchema = z.object({
  email: z.string().trim().min(1),
  password: z.string().min(1),
});

const passwordChangeSchema = z.object({
  currentPassword: z.string().min(1),
  newPassword: z.string().min(1),
});

const recoveryResetSchema = z.object({
  email: z.string().trim().email('Please enter a valid email address.'),
  recoveryCode: z.string().min(1),
  newPassword: z.string().min(1),
});

const recoveryRegenerateSchema = z.object({
  password: z.string().min(1),
});

const profileSchema = z.object({
  name: z.string().trim().min(1).max(120).optional(),
  email: z.string().trim().email().optional(),
}).refine((value) => value.name !== undefined || value.email !== undefined, {
  message: 'Provide a name or email to update.',
});

export function createAuthRouter({ store, config, requireAuth }) {
  const router = express.Router();
  const limiters = createLimiters();

  const issueToken = (account) =>
    signAccessToken(account, { secret: config.jwtSecret, expiresIn: config.jwtExpiresIn });

  const authPayload = (data, account, extra = {}) => ({
    token: issueToken(account),
    user: publicUser(account),
    settings: data.settings,
    needsSetup: false,
    ...extra,
  });

  router.get('/status', asyncHandler(async (_req, res) => {
    const data = store.snapshot();
    res.json({
      needsSetup: !data.account,
      setupCompleted: Boolean(data.settings?.setupCompleted),
      businessName: data.settings?.businessName || null,
    });
  }));

  router.post('/setup', asyncHandler(async (req, res) => {
    const body = setupSchema.parse(req.body ?? {});
    const passwordError = validatePassword(body.password);
    if (passwordError) throw badRequest(passwordError);
    if (!isValidEmail(body.email)) throw badRequest('Please enter a valid email address.');

    const recoveryCode = generateRecoveryCode();
    const passwordHash = await hashPassword(body.password);
    const recoveryHash = await hashPassword(normalizeRecoveryCode(recoveryCode));

    let response;
    await store.mutate((data) => {
      if (data.account) {
        throw conflict('This workspace is already set up. Sign in instead.');
      }

      const now = nowIso();
      const account = {
        id: newId('account'),
        email: normalizeEmail(body.email),
        name: body.ownerName.trim(),
        passwordHash,
        recoveryHash,
        tokenVersion: 0,
        createdAt: now,
        updatedAt: now,
        lastLoginAt: null,
      };

      data.account = account;
      data.settings = {
        ...defaultSettings(),
        ...data.settings,
        businessName: body.businessName || data.settings?.businessName || 'Muallim Group',
        ownerName: account.name,
        ownerEmail: account.email,
        baseCurrency: body.baseCurrency || data.settings?.baseCurrency || 'USD',
        setupCompleted: true,
        updatedAt: now,
      };

      if (!Array.isArray(data.categories) || data.categories.length === 0) {
        data.categories = defaultCategories(now);
      }

      appendAuditLog(data, {
        action: 'Setup',
        entityType: 'workspace',
        entityId: 'workspace',
        description: `Completed initial workspace setup for ${data.settings.businessName}`,
        actor: account.email,
      });

      response = authPayload(data, account, { recoveryCode });
    });

    res.status(201).json(response);
  }));

  router.post('/login', limiters.login, asyncHandler(async (req, res) => {
    const body = loginSchema.parse(req.body ?? {});

    let response;
    await store.mutate(async (data) => {
      if (!data.account) throw badRequest('This workspace has not been set up yet.');

      const email = normalizeEmail(body.email);
      const matches =
        email === normalizeEmail(data.account.email) &&
        (await verifyPassword(body.password, data.account.passwordHash));

      if (!matches) throw unauthorized('Invalid email or password.');

      data.account.lastLoginAt = nowIso();
      data.account.updatedAt = nowIso();
      response = authPayload(data, data.account);
    });

    res.json(response);
  }));

  router.use(requireAuth);

  router.get('/me', asyncHandler(async (req, res) => {
    const data = store.snapshot();
    res.json({ user: publicUser(data.account), settings: data.settings });
  }));

  router.post('/logout', asyncHandler(async (_req, res) => {
    await store.mutate((data) => {
      if (data.account) {
        data.account.tokenVersion = Number(data.account.tokenVersion || 0) + 1;
        data.account.updatedAt = nowIso();
      }
    });
    res.json({ ok: true, message: 'Signed out.' });
  }));

  router.patch('/profile', asyncHandler(async (req, res) => {
    const body = profileSchema.parse(req.body ?? {});
    if (body.email !== undefined && !isValidEmail(body.email)) {
      throw badRequest('Please enter a valid email address.');
    }

    let response;
    await store.mutate((data) => {
      if (!data.account) throw unauthorized();
      const name = body.name !== undefined ? body.name.trim() : data.account.name;
      const email = body.email !== undefined ? normalizeEmail(body.email) : data.account.email;

      data.account.name = name;
      data.account.email = email;
      data.account.updatedAt = nowIso();

      data.settings = {
        ...data.settings,
        ownerName: name,
        ownerEmail: email,
        updatedAt: nowIso(),
      };

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'account',
        entityId: data.account.id,
        description: 'Updated owner profile',
        actor: email,
      });

      response = authPayload(data, data.account);
    });

    res.json(response);
  }));

  router.post('/change-password', asyncHandler(async (req, res) => {
    const body = passwordChangeSchema.parse(req.body ?? {});
    if (body.currentPassword === body.newPassword) {
      throw badRequest('The new password must be different from the current one.');
    }
    const passwordError = validatePassword(body.newPassword);
    if (passwordError) throw badRequest(passwordError);

    const newHash = await hashPassword(body.newPassword);

    let response;
    await store.mutate(async (data) => {
      if (!data.account) throw unauthorized();
      if (!(await verifyPassword(body.currentPassword, data.account.passwordHash))) {
        throw unauthorized('Current password is incorrect.');
      }

      data.account.passwordHash = newHash;
      data.account.tokenVersion = Number(data.account.tokenVersion || 0) + 1;
      data.account.updatedAt = nowIso();

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'account',
        entityId: data.account.id,
        description: 'Changed owner password',
        actor: data.account.email,
      });

      response = authPayload(data, data.account);
    });

    res.json(response);
  }));

  router.post('/regenerate-recovery-code', asyncHandler(async (req, res) => {
    const body = recoveryRegenerateSchema.parse(req.body ?? {});
    const recoveryCode = generateRecoveryCode();
    const recoveryHash = await hashPassword(normalizeRecoveryCode(recoveryCode));

    await store.mutate(async (data) => {
      if (!data.account) throw unauthorized();
      if (!(await verifyPassword(body.password, data.account.passwordHash))) {
        throw unauthorized('Password is incorrect.');
      }

      data.account.recoveryHash = recoveryHash;
      data.account.updatedAt = nowIso();

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'account',
        entityId: data.account.id,
        description: 'Regenerated recovery code',
        actor: data.account.email,
      });
    });

    res.json({ recoveryCode });
  }));

  return router;
}

/**
 * Reset is mounted separately so it stays public even though it is defined next
 * to the authenticated routes.
 */
export function createPasswordResetRouter({ store, config }) {
  const router = express.Router();
  const limiters = createLimiters();
  const issueToken = (account) =>
    signAccessToken(account, { secret: config.jwtSecret, expiresIn: config.jwtExpiresIn });

  router.post('/reset-password', limiters.recovery, asyncHandler(async (req, res) => {
    const body = recoveryResetSchema.parse(req.body ?? {});
    const passwordError = validatePassword(body.newPassword);
    if (passwordError) throw badRequest(passwordError);

    const newHash = await hashPassword(body.newPassword);
    const nextRecoveryCode = generateRecoveryCode();
    const nextRecoveryHash = await hashPassword(normalizeRecoveryCode(nextRecoveryCode));

    let response;
    await store.mutate(async (data) => {
      if (!data.account) throw badRequest('This workspace has not been set up yet.');
      if (normalizeEmail(body.email) !== normalizeEmail(data.account.email)) {
        throw unauthorized('The email or recovery code is incorrect.');
      }

      const recoveryMatches = await verifyPassword(
        normalizeRecoveryCode(body.recoveryCode),
        data.account.recoveryHash,
      );
      if (!recoveryMatches) {
        throw unauthorized('The email or recovery code is incorrect.');
      }

      data.account.passwordHash = newHash;
      data.account.recoveryHash = nextRecoveryHash;
      data.account.tokenVersion = Number(data.account.tokenVersion || 0) + 1;
      data.account.updatedAt = nowIso();

      appendAuditLog(data, {
        action: 'Updated',
        entityType: 'account',
        entityId: data.account.id,
        description: 'Reset password using recovery code',
        actor: data.account.email,
      });

      response = {
        token: issueToken(data.account),
        user: publicUser(data.account),
        settings: data.settings,
        recoveryCode: nextRecoveryCode,
        needsSetup: false,
      };
    });

    res.json(response);
  }));

  return router;
}
