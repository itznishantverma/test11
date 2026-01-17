import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { DatabaseService } from '../database/database.service';
import { UserPermissions, Role, RoleScope } from '../common/types/user.types';
import { UUID } from 'crypto';
import { ScopeAccessTarget } from './types/permission.types';

@Injectable()
export class PermissionsService {
  private readonly logger = new Logger(PermissionsService.name);

  constructor(private readonly databaseService: DatabaseService) {}

  async loadUserPermissions(userId: UUID): Promise<UserPermissions> {
    try {
      const userRoles = await this.getUserRoles(userId);
      const permissions = await this.loadRolePermissions(userRoles.map((r) => r.id));
      const scopes = await this.loadUserScopes(userRoles.map((r) => r.id));

      const permissionsMap: Record<string, boolean> = {};

      for (const perm of permissions) {
        const key = `${perm.module_code}.${perm.action_code}.${perm.field_name}`;
        permissionsMap[key] = perm.is_allowed;
      }

      return {
        roles: userRoles,
        permissions: permissionsMap,
        scopes,
      };
    } catch (error) {
      this.logger.error(`Failed to load permissions for user ${userId}`, error);
      throw error;
    }
  }

  async canUserPerformAction(
    userId: UUID,
    moduleCode: string,
    actionCode: string,
  ): Promise<boolean> {
    const permissions = await this.loadUserPermissions(userId);

    for (const [key, isAllowed] of Object.entries(permissions.permissions)) {
      if (key.startsWith(`${moduleCode}.${actionCode}`) && isAllowed) {
        return true;
      }
    }

    return false;
  }

  async getAllowedFields(userId: UUID, moduleCode: string, actionCode: string): Promise<string[]> {
    const permissions = await this.loadUserPermissions(userId);
    const allowedFields: string[] = [];

    for (const [key, isAllowed] of Object.entries(permissions.permissions)) {
      const pattern = `${moduleCode}.${actionCode}.`;
      if (key.startsWith(pattern) && isAllowed) {
        const fieldName = key.substring(pattern.length);
        allowedFields.push(fieldName);
      }
    }

    return allowedFields;
  }

  async canUserAccessData(userId: UUID, targetData: ScopeAccessTarget): Promise<boolean> {
    const userPermissions = await this.loadUserPermissions(userId);

    if (userPermissions.scopes.length === 0) {
      return false;
    }

    for (const scope of userPermissions.scopes) {
      if (this.checkScopeMatch(scope, targetData)) {
        return true;
      }
    }

    return false;
  }

  private checkScopeMatch(scope: RoleScope, targetData: ScopeAccessTarget): boolean {
    switch (scope.scope_type) {
      case 'InstituteWide':
        return true;

      case 'ClassWise':
        return scope.class_id !== undefined && targetData.student_id !== undefined;

      case 'SectionWise':
        return scope.section_id !== undefined && targetData.section_id === scope.section_id;

      case 'SubjectWise':
        return scope.subject_id !== undefined && targetData.subject_id === scope.subject_id;

      case 'OwnedData':
        return targetData.student_id !== undefined && targetData.teacher_id !== undefined;

      default:
        return false;
    }
  }

  private async getUserRoles(userId: UUID): Promise<Role[]> {
    const query = `
      WITH user_roles AS (
        SELECT 
          r.id,
          r.name,
          r.role_code,
          r.description
        FROM roles r
        WHERE r.id = (SELECT role_id FROM users WHERE id = $1)
        
        UNION
        
        SELECT 
          r.id,
          r.name,
          r.role_code,
          r.description
        FROM roles r
        JOIN role_junction rj ON rj.role_id = r.id
        WHERE rj.user_id = $1
      )
      SELECT * FROM user_roles
    `;

    return await this.databaseService.executeRawQuery<Role>(query, [userId]);
  }

  private async loadRolePermissions(roleIds: UUID[]): Promise<any[]> {
    if (roleIds.length === 0) {
      return [];
    }

    const query = `
      SELECT DISTINCT
        m.module_code,
        a.action_code,
        mf.field_name,
        MAX(rmaf.is_allowed) as is_allowed
      FROM role_module_action_field rmaf
      JOIN modules m ON m.id = rmaf.module_id
      JOIN actions a ON a.id = rmaf.action_id
      JOIN module_fields mf ON mf.id = rmaf.field_id
      WHERE rmaf.role_id = ANY($1)
      GROUP BY m.module_code, a.action_code, mf.field_name
    `;

    return await this.databaseService.executeRawQuery(query, [roleIds]);
  }

  private async loadUserScopes(roleIds: UUID[]): Promise<RoleScope[]> {
    if (roleIds.length === 0) {
      return [];
    }

    const query = `
      SELECT
        id,
        role_id,
        scope_type,
        class_id,
        section_id,
        subject_id
      FROM role_scope_mapping
      WHERE role_id = ANY($1)
    `;

    return await this.databaseService.executeRawQuery<RoleScope>(query, [roleIds]);
  }

  async checkUserStatus(userId: UUID): Promise<boolean> {
    const query = `
      SELECT status FROM users WHERE id = $1
    `;

    const user = await this.databaseService.executeRawQueryOne<{ status: string }>(query, [userId]);

    if (!user) {
      throw new NotFoundException('User not found');
    }

    return user.status === 'Active';
  }
}
