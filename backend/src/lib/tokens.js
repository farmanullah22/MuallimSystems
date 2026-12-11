import jwt from 'jsonwebtoken';

export function signAccessToken(account, { secret, expiresIn }) {
  return jwt.sign(
    {
      sub: account.id,
      email: account.email,
      name: account.name,
      ver: account.tokenVersion || 0,
      typ: 'access',
    },
    secret,
    { expiresIn },
  );
}

export function verifyAccessToken(token, secret) {
  return jwt.verify(token, secret);
}
