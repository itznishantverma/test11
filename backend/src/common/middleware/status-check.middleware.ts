import { Injectable, NestMiddleware, ForbiddenException, Logger } from '@nestjs/common';
import { Request, Response, NextFunction } from 'express';
import { DatabaseService } from '../../database/database.service';

declare global {
  namespace Express {
    interface Request {
      user?: any;
      userId?: string;
    }
  }
}

@Injectable()
export class StatusCheckMiddleware implements NestMiddleware {
  private readonly logger = new Logger(StatusCheckMiddleware.name);

  constructor(private readonly databaseService: DatabaseService) {}

  async use(req: Request, res: Response, next: NextFunction) {
    if (!req.user) {
      next();
      return;
    }

    const userId = (req.user as any).sub || req.userId;

    if (!userId) {
      next();
      return;
    }

    try {
      const query = `
        SELECT status, unique_id
        FROM users
        WHERE id = $1
      `;

      const user = await this.databaseService.executeRawQueryOne<{ status: string; unique_id: string }>(query, [userId]);

      if (!user) {
        this.logger.warn(`User not found for ID: ${userId}`);
        throw new ForbiddenException('User not found');
      }

      if (user.status !== 'Active') {
        this.logger.warn(`Inactive user attempting access: ${user.unique_id} (${user.status})`);
        throw new ForbiddenException('Account is not active');
      }

      next();
    } catch (error) {
      if (error instanceof ForbiddenException) {
        throw error;
      }
      this.logger.error('Error checking user status', error);
      next();
    }
  }
}
