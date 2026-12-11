import { newId, nowIso } from '../lib/utils.js';

export function actorFromAccount(account) {
  if (!account) return 'Owner';
  return account.email || account.name || 'Owner';
}

export function appendAuditLog(data, { action, entityType, entityId, description, actor }) {
  const log = {
    id: newId('audit'),
    action,
    entityType,
    entityId,
    description,
    actor: actor || actorFromAccount(data.account),
    timestamp: nowIso(),
  };

  data.auditLogs = [log, ...(data.auditLogs || [])].slice(0, 2000);
  return log;
}

export function auditDescription(action, label, item) {
  const name = item?.name || item?.title || item?.employeeName || item?.containerNumber || item?.period;
  return name
    ? `${action} ${label} "${name}"`
    : `${action} ${label}${item?.id ? ` ${item.id}` : ''}`;
}
