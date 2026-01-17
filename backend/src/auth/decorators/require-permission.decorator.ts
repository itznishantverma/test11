import { SetMetadata } from '@nestjs/common';

export const REQUIRED_PERMISSIONS_KEY = 'requiredPermissions';

export interface RequiredPermission {
  module: string;
  action: string;
  fields?: string[];
}

export const RequirePermission = (permission: RequiredPermission) =>
  SetMetadata(REQUIRED_PERMISSIONS_KEY, permission);
