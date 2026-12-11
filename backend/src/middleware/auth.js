import { unauthorized } from '../lib/errors.js';
import { verifyAccessToken } from '../lib/tokens.js';

export function createRequireAuth({ store, config }) {
  return (req, _res, next) => {
    const header = req.get('authorization') || '';
    const [scheme, token] = header.split(' ');
    if (scheme?.toLowerCase() !== 'bearer' || !token) {
      next(unauthorized());
      return;
    }

    let payload;
    try {
      payload = verifyAccessToken(token, config.jwtSecret);
    } catch {
      next(unauthorized('Your session has expired or is invalid. Please sign in again.'));
      return;
    }

    const data = store.snapshot();
    const account = data.account;
    if (!account || payload.sub !== account.id || Number(payload.ver) !== Number(account.tokenVersion || 0)) {
      next(unauthorized('Your session is no longer valid. Please sign in again.'));
      return;
    }

    req.user = {
      id: account.id,
      email: account.email,
      name: account.name,
    };
    req.storeData = data;
    next();
  };
}

export function publicUser(account) {
  if (!account) return null;
  return {
    id: account.id,
    email: account.email,
    name: account.name,
    createdAt: account.createdAt,
    updatedAt: account.updatedAt,
    lastLoginAt: account.lastLoginAt || null,
  };
}
