import { SetMetadata } from '@nestjs/common';

export const REQUIRED_ROLES_KEY = 'requiredRoles';

export const RequireRole = (...roles: string[]) => SetMetadata(REQUIRED_ROLES_KEY, roles);
