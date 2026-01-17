import { sign, verify } from 'jsonwebtoken';
import { JwtPayload } from '../common/types/user.types';

export class JwtUtil {
  static generateToken(payload: Omit<JwtPayload, 'iat' | 'exp'>, secret: string, expiresIn: string): string {
    const tokenPayload: JwtPayload = {
      ...payload,
      iat: Math.floor(Date.now() / 1000),
      exp: Math.floor(Date.now() / 1000) + this.parseExpiration(expiresIn),
    };

    return sign(tokenPayload, secret);
  }

  static verifyToken(token: string, secret: string): JwtPayload {
    try {
      return verify(token, secret) as JwtPayload;
    } catch (_error) {
      throw new Error('Invalid or expired token');
    }
  }

  private static parseExpiration(expiration: string): number {
    const match = expiration.match(/^(\d+)([dhms])$/);
    if (!match) {
      throw new Error(`Invalid expiration format: ${expiration}. Use format like '24h', '30m', '60s'`);
    }

    const value = parseInt(match[1], 10);
    const unit = match[2];

    switch (unit) {
      case 'd':
        return value * 24 * 60 * 60;
      case 'h':
        return value * 60 * 60;
      case 'm':
        return value * 60;
      case 's':
        return value;
      default:
        throw new Error(`Invalid expiration unit: ${unit}`);
    }
  }
}
