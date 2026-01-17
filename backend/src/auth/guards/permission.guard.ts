import { Injectable, CanActivate, ExecutionContext, ForbiddenException, Logger } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtPayload } from '../../common/types/user.types';
import { RequiredPermission, REQUIRED_PERMISSIONS_KEY } from '../decorators/require-permission.decorator';
import { DatabaseService } from '../../database/database.service';

@Injectable()
export class PermissionGuard implements CanActivate {
  private readonly logger = new Logger(PermissionGuard.name);

  constructor(
    private reflector: Reflector,
    private databaseService: DatabaseService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const requiredPermission = this.reflector.getAllAndOverride<RequiredPermission>(
      REQUIRED_PERMISSIONS_KEY,
      [context.getHandler(), context.getClass()],
    );

    if (!requiredPermission) {
      return true;
    }

    const request = context.switchToHttp().getRequest();
    const user: JwtPayload = request.user;

    if (!user || !user.permissions) {
      throw new ForbiddenException('User has no permissions assigned');
    }

    const { module, action, fields } = requiredPermission;

    if (fields && fields.length > 0) {
      const hasFieldAccess = this.checkFieldAccess(user.permissions, module, action, fields);
      if (!hasFieldAccess) {
        throw new ForbiddenException(
          `Access denied. User does not have permission for ${module}.${action} on required fields`,
        );
      }
    } else {
      const hasPermission = this.checkModuleActionAccess(user.permissions, module, action);
      if (!hasPermission) {
        throw new ForbiddenException(
          `Access denied. User does not have permission for ${module}.${action}`,
        );
      }
    }

    return true;
  }

  private checkModuleActionAccess(permissions: Record<string, boolean>, module: string, action: string): boolean {
    for (const [key, isAllowed] of Object.entries(permissions)) {
      if (key.startsWith(`${module}.${action}`) && isAllowed) {
        return true;
      }
    }
    return false;
  }

  private checkFieldAccess(
    permissions: Record<string, boolean>,
    module: string,
    action: string,
    requiredFields: string[],
  ): boolean {
    const hasAllFieldAccess = requiredFields.every((field) => {
      const permissionKey = `${module}.${action}.${field}`;
      return permissions[permissionKey] === true;
    });

    return hasAllFieldAccess;
  }
}
